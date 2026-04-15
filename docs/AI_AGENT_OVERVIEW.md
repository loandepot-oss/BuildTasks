# AI Agent Knowledge Base: LD.Platform.BuildTasks

## Purpose

This document provides AI agents with comprehensive knowledge about the LD.Platform.BuildTasks repository - a centralized, reusable Invoke-Build task system for .NET monorepo projects at LoanDepot.

## Repository Location

**Primary Repository:** `C:\LDX\LD.Platform.BuildTasks\`

## What This Repository Is

LD.Platform.BuildTasks is a **shared build system library** that provides:

1. **Reusable Invoke-Build tasks** for common .NET operations (build, test, publish, pack)
2. **Centralized output management** via MSBuild Directory.Build.props
3. **GitVersion integration** for semantic versioning
4. **CI/CD pipeline templates** for Azure DevOps, GitHub Actions, and Harness
5. **Docker and Helm support** for containerized deployments

## Core Architecture

### Key Components

```
LD.Platform.BuildTasks/
├── common/                            # Shared tasks and base build script
│   ├── base.ps1                      # Base build script (shared initialization)
│   ├── Get-Version.Task.ps1          # Generates semantic versions with GitVersion
│   ├── Clean-Output.Task.ps1         # Output directory cleanup
│   ├── Connect-AzAccount.Task.ps1    # Azure authentication
│   ├── Connect-AzACR.Task.ps1        # Azure Container Registry auth
│   ├── Initialize-Git.Task.ps1       # Git user/email setup for CI
│   ├── Install-BuildDependencies.Task.ps1
│   ├── Install-GitHubTools.Task.ps1
│   ├── Install-RequiredModules.Task.ps1
│   ├── Pack-UniversalPackage.Task.ps1
│   ├── Push-Docker.Task.ps1
│   ├── Tag-Source.Task.ps1
│   └── GitVersion.yml
├── dotnet/                            # .NET build tasks
│   ├── base.ps1                      # DotNet build script (extends common/base.ps1)
│   ├── Build-DotNet.Task.ps1         # Compiles .NET projects
│   ├── Test-DotNet.Task.ps1          # Runs unit tests with coverage
│   ├── Publish-DotNet.Task.ps1       # Creates deployment artifacts
│   ├── Pack-DotNet.Task.ps1          # Creates NuGet packages
│   └── [5 other .NET tasks]
├── helm/                              # Helm chart tasks
│   ├── base.ps1                      # Helm build script (extends common/base.ps1)
│   └── [5 Helm tasks]
├── powershell/                        # PowerShell tasks (future)
├── node/                              # Node.js tasks (future)
├── scripts/                           # Utility scripts
│   ├── Install-RequiredModule.ps1    # Module dependency management
│   ├── Install-GithubRelease.ps1     # Downloads tools from GitHub releases
│   └── PSFormatting.ps1              # PowerShell output formatting
├── pipeline/                          # CI/CD templates
│   └── build.yml                     # Azure DevOps pipeline template
├── Directory.Build.props              # MSBuild centralized output configuration
├── GitVersion.yml                     # Semantic versioning configuration
├── RequiredModules.psd1              # PowerShell module dependencies
└── BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD  # Implementation guide for refactoring repos

```

### How Projects Consume This Build System

Projects reference LD.Platform.BuildTasks as a **sibling repository**:

```
C:\LDX\
├── LD.Platform.BuildTasks/         # This shared build system
├── LD.FeeEngine.API/               # Consumer project
│   ├── build.build.ps1            # Extends ../LD.Platform.BuildTasks/dotnet/base.ps1
│   └── Directory.Build.props      # Inherits centralized output paths
└── LD.JointVenturePlatform.API/   # Another consumer project
    ├── build.build.ps1
    └── Directory.Build.props
