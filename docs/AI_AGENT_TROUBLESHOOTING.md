# AI Agent Troubleshooting Guide: LD.Platform.BuildTasks

## Overview

This document provides AI agents with comprehensive troubleshooting guidance for common issues encountered when working with the LD.Platform.BuildTasks build system.

## Critical Edge Cases

### Edge Case 1: SpecRun Path Handling with Centralized Output

**Symptom:**
```
error: The filename, directory name, or volume label syntax is incorrect. : 
'C:\LDX\LD.FeeEngine.API\FeeEngine\LD.EPS.FeeEngine.BDD.Tests\C:\LDX\LD.FeeEngine.API\Output\FeeEngine\obj\...'
```

**Root Cause:**
- SpecRun.SpecFlow versions < 3.10 don't handle absolute paths in `BaseIntermediateOutputPath`
- When centralized build system sets absolute path, SpecRun concatenates it with project directory
- Results in malformed path with duplication

**Affected Versions:**
- SpecRun.SpecFlow < 3.10
- SpecFlow.Plus.Runner (older versions)
- Any test framework with custom MSBuild targets assuming relative paths

**Solution:**
Override intermediate output path in affected project's `.csproj`:

```xml
<PropertyGroup Label="Globals">
  <!-- Fix SpecRun path handling with custom output directories -->
  <BaseIntermediateOutputPath>obj\</BaseIntermediateOutputPath>
  <IntermediateOutputPath>$(BaseIntermediateOutputPath)\$(Configuration)\$(TargetFramework)\</IntermediateOutputPath>
</PropertyGroup>
```

**Trade-offs:**
- Project won't benefit from centralized intermediate output cleanup
- Creates non-fatal warning about `BaseIntermediateOutputPath` being modified
- Build artifacts (bin) still go to centralized location
- Only intermediate files (obj) are kept local
- Acceptable until SpecRun is upgraded to 3.10+ or SpecFlow 4.x

**Detection:**
```powershell
# Check for SpecRun version in project
Get-Content *.csproj | Select-String "SpecRun.SpecFlow"
```

---

### Edge Case 2: Package Downgrade Errors from Legacy Dependencies

**Symptom:**
```
error NU1605: Warning As Error: Detected package downgrade: System.Diagnostics.Debug from 4.3.0 to 4.0.11
error NU1605: Warning As Error: Detected package downgrade: System.IO.FileSystem.Primitives from 4.3.0 to 4.0.1
error NU1605: Warning As Error: Detected package downgrade: System.Runtime.InteropServices from 4.3.0 to 4.1.0
error NU1605: Warning As Error: Detected package downgrade: System.Threading from 4.3.0 to 4.0.11
```

**Root Cause:**
Legacy internal packages or old test frameworks create conflicting transitive dependency chains:

```
Project → LD.Common.AspNetCore 2.0.0.49
       → Microsoft.AspNetCore.Mvc.Core 2.2.0
       → Microsoft.Extensions.DependencyModel 2.1.0
       → Microsoft.DotNet.PlatformAbstractions 2.1.0
       → System.IO.FileSystem 4.0.1
       → runtime.win.System.IO.FileSystem 4.3.0
       → System.Diagnostics.Debug (>= 4.3.0)  ← Requires 4.3.0

But also:
Project → LD.Common.AspNetCore 2.0.0.49
       → Microsoft.Extensions.DependencyModel 2.1.0
       → System.Diagnostics.Debug (>= 4.0.11)  ← Allows 4.0.11
```

NuGet chooses lower version to satisfy both constraints, violating "no downgrade" rule.

**Common Culprits:**
- `LD.Common.AspNetCore` versions < 3.0
- `AutoFixture.AutoMoq` < 4.11
- `Moq` < 4.10
- `NSubstitute` < 4.0
- Any package targeting .NET Framework or early .NET Core

**Solution:**
Add explicit package references for higher versions:

**For library projects with legacy dependencies:**
```xml
<ItemGroup>
  <!-- Fix package downgrade errors -->
  <PackageReference Include="System.Diagnostics.Debug" Version="4.3.0" />
  <PackageReference Include="System.IO.FileSystem.Primitives" Version="4.3.0" />
  <PackageReference Include="System.Runtime.InteropServices" Version="4.3.0" />
</ItemGroup>
```

**For test projects with old test frameworks:**
```xml
<ItemGroup>
  <!-- Fix package downgrade errors -->
  <PackageReference Include="System.Threading" Version="4.3.0" />
</ItemGroup>
```

