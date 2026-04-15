# AI Agent Quick Reference: LD.Platform.BuildTasks

## Overview

This document provides AI agents with quick reference information for common operations with the LD.Platform.BuildTasks build system.

## Repository Structure

```
C:\LDX\
├── LD.Platform.BuildTasks/          # Shared build system (this repo)
│   ├── tasks/                       # Reusable Invoke-Build tasks
│   ├── scripts/                     # Utility scripts
│   ├── Directory.Build.props        # Output path template
│   ├── GitVersion.yml               # Versioning rules
│   └── BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD
└── MyProject/                       # Consumer project
    ├── build.build.ps1              # References ../LD.Platform.BuildTasks/tasks
    ├── Directory.Build.props        # Centralized output config
    ├── MyProject.sln                # Root-level solution
    └── SubDir/
        ├── Directory.Build.props    # Imports parent
        └── Project1/
            └── Project1.csproj
```

## Common Commands

### Build Operations

```powershell
# Full CI build
Invoke-Build

# Build only
Invoke-Build Build-DotNet

# Build with clean
Invoke-Build -Clean-Output

# Build specific configuration
Invoke-Build -Configuration Debug

# Build and test
Invoke-Build Build, Test
```

### Testing

```powershell
# Run tests
Invoke-Build Test-DotNet

# Run tests with coverage
Invoke-Build Test-DotNet -CollectCoverage

# Generate coverage report
Invoke-Build Convert-Coverage
```

### Publishing & Packaging

```powershell
# Publish deployment artifacts
Invoke-Build Publish-DotNet

# Create NuGet packages
Invoke-Build Pack-DotNet

# Push packages (CI only)
Invoke-Build Push-DotNet
```

### Versioning

```powershell
# Get version
Invoke-Build Get-Version

# Access version in script
$script:Version.FullSemVer
$script:Version.InformationalVersion
```

### Diagnostics

```powershell
# List all tasks
Invoke-Build ?

# Show task details
Invoke-Build ?? Build-DotNet

# Verbose output
Invoke-Build -Verbose

# Dry run
Invoke-Build Build-DotNet -WhatIf
```

## File Templates

### build.build.ps1 (Consumer Project)

```powershell
[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Release',
    [switch]$Clean,
    [switch]$CollectCoverage,
    [string]$Solution = "*",
    $TargetFramework = "net8.0",  # MUST match project TFM
    [ValidateSet('linux-x64','win-x64')]
    $TargetRuntime
)

. $PSScriptRoot/../LD.Platform.BuildTasks/scripts/PSFormatting.ps1

$Tasks = "../LD.Platform.BuildTasks/tasks" | Convert-Path

## Self-contained build script
if ($MyInvocation.ScriptName -notlike '*Invoke-Build.ps1') {
    foreach ($taskDir in $Tasks) {
        $bootstrap = Join-Path $taskDir "_BootStrap.ps1"
        if (Test-Path $bootstrap) {
            . $bootstrap
        }
    }
    Invoke-Build -File $MyInvocation.MyCommand.Path @PSBoundParameters -Result Result
    if ($Result.Error) {
        $Error[-1].ScriptStackTrace | Out-Host
        exit 1
    }
    exit 0
}

## Initialize build variables and import tasks
foreach($taskDir in $Tasks) {
    $initialize = Join-Path $taskDir "_Initialize.ps1"
    if (Test-Path $initialize) {
        . $initialize
    }
}
```

### Directory.Build.props (Root)

```xml
<Project>
  <PropertyGroup>
    <SolutionName Condition="'$(SolutionName)' == ''">shared</SolutionName>

    <RootOutputPath Condition="'$(LDBUILD_BINARIESDIRECTORY)' == ''">$(MSBuildThisFileDirectory)Output/$(SolutionName)/</RootOutputPath>
    <RootOutputPath Condition="'$(LDBUILD_BINARIESDIRECTORY)' != ''">$(LDBUILD_BINARIESDIRECTORY)/$(SolutionName)/</RootOutputPath>

    <BaseOutputPath>$(RootOutputPath)bin/$(MSBuildProjectName)</BaseOutputPath>
    <BaseIntermediateOutputPath>$(RootOutputPath)obj/$(MSBuildProjectName)</BaseIntermediateOutputPath>
    <PublishDir>$(RootOutputPath)publish/$(MSBuildProjectName)</PublishDir>

    <RuntimeIdentifier Condition="'$(LDBUILD_TARGET_RUNTIME)' != ''">$(LDBUILD_TARGET_RUNTIME)</RuntimeIdentifier>

    <IsPackable>False</IsPackable>
    <IsPublishable>False</IsPublishable>
  </PropertyGroup>
</Project>
```

### Directory.Build.props (Subdirectory)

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

### .gitignore Addition

```
# Build outputs
Output/
```

### Publishable Project (.csproj)