```

## Build System Workflow

### 1. Bootstrap Phase (`scripts/Bootstrap.ps1`)

```powershell
# Ensures Invoke-Build and required modules are installed
. ../LD.Platform.BuildTasks/scripts/Bootstrap.ps1
```

**What it does:**
- Installs `Invoke-Build` module if missing
- Reads `RequiredModules.psd1` and installs dependencies
- Ensures PowerShell 7+ (Core) is being used

### 2. Initialization Phase (`common/base.ps1`)

```powershell
# Initialization is handled by the Extends mechanism — common/base.ps1 sets up
# build variables and imports tasks automatically when extended
. ../LD.Platform.BuildTasks/scripts/Initialize.ps1
```

**What it does:**
- Detects build environment (Azure DevOps, GitHub Actions, Harness, Local)
- Sets up output paths (`$OutputPath`, `$TestResultsRoot`)
- Configures .NET variables (`$dotnetSolution`, `$SolutionOutputPath`, `$TargetFramework`)
- Discovers projects and test projects
- Imports all `*.Task.ps1` files
- Defines default task dependencies

**Key Variables Set:**

| Variable | Purpose | Example Value |
|----------|---------|---------------|
| `$BuildSystem` | Detected CI/CD platform | `"AzureDevOps"`, `"GithubActions"`, `"Harness"`, `"None"` |
| `$OutputPath` | Root output directory | `C:\LDX\LD.FeeEngine.API\Output` |
| `$dotnetSolution` | Solution file to build | `C:\LDX\LD.FeeEngine.API\FeeEngine.sln` |
| `$SolutionName` | Solution name (no extension) | `"FeeEngine"` |
| `$SolutionOutputPath` | Solution-specific output | `C:\LDX\LD.FeeEngine.API\Output\FeeEngine` |
| `$DotNetPublishRoot` | Published artifacts path | `C:\LDX\LD.FeeEngine.API\Output\FeeEngine\publish` |
| `$DotNetPackRoot` | NuGet packages path | `C:\LDX\LD.FeeEngine.API\Output\FeeEngine\nuget` |
| `$TargetFramework` | .NET target framework | `"net8.0"`, `"net9.0"` |
| `$TargetRuntime` | Runtime identifier | `"linux-x64"`, `"win-x64"` |
| `$TestResultsRoot` | Test results directory | `C:\LDX\LD.FeeEngine.API\Output\testresults` |

### 3. Task Execution Phase

Tasks are defined using `Add-BuildTask` and executed via `Invoke-Build`:

```powershell
# Run the default CI task
Invoke-Build

# Run a specific task
Invoke-Build Build-DotNet

# Run multiple tasks
Invoke-Build Build-DotNet, Test-DotNet
```

## Default Task Pipeline (CI Task)

The `CI` task is the default and runs this sequence:

```
CI
├── Clean-Output (if in CI or -Clean specified)
├── Restore-DotNet
├── Restore-DotNetTools
├── Get-Version
│   ├── InstallGitVersion
│   └── Initialize-Git
├── Build-DotNet
│   ├── Restore-DotNet
│   └── Get-Version
├── Test-DotNet
│   └── Build-DotNet
├── Convert-Trx2JUnit
├── Convert-Coverage
├── Pack-DotNet
│   └── Build-DotNet
├── Push-DotNet (only in CI with main/release/hotfix branches)
└── Publish-DotNet
    └── Build-DotNet
```

## Centralized Output Management

### Directory.Build.props Pattern

The build system uses MSBuild's `Directory.Build.props` to centralize output paths:

**Root `Directory.Build.props` (in consumer project):**
```xml
<Project>
  <PropertyGroup>
    <SolutionName Condition="'$(SolutionName)' == ''">shared</SolutionName>

    <RootOutputPath Condition="'$(LDBUILD_OUTPUT_ROOT)' == ''">$(MSBuildThisFileDirectory)Output/$(SolutionName)/</RootOutputPath>
    <RootOutputPath Condition="'$(LDBUILD_OUTPUT_ROOT)' != ''">$(LDBUILD_OUTPUT_ROOT)/$(SolutionName)/</RootOutputPath>

    <BaseOutputPath>$(RootOutputPath)bin/$(MSBuildProjectName)</BaseOutputPath>
    <BaseIntermediateOutputPath>$(RootOutputPath)obj/$(MSBuildProjectName)</BaseIntermediateOutputPath>
    <PublishDir>$(RootOutputPath)publish/$(MSBuildProjectName)</PublishDir>

    <RuntimeIdentifier Condition="'$(LDBUILD_TARGET_RUNTIME)' != ''">$(LDBUILD_TARGET_RUNTIME)</RuntimeIdentifier>

    <IsPackable>False</IsPackable>
    <IsPublishable>False</IsPublishable>
  </PropertyGroup>