**Why This Works:**
- Explicit package references take precedence over transitive dependencies
- Forces NuGet to use version 4.3.0, satisfying all constraints
- System.* packages at 4.3.0 remain compatible with modern .NET
- At runtime, .NET 8.0+ uses built-in implementations

**Alternative Solutions (Not Recommended):**
- ❌ Upgrade legacy packages (requires coordination, breaking changes)
- ❌ Disable `TreatWarningsAsErrors` (reduces build quality)
- ❌ Add `NoWarn` for NU1605 (masks problem)

**Detection:**
```powershell
# Find projects with legacy dependencies
Get-ChildItem -Recurse -Filter *.csproj | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    if ($content -match 'LD\.Common\.AspNetCore.*["\s]2\.' -or 
        $content -match 'AutoFixture\.AutoMoq.*["\s][1-4]\.' -or
        $content -match 'Moq.*["\s][1-4]\.') {
        $_.FullName
    }
}
```

---

### Edge Case 3: Package Source Mapping Required with Central Package Management

**Symptom:**
```
error NU1507: Warning As Error: There are 6 package sources defined in your configuration. 
When using central package management, please map your package sources with package source mapping 
(https://aka.ms/nuget-package-source-mapping) or specify a single package source.
```

**Root Cause:**
- `Directory.Packages.props` enables Central Package Management
- Multiple NuGet sources defined in `nuget.config`
- NuGet requires explicit source mapping for security (prevents dependency confusion attacks)

**Solution:**
Add `<packageSourceMapping>` to `nuget.config`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <packageSources>
    <add key="nuget.org" value="https://api.nuget.org/v3/index.json" />
    <add key="LDTS" value="https://nuget.loandepot.com/nuget/LDTS/v3/index.json" />
    <add key="LDTSQA" value="https://nuget.loandepot.com/nuget/LDTSQA/v3/index.json" />
    <add key="LoanDepot" value="https://nuget.loandepot.com/nuget/LoanDepot/v3/index.json" />
  </packageSources>
  
  <packageSourceMapping>
    <!-- Public packages from nuget.org -->
    <packageSource key="nuget.org">
      <package pattern="*" />
    </packageSource>
    
    <!-- Internal LD.* packages from company feeds -->
    <packageSource key="LDTS">
      <package pattern="LD.*" />
    </packageSource>
    <packageSource key="LDTSQA">
      <package pattern="LD.*" />
    </packageSource>
    <packageSource key="LoanDepot">
      <package pattern="LD.*" />
    </packageSource>
  </packageSourceMapping>
</configuration>
```

**Package Pattern Guidelines:**
- `*` wildcard matches all packages (typically for nuget.org)
- `LD.*` matches company-internal packages
- `CompanyName.*` for vendor-specific packages
- More specific patterns take precedence

**Benefits:**
- NuGet queries correct source for each package
- Faster restore operations
- Prevents package substitution attacks
- Eliminates ambiguity

**Detection:**
```powershell
# Check if Central Package Management is enabled
Test-Path Directory.Packages.props

# Check number of package sources
[xml]$nuget = Get-Content nuget.config
$nuget.configuration.packageSources.add.Count
```

---

### Edge Case 4: Tests Not Running ("Skipping empty input")

**Symptom:**
```
Invoke-Build Test-DotNet
# Output: Skipping empty input
```

**Root Cause:**
`$TargetFramework` in `build.build.ps1` doesn't match actual project target framework.

**Example:**
```powershell
# build.build.ps1 has:
$TargetFramework = "net8.0"

# But projects target:
<TargetFramework>net9.0</TargetFramework>
```

Build system looks for DLLs at:
```
Output/<Solution>/bin/<ProjectName>/Release/net8.0/linux-x64/<ProjectName>.dll
```

But actual DLLs are at:
```
Output/<Solution>/bin/<ProjectName>/Release/net9.0/linux-x64/<ProjectName>.dll
```

**Solution:**
Update `$TargetFramework` in `build.build.ps1` to match project target framework:

```powershell
# Check project target framework
$tfm = (Select-Xml -Path *.csproj -XPath "//TargetFramework").Node.InnerText
Write-Host "Project targets: $tfm"