```xml
<Project Sdk="Microsoft.NET.Sdk.Web">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>
    <IsPublishable>True</IsPublishable>
  </PropertyGroup>
</Project>
```

### Packable Project (.csproj)

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>
    <IsPackable>True</IsPackable>
  </PropertyGroup>
</Project>
```

### Test Project (.csproj)

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>
    <IsTestProject>True</IsTestProject>
  </PropertyGroup>
</Project>
```

### Simplified Dockerfile

```dockerfile
FROM crazusw2dvosl1.azurecr.io/dotnet/runtime:9.0
WORKDIR /app
EXPOSE 8080
COPY . .
ENTRYPOINT ["dotnet", "MyApp.dll"]
```

## Key Variables Reference

### Build Script Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `$BuildRoot` | Repository root | `C:\LDX\MyProject` |
| `$BuildSystem` | CI/CD platform | `"AzureDevOps"`, `"GithubActions"`, `"None"` |
| `$OutputPath` | Root output directory | `C:\LDX\MyProject\Output` |
| `$dotnetSolution` | Solution file path | `C:\LDX\MyProject\MyProject.sln` |
| `$dotnetSolutionName` | Solution name | `"MyProject"` |
| `$dotnetOutputPath` | Solution output | `C:\LDX\MyProject\Output\MyProject` |
| `$DotNetPublishRoot` | Publish artifacts | `C:\LDX\MyProject\Output\MyProject\publish` |
| `$DotNetPackRoot` | NuGet packages | `C:\LDX\MyProject\Output\MyProject\nuget` |
| `$TestResultsRoot` | Test results | `C:\LDX\MyProject\Output\testresults` |
| `$TargetFramework` | .NET TFM | `"net8.0"`, `"net9.0"` |
| `$TargetRuntime` | Runtime ID | `"linux-x64"`, `"win-x64"` |
| `$Configuration` | Build config | `"Release"`, `"Debug"` |
| `$PushEnabled` | Can push packages | `$true` in CI on main/release/hotfix |

### Environment Variables

| Variable | Set By | Purpose |
|----------|--------|---------|
| `$Env:LDBUILD_BINARIESDIRECTORY` | `_Initialize.ps1` | Output root for MSBuild |
| `$Env:LDBUILD_TARGET_RUNTIME` | `_Initialize.ps1` | Runtime ID for MSBuild |
| `$Env:BUILD_COUNT` | CI system | Build number for versioning |
| `$Env:NUGET_API_KEY` | CI system | NuGet push authentication |
| `$Env:SONARQUBE_PROJECTKEY` | CI system | SonarQube project |
| `$Env:SONARQUBE_PAT` | CI system | SonarQube token |

### Version Object Properties

```powershell
$script:Version = @{
    Major                    = "1"
    Minor                    = "2"
    Patch                    = "3"
    PreReleaseTag           = "alpha.feature-name.1"
    FullSemVer              = "1.2.3-alpha.feature-name.1"
    InformationalVersion    = "1.2.3-alpha.feature-name.1+Build.42.Date.20260331..."
    AssemblySemVer          = "1.2.3.42"
}
```

## Output Directory Structure

```
Output/
├── <SolutionName>/
│   ├── bin/
│   │   └── <ProjectName>/
│   │       └── Release/
│   │           └── net8.0/
│   │               └── linux-x64/
│   │                   └── ProjectName.dll
│   ├── obj/
│   │   └── <ProjectName>/
│   ├── publish/
│   │   └── <ProjectName>/
│   │       ├── ProjectName.dll
│   │       └── Dockerfile
│   ├── nuget/
│   │   └── PackageName.1.2.3.nupkg
│   └── version.json
└── testresults/
    ├── *.trx
    └── coverage/
        └── <SolutionName>.xml
```

## Task Dependencies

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
├── Push-DotNet (CI only)
│   └── Pack-DotNet
└── Publish-DotNet
    └── Build-DotNet
```

## GitVersion Commit Messages

```bash
# Major version bump (1.0.0 → 2.0.0)
git commit -m "Breaking change

semver: major"

# Minor version bump (1.0.0 → 1.1.0)
git commit -m "New feature

semver: minor"

# Patch version bump (1.0.0 → 1.0.1)
git commit -m "Bug fix

semver: patch"

# No version bump
git commit -m "Documentation update

semver: none"
```

## Common Troubleshooting

| Problem | Quick Fix |
|---------|-----------|
| Tests not running | Check `$TargetFramework` matches project TFM |
| Path duplication | Add `<BaseIntermediateOutputPath>obj\</BaseIntermediateOutputPath>` |
| Package downgrade | Add explicit System.* package references |
| NU1507 error | Add package source mapping to nuget.config |
| GitVersion fails | Run `git fetch --unshallow` |
| Wrong output location | Check Directory.Build.props imports |
| Docker build fails | Simplify Dockerfile to single-stage |

## Diagnostic Commands

```powershell
# Check project target frameworks
Get-ChildItem -Recurse -Filter *.csproj | ForEach-Object {
    $xml = [xml](Get-Content $_.FullName)
    $tfm = $xml.Project.PropertyGroup.TargetFramework | Select-Object -First 1
    if ($tfm) { [PSCustomObject]@{ Project = $_.Name; TFM = $tfm } }
}