</Project>
```

**Subdirectory `Directory.Build.props` (imports parent):**
```xml
<Project>
  <Import Project="$([MSBuild]::GetPathOfFileAbove('Directory.Build.props', '$(MSBuildThisFileDirectory)../'))"
          Condition="'' != $([MSBuild]::GetPathOfFileAbove('Directory.Build.props', '$(MSBuildThisFileDirectory)../'))" />

  <!-- Subdirectory-specific properties -->
  <PropertyGroup>
    <Nullable>enable</Nullable>
  </PropertyGroup>
</Project>
```

### Output Directory Structure

```
Output/
├── <SolutionName>/
│   ├── bin/                    # Compiled assemblies
│   │   └── <ProjectName>/
│   │       └── Release/
│   │           └── net8.0/
│   │               └── linux-x64/
│   │                   └── ProjectName.dll
│   ├── obj/                    # Intermediate build files
│   │   └── <ProjectName>/
│   ├── publish/                # Published deployment artifacts
│   │   └── <ProjectName>/
│   │       ├── ProjectName.dll
│   │       ├── Dockerfile
│   │       └── [runtime dependencies]
│   ├── nuget/                  # NuGet packages
│   │   └── PackageName.1.2.3.nupkg
│   ├── universal/              # Universal packages (ProGet)
│   └── version.json            # GitVersion output
└── testresults/                # Test results (shared across solutions)
    ├── *.trx                   # Test result files
    └── coverage/               # Code coverage reports
        └── <SolutionName>.xml
```

## GitVersion Integration

### Configuration (`GitVersion.yml`)

The build system uses **TrunkBased/preview1** workflow:

**Key Features:**
- Each commit can increment version
- Branch names included in pre-release tags
- Semantic versioning via commit message trailers

**Commit Message Trailers:**
```
semver: major    or  semver: breaking  → Increment major version (1.0.0 → 2.0.0)
semver: minor    or  semver: feature   → Increment minor version (1.0.0 → 1.1.0)
semver: patch    or  semver: fix       → Increment patch version (1.0.0 → 1.0.1)
semver: none     or  semver: skip      → No version increment
```

**Branch Strategies:**

| Branch Pattern | Increment | Label | Example Version |
|----------------|-----------|-------|-----------------|
| `main` | Minor | (none) | `1.2.0` |
| `feature/*` | Minor | `alpha.{BranchName}` | `1.2.0-alpha.new-api.1` |
| `release/*` | None | `rc` | `1.2.0-rc.1` |
| `hotfix/*` | None | `hotfix` | `1.2.0-hotfix.1` |
| `pull/*/merge` | (inherited) | `pr{BranchName}` | `1.2.0-pr123.1` |

**Version Formats:**
```
AssemblyVersion:        {Major}.{Minor}.{Patch}.{BuildCount}
InformationalVersion:   {Major}.{Minor}.{Patch}{PreReleaseTag}+Build.{BuildCount}.Date.{CommitDate}.Branch.{BranchName}.Sha.{Sha}
```

## Project Classification

Projects are classified using MSBuild properties:

### IsPublishable (Deployment Artifacts)

**Set to `True` for:**
- Web applications (`<Project Sdk="Microsoft.NET.Sdk.Web">`)
- Services with entry points
- Console applications
- Projects with Dockerfiles

**Example:**
```xml
<PropertyGroup>
  <IsPublishable>True</IsPublishable>
</PropertyGroup>
```

**What happens:**
- `Publish-DotNet` task creates deployment artifacts in `Output/<Solution>/publish/<ProjectName>/`
- Dockerfile is copied to publish directory
- Runtime dependencies are included

### IsPackable (NuGet Packages)

**Set to `True` for:**
- Reusable libraries
- Shared code packages
- Internal NuGet packages

**Example:**
```xml
<PropertyGroup>
  <IsPackable>True</IsPackable>
</PropertyGroup>
```

**What happens:**
- `Pack-DotNet` task creates NuGet package in `Output/<Solution>/nuget/`
- Version from GitVersion is applied
- Package metadata is included

### IsTestProject (Test Projects)

**Set to `True` for:**
- xUnit, NUnit, MSTest projects
- SpecFlow/SpecRun projects
- Projects with test framework references

**Example:**
```xml
<PropertyGroup>
  <IsTestProject>True</IsTestProject>