# Update build.build.ps1
$TargetFramework = "net9.0"  # Match project TFM
```

**Detection:**
```powershell
# Find all target frameworks in solution
Get-ChildItem -Recurse -Filter *.csproj | ForEach-Object {
    $xml = [xml](Get-Content $_.FullName)
    $tfm = $xml.Project.PropertyGroup.TargetFramework | Select-Object -First 1
    if ($tfm) {
        [PSCustomObject]@{
            Project = $_.Name
            TargetFramework = $tfm
        }
    }
}
```

---

### Edge Case 5: RuntimeIdentifier Mismatch

**Symptom:**
Tests run but can't find test assemblies, or wrong platform binaries are used.

**Root Cause:**
`$TargetRuntime` doesn't match build environment or project requirements.

**Solution:**
Set correct `$TargetRuntime` in `build.build.ps1`:

```powershell
# For Linux containers/CI
$TargetRuntime = "linux-x64"

# For Windows development
$TargetRuntime = "win-x64"

# Auto-detect
$TargetRuntime = $IsLinux ? "linux-x64" : "win-x64"
```

**Impact:**
- Build system sets `$ENV:LDBUILD_TARGET_RUNTIME`
- MSBuild uses this for `<RuntimeIdentifier>` property
- Affects output paths: `bin/<Project>/Release/<TFM>/<RID>/<Project>.dll`

---

## Common Build Issues

### Issue: Build Cannot Find Projects

**Symptom:**
```
error MSB1009: Project file does not exist.
```

**Causes:**
1. Solution file in subdirectory instead of root
2. Project paths in solution file are incorrect
3. Projects moved but solution not updated

**Solution:**

**Check solution structure:**
```powershell
# List all solution files
Get-ChildItem -Recurse -Filter *.sln

# Should be in root, not subdirectories
```

**Verify project paths:**
```powershell
# Read solution file
$sln = Get-Content MySolution.sln
$sln | Select-String "\.csproj"

# Paths should be relative to root, e.g.:
# SubDir\ProjectName\ProjectName.csproj
```

**Fix:**
Move solution to root and update project paths (see `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` Step 2).

---

### Issue: Output Directory Not Created

**Symptom:**
Build outputs go to default `bin/` and `obj/` in project directories.

**Causes:**
1. `Directory.Build.props` missing in root
2. Subdirectory `Directory.Build.props` not importing parent
3. MSBuild not finding `Directory.Build.props`

**Solution:**

**Check root Directory.Build.props:**
```powershell
Test-Path Directory.Build.props
```

**Check subdirectory imports:**
```powershell
Get-ChildItem -Recurse -Filter Directory.Build.props | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    if ($content -notmatch 'GetPathOfFileAbove') {
        Write-Warning "Missing import: $($_.FullName)"
    }
}
```

**Fix subdirectory Directory.Build.props:**
```xml
<Project>
  <Import Project="$([MSBuild]::GetPathOfFileAbove('Directory.Build.props', '$(MSBuildThisFileDirectory)../'))" 
          Condition="'' != $([MSBuild]::GetPathOfFileAbove('Directory.Build.props', '$(MSBuildThisFileDirectory)../'))" />
  
  <!-- Subdirectory-specific properties -->