# Check for legacy dependencies
Get-ChildItem -Recurse -Filter *.csproj | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    if ($content -match 'LD\.Common\.AspNetCore.*["\s]2\.' -or
        $content -match 'Moq.*["\s][1-4]\.') {
        $_.FullName
    }
}

# Verify Directory.Build.props imports
Get-ChildItem -Recurse -Filter Directory.Build.props | ForEach-Object {
    $content = Get-Content $_.FullName -Raw
    if ($content -notmatch 'GetPathOfFileAbove' -and $_.DirectoryName -ne $BuildRoot) {
        Write-Warning "Missing import: $($_.FullName)"
    }
}

# Check MSBuild properties
dotnet build -getProperty:BaseOutputPath
dotnet build -getProperty:TargetFramework
dotnet build -getProperty:RuntimeIdentifier

# List packages
dotnet list package
dotnet list package --outdated
dotnet list package --vulnerable
```

## Implementation Checklist

### Pre-Implementation
- [ ] Backup repository
- [ ] Verify current build works
- [ ] Document solution structure
- [ ] Identify publishable/packable projects
- [ ] Check for legacy dependencies

### Step-by-Step
- [ ] Create/merge root Directory.Build.props
- [ ] Add Output/ to .gitignore
- [ ] Create/verify build.build.ps1
- [ ] Move solutions to root (update paths)
- [ ] Delete subdirectory solution files
- [ ] Update subdirectory Directory.Build.props
- [ ] Mark projects as IsPublishable/IsPackable
- [ ] Simplify Dockerfiles
- [ ] Test each task individually

### Validation
- [ ] `Invoke-Build Restore-DotNet` succeeds
- [ ] `Invoke-Build Build-DotNet` succeeds
- [ ] `Invoke-Build Test-DotNet` succeeds
- [ ] Output/ directory created correctly
- [ ] version.json generated
- [ ] Test results in testresults/
- [ ] Published artifacts in publish/
- [ ] NuGet packages in nuget/

## Project Classification

### Publishable Projects (IsPublishable=True)
- Web applications (`Microsoft.NET.Sdk.Web`)
- Services with entry points
- Console applications
- Projects with Dockerfiles

### Packable Projects (IsPackable=True)
- Reusable libraries
- Shared code packages
- Internal NuGet packages

### Test Projects (IsTestProject=True)
- xUnit, NUnit, MSTest projects
- SpecFlow/SpecRun projects
- Projects with test framework references

### Default (all False)
- Internal utilities
- Build tools
- Non-distributable code

## CI/CD Integration

### Azure Pipelines

```yaml
trigger:
  branches:
    include:
      - main
      - release/*

pool:
  vmImage: 'ubuntu-latest'

steps:
- checkout: self
  fetchDepth: 0  # Full history for GitVersion

- task: UseDotNet@2
  inputs:
    version: '8.x'

- pwsh: |
    ./build.build.ps1 -Configuration Release
  displayName: 'Build'
```

### GitHub Actions

```yaml
name: Build

on:
  push:
    branches: [ main, release/** ]
  pull_request:
    branches: [ main ]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v3
      with:
        fetch-depth: 0  # Full history for GitVersion

    - uses: actions/setup-dotnet@v3
      with:
        dotnet-version: '8.x'

    - name: Build
      run: pwsh ./build.build.ps1 -Configuration Release
```

## Package Source Mapping Template

```xml
<!-- nuget.config -->
<packageSourceMapping>
  <!-- Public packages -->
  <packageSource key="nuget.org">
    <package pattern="*" />
  </packageSource>

  <!-- Internal packages -->
  <packageSource key="LDTS">
    <package pattern="LD.*" />
  </packageSource>
</packageSourceMapping>
```

## Related Documentation

- **AI_AGENT_OVERVIEW.md** - Architecture and concepts
- **AI_AGENT_TASK_REFERENCE.md** - Detailed task documentation
- **AI_AGENT_TROUBLESHOOTING.md** - Common issues and solutions
- **BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD** - Implementation guide

## Quick Links

| Topic | Location |
|-------|----------|
| Build system repository | `C:\LDX\LD.Platform.BuildTasks\` |
| Shared tasks | `C:\LDX\LD.Platform.BuildTasks\tasks\` |
| Invoke-Build docs | `C:\LDX\Invoke-Build\Tasks\Extends\README.md` |
| GitVersion config | `C:\LDX\LD.Platform.BuildTasks\GitVersion.yml` |
| Implementation guide | `C:\LDX\LD.Platform.BuildTasks\BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` |