</PropertyGroup>
```

**What happens:**
- `Test-DotNet` task runs tests
- Test results written to `Output/testresults/`
- Code coverage collected if `$SkipCoverage` is not set

### Default (None of the above)

**For:**
- Internal utilities
- Build tools
- Projects not meant for distribution

**Behavior:**
- Built but not published, packed, or tested

## Environment Detection

The build system auto-detects CI/CD environments:

```powershell
$script:BuildSystem = if (Test-Path Env:HARNESS_STAGE_ID) {
    "Harness"
} elseif (Test-Path Env:GITHUB_ACTIONS) {
    "GithubActions"
} elseif (Test-Path Env:SYSTEM_TEAMFOUNDATIONCOLLECTIONURI) {
    "AzureDevOps"
} elseif (Test-Path Env:EARTHLY_BUILD_SHA) {
    "Earthly"
} else {
    "None"
}
```

**CI-Specific Behaviors:**
- `$PushEnabled` is `true` only in CI on `main`, `release/*`, or `hotfix/*` branches
- `Clean-Output` task runs automatically in CI
- Diagnostic logging enabled if `$ENV:AGENT_DIAGNOSTIC` or `$ENV:SYSTEM_DEBUG` is `True`

## Common Task Patterns

### Incremental Build Support

Tasks use `Inputs` and `Outputs` for incremental builds:

```powershell
Add-BuildTask Build-DotNet @{
    Inputs  = {
        # Source files that trigger rebuild
        $Projects = $dotnetProjects | ForEach-Object { Join-Path (Split-Path $dotnetSolution) $_ }
        foreach ($Proj in $Projects) {
            $ProjectDir = Split-Path $Proj -Parent
            Get-ChildItem $ProjectDir -Recurse -File -Include *.cs,*.csproj,*.resx,*.json
        }
    }
    Outputs = {
        # Output files that indicate build is complete
        foreach ($Proj in $Projects) {
            $ProjectName = [IO.Path]::GetFileNameWithoutExtension($Proj)
            $DllPath = Join-Path $script:SolutionOutputPath "bin/$ProjectName/$script:Configuration/$script:TargetFramework/$script:TargetRuntime/$ProjectName.dll"
            $DllPath
        }
    }
    Jobs = "Restore-DotNet", "Get-Version", {
        dotnet build $dotnetSolution --no-restore @options
    }
}
```

**How it works:**
- If all `Outputs` exist and are newer than all `Inputs`, task is skipped
- Otherwise, task runs

### Conditional Task Execution

Tasks can be conditionally enabled:

```powershell
Add-BuildTask Build-DotNet @{
    If = $dotnetSolution  # Only run if $dotnetSolution is set
    Jobs = { ... }
}
```

### Task Dependencies

Tasks declare dependencies via `Jobs`:

```powershell
Add-BuildTask Test-DotNet @{
    Jobs = "Build-DotNet", {  # Run Build-DotNet first, then this script block
        dotnet test $dotnetSolution --no-build
    }
}
```

## Key Files Reference

### In LD.Platform.BuildTasks Repository

| File | Purpose |
|------|---------|
| `common/base.ps1` | Base build script — shared initialization, environment detection, task imports |
| `dotnet/base.ps1` | DotNet build script — extends common/base.ps1 with .NET support |
| `helm/base.ps1` | Helm build script — extends common/base.ps1 with Helm chart support |
| `dotnet/Build-DotNet.Task.ps1` | Compiles .NET projects |
| `dotnet/Test-DotNet.Task.ps1` | Runs unit tests |
| `dotnet/Publish-DotNet.Task.ps1` | Creates deployment artifacts |
| `dotnet/Pack-DotNet.Task.ps1` | Creates NuGet packages |
| `common/Get-Version.Task.ps1` | Generates semantic versions |
| `Directory.Build.props` | Centralized output path configuration |
| `GitVersion.yml` | Semantic versioning rules |
| `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` | Step-by-step implementation guide |

### In Consumer Project Repositories

| File | Purpose |
|------|---------|
| `build.build.ps1` | Project-specific build script that references shared tasks |
| `Directory.Build.props` | Root-level output configuration (copied from template) |
| `<SubDir>/Directory.Build.props` | Imports parent Directory.Build.props |
| `.gitignore` | Excludes `Output/` directory |
| `RequiredModules.psd1` | PowerShell module dependencies |
| `dotnet-tools.json` | .NET local tools (GitVersion, etc.) |

## Critical Concepts for AI Agents

### 1. Sibling Repository Pattern

LD.Platform.BuildTasks is **NOT** a NuGet package or submodule. It's a **sibling repository** cloned alongside consumer projects:

```
C:\LDX\
├── LD.Platform.BuildTasks/    # Shared build system
└── MyProject/                  # Consumer project
    └── build.build.ps1         # Extends ../LD.Platform.BuildTasks/dotnet/base.ps1
```

### 2. Monorepo Solution Structure

The build system expects **root-level solution files** with subdirectory project references:

**Correct:**
```
MyProject/
├── MyProject.sln              # Root-level solution
├── Directory.Build.props      # Root-level props
├── SubDir1/
│   ├── Directory.Build.props  # Imports parent
│   └── Project1/
│       └── Project1.csproj
└── SubDir2/
    └── Project2/
        └── Project2.csproj
```

**Incorrect (old pattern):**
```
MyProject/
└── SubDir1/
    ├── SubDir1.sln            # Solution in subdirectory (old pattern)
    └── Project1/
        └── Project1.csproj
```

### 3. TargetFramework Must Match

The `$TargetFramework` parameter in `build.build.ps1` **must match** the actual target framework of projects:

```powershell
# If projects target net8.0
$TargetFramework = "net8.0"

# If projects target net9.0
$TargetFramework = "net9.0"
```

**Why:** The build system uses `$TargetFramework` to locate compiled DLLs for testing. Mismatch causes "Skipping empty input" errors.

### 4. RuntimeIdentifier for Test Discovery

The build system sets `$TargetRuntime` (e.g., `linux-x64`, `win-x64`) and passes it to MSBuild via `$ENV:LDBUILD_TARGET_RUNTIME`. This ensures test DLLs are built to predictable paths:

```
Output/<Solution>/bin/<ProjectName>/Release/net8.0/linux-x64/<ProjectName>.dll
```

### 5. IsPublishable vs IsPackable

These are **mutually exclusive** in most cases:

- **IsPublishable=True**: Creates deployment artifacts (web apps, services)
- **IsPackable=True**: Creates NuGet packages (libraries)
- **Both False**: Test projects, internal utilities

### 6. Docker Build Simplification

Dockerfiles in this build system are **single-stage** and expect **pre-built artifacts**:

```dockerfile
FROM crazusw2dvosl1.azurecr.io/dotnet/runtime:9.0
WORKDIR /app
EXPOSE 8080
COPY . .
ENTRYPOINT ["dotnet", "MyApp.dll"]
```

**Why:** The build system handles `dotnet publish` via tasks. Dockerfiles only package artifacts.

## Troubleshooting Common Issues

### Issue: Tests Not Running ("Skipping empty input")

**Cause:** `$TargetFramework` doesn't match actual project target framework.

**Solution:** Update `$TargetFramework` in `build.build.ps1`:
```powershell
$TargetFramework = "net8.0"  # or "net9.0"
```

### Issue: Build Cannot Find Projects

**Cause:** Solution file is in subdirectory instead of root.

**Solution:** Move solution to root and update project paths (see `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD`).

### Issue: Output Directory Not Created

**Cause:** `Directory.Build.props` missing or not properly configured.

**Solution:** Ensure root `Directory.Build.props` exists with centralized output configuration.

### Issue: SpecRun Path Duplication Error

**Cause:** SpecRun < 3.10 doesn't handle absolute `BaseIntermediateOutputPath`.

**Solution:** Override in affected project:
```xml
<PropertyGroup>
  <BaseIntermediateOutputPath>obj\</BaseIntermediateOutputPath>
</PropertyGroup>
```

### Issue: Package Downgrade Errors

**Cause:** Central Package Management with mismatched versions.

**Solution:** Add `Directory.Packages.props` with explicit version management.

## Related Documentation

- **Implementation Guide:** `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` - Step-by-step guide for refactoring repositories
- **Invoke-Build Documentation:** Official Invoke-Build docs at `C:\LDX\Invoke-Build\Tasks\Extends\README.md`
- **Task Reference:** See `AI_AGENT_TASK_REFERENCE.md` for detailed task documentation

## Version History

- **Current:** Monorepo build system with centralized output management
- **Pattern:** TrunkBased GitVersion workflow
- **Target:** .NET 8.0+ projects