</Project>
```

---

### Issue: GitVersion Fails

**Symptoms:**
```
error: No commits found on the current branch
error: Could not find a part of the path 'GitVersion.yml'
```

**Causes:**
1. Repository has no commits
2. Shallow clone (common in CI)
3. `GitVersion.yml` missing or in wrong location
4. Git not initialized

**Solutions:**

**No commits:**
```powershell
git log --oneline
# If empty, make initial commit
git add .
git commit -m "Initial commit"
```

**Shallow clone:**
```powershell
git fetch --unshallow
```

**Missing GitVersion.yml:**
```powershell
# Copy from LD.Platform.BuildTasks
Copy-Item ../LD.Platform.BuildTasks/GitVersion.yml .
```

**Git not initialized:**
```powershell
git init
git add .
git commit -m "Initial commit"
```

---

### Issue: Test Projects Being Packed or Published

**Symptom:**
NuGet packages or publish folders created for test projects.

**Causes:**
1. Test project has `<IsPackable>True</IsPackable>`
2. Test project has `<IsPublishable>True</IsPublishable>`
3. Test project uses `Microsoft.NET.Sdk.Web` (auto-publishes)

**Solution:**

**Check test project properties:**
```powershell
Get-ChildItem -Recurse -Filter *Test*.csproj | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    if ($content -match '<IsPackable>\s*[Tt]rue\s*</IsPackable>' -or
        $content -match '<IsPublishable>\s*[Tt]rue\s*</IsPublishable>') {
        Write-Warning "Test project has IsPackable/IsPublishable: $($_.Name)"
    }
}
```

**Fix:**
Remove `IsPackable` and `IsPublishable` from test projects (defaults to False).

**For Microsoft.NET.Sdk.Web test projects:**
The build system automatically handles this in `Publish-DotNet` task by temporarily removing them from solution.

---

### Issue: Docker Build Fails

**Symptom:**
```
error: COPY failed: no source files were specified
error: unable to prepare context: unable to evaluate symlinks
```

**Causes:**
1. Dockerfile expects multi-stage build but artifacts not pre-built
2. Dockerfile in wrong location
3. Publish directory not created

**Solution:**

**Verify Dockerfile is simplified:**
```dockerfile
# Correct (single-stage, expects pre-built artifacts)
FROM crazusw2dvosl1.azurecr.io/dotnet/runtime:9.0
WORKDIR /app
EXPOSE 8080
COPY . .
ENTRYPOINT ["dotnet", "MyApp.dll"]
```

**Incorrect (multi-stage):**
```dockerfile
# Don't use multi-stage builds
FROM dotnet/sdk:9.0 AS build
WORKDIR /src
COPY ["Project/Project.csproj", "Project/"]
RUN dotnet restore
...
```

**Ensure publish runs first:**
```powershell
Invoke-Build Publish-DotNet
# Then build Docker image from Output/<Solution>/publish/<Project>/
```

---

## NuGet Issues

### Issue: Package Restore Fails

**Symptoms:**
```
error NU1101: Unable to find package
error NU1102: Unable to find package with version
```

**Causes:**
1. Package source not configured
2. Authentication required
3. Package doesn't exist
4. Network issues

**Solutions:**

**Check package sources:**
```powershell
dotnet nuget list source
```

**Add missing source:**
```powershell
dotnet nuget add source https://nuget.loandepot.com/nuget/LDTS/v3/index.json --name LDTS
```

**Authenticate:**
```powershell
# For Azure Artifacts
dotnet nuget add source ... --username AzureDevOps --password $PAT --store-password-in-clear-text
```

**Clear cache:**
```powershell
dotnet nuget locals all --clear
```

---

### Issue: Package Version Conflicts

**Symptom:**
```
error NU1608: Detected package version outside of dependency constraint
```

**Causes:**
1. Direct reference conflicts with transitive dependency
2. Multiple projects require different versions
3. Central Package Management version mismatch

**Solution:**

**Use Central Package Management:**
Create `Directory.Packages.props`:
```xml
<Project>
  <PropertyGroup>
    <ManagePackageVersionsCentrally>true</ManagePackageVersionsCentrally>
  </PropertyGroup>
  <ItemGroup>
    <PackageVersion Include="Newtonsoft.Json" Version="13.0.3" />
    <PackageVersion Include="System.Text.Json" Version="8.0.0" />
  </ItemGroup>
</Project>
```

**Update project references:**
```xml
<!-- Remove Version attribute -->
<PackageReference Include="Newtonsoft.Json" />
```

---

## CI/CD Issues

### Issue: Build Works Locally But Fails in CI

**Common Causes:**

**1. Environment Variables Missing:**
```powershell
# Check required variables
$Env:NUGET_API_KEY
$Env:SONARQUBE_PAT
$Env:BUILD_COUNT
```

**2. Different .NET SDK Version:**
```powershell
# Check SDK version
dotnet --version

# Install specific version
dotnet-install.ps1 -Version 8.0.100
```

**3. Git History Missing (Shallow Clone):**
```yaml
# Azure Pipelines
- checkout: self
  fetchDepth: 0  # Full history for GitVersion
```

**4. File Permissions:**
```powershell
# Linux CI may need execute permissions
chmod +x build.build.ps1
```

---

### Issue: Push Tasks Not Running

**Symptom:**
`Push-DotNet` or `Push-Helm` tasks are skipped.

**Cause:**
`$PushEnabled` is false (not in CI or not on main/release/hotfix branch).

**Check:**
```powershell
# In build script
Write-Host "BuildSystem: $BuildSystem"
Write-Host "BranchName: $BranchName"
Write-Host "PushEnabled: $PushEnabled"
```

**Solution:**
Push tasks only run when:
- `$BuildSystem -ne "None"` (in CI)
- `$BranchName` matches `main`, `release/*`, or `hotfix/*`

---

## Performance Issues

### Issue: Slow Restore

**Causes:**
1. Multiple package sources queried
2. No package source mapping
3. Large number of packages
4. Network latency

**Solutions:**

**Add package source mapping:**
See Edge Case 3 above.

**Use local package cache:**
```powershell
# Set local cache location
$Env:NUGET_PACKAGES = "C:\nuget-cache"
```

**Parallel restore:**
```powershell
dotnet restore --disable-parallel  # Disable if causing issues
```

---

### Issue: Slow Build

**Causes:**
1. Incremental build not working
2. Too many projects in solution
3. Insufficient resources

**Solutions:**

**Check incremental build:**
```powershell
# Should see "Skipping task" for unchanged projects
Invoke-Build Build-DotNet -Verbose
```

**Build specific projects:**
```powershell
# Use solution filters
dotnet build MySolution.slnf
```

**Increase parallelism:**
```powershell
dotnet build -m:4  # Use 4 parallel processes
```

---

## Diagnostic Commands

### Check Build System Configuration

```powershell
# Show all build variables
Invoke-Build -Verbose

# Show task dependencies
Invoke-Build ?

# Show specific task details
Invoke-Build ?? Build-DotNet
```

### Verify Output Paths

```powershell
# Check MSBuild properties
dotnet build -getProperty:BaseOutputPath
dotnet build -getProperty:BaseIntermediateOutputPath
dotnet build -getProperty:PublishDir
```

### Analyze Package Dependencies

```powershell
# Show all packages
dotnet list package

# Show outdated packages
dotnet list package --outdated

# Show vulnerable packages
dotnet list package --vulnerable

# Show transitive dependencies
dotnet list package --include-transitive
```

### Debug Test Discovery

```powershell
# List test projects
dotnet sln list | Where-Object { $_ -like "*Test*" }

# Check test DLL paths
Get-ChildItem -Recurse -Filter *Test*.dll | Select-Object FullName
```

---

## Prevention Strategies

### 1. Pre-Implementation Checklist

Before implementing build system:
- [ ] Verify all projects build successfully with current system
- [ ] Document current solution structure
- [ ] Identify publishable vs packable projects
- [ ] Check for legacy dependencies
- [ ] Review test frameworks and versions
- [ ] Backup repository

### 2. Incremental Implementation

Implement one step at a time:
1. Create `Directory.Build.props` (test build still works)
2. Move one solution to root (test build)
3. Update one subdirectory `Directory.Build.props` (test build)
4. Mark projects as publishable/packable (test build)
5. Simplify Dockerfiles (test Docker build)

### 3. Validation After Each Step

```powershell
# After each change
Invoke-Build Restore-DotNet
Invoke-Build Build-DotNet
Invoke-Build Test-DotNet

# Check outputs
Get-ChildItem Output -Recurse
```

### 4. Regular Maintenance

```powershell
# Weekly/monthly
dotnet list package --outdated
dotnet list package --vulnerable

# Update dependencies
dotnet outdated --upgrade
```

---

## Getting Help

### Documentation References

- **Overview:** `AI_AGENT_OVERVIEW.md`
- **Task Reference:** `AI_AGENT_TASK_REFERENCE.md`
- **Implementation Guide:** `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD`
- **Invoke-Build Docs:** `C:\LDX\Invoke-Build\Tasks\Extends\README.md`

### Diagnostic Information to Collect

When reporting issues, collect:

```powershell
# System information
$PSVersionTable
dotnet --info

# Build configuration
Get-Content build.build.ps1
Get-Content Directory.Build.props

# Build output
Invoke-Build -Verbose 2>&1 | Out-File build-log.txt

# Package information
dotnet list package --include-transitive > packages.txt
```

---

## Quick Reference: Common Fixes

| Symptom | Quick Fix |
|---------|-----------|
| Tests not running | Check `$TargetFramework` matches projects |
| Path duplication error | Add `<BaseIntermediateOutputPath>obj\</BaseIntermediateOutputPath>` to project |
| Package downgrade errors | Add explicit System.* package references |
| NU1507 error | Add package source mapping to nuget.config |
| GitVersion fails | Run `git fetch --unshallow` |
| Output in wrong location | Check Directory.Build.props imports |
| Docker build fails | Simplify Dockerfile to single-stage |
| Push tasks skipped | Check branch name and CI environment |

---

## Version History

- **Current:** Comprehensive troubleshooting for monorepo build system
- **Target:** .NET 8.0+ projects with Invoke-Build
