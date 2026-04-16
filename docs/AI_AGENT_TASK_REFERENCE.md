# AI Agent Task Reference: LD.Platform.BuildTasks

## Overview

This document provides detailed reference information for all Invoke-Build tasks available in the LD.Platform.BuildTasks system.

## Task Execution

### Running Tasks

```powershell
# Run default CI task
Invoke-Build

# Run specific task
Invoke-Build <TaskName>

# Run multiple tasks
Invoke-Build <Task1>, <Task2>

# Run with parameters
Invoke-Build -Configuration Debug -Clean
```

### Task Dependencies

Tasks automatically run their dependencies. For example:
```powershell
Invoke-Build Test-DotNet
# Automatically runs: Restore-DotNet → Get-Version → Build-DotNet → Test-DotNet
```

## Core Tasks

### CI (Default Task)

**Purpose:** Complete CI/CD pipeline execution

**Dependencies:**
```
CI
├── Clean-Output (if $BuildSystem != "None" or $Clean)
├── Restore-DotNet
├── Restore-DotNetTools
├── Get-Version
├── Build-DotNet
├── Test-DotNet
├── Convert-Trx2JUnit
├── Convert-Coverage
├── Pack-DotNet
├── Push-DotNet
└── Publish-DotNet
```

**When to use:**
- Full CI/CD builds
- Pre-deployment validation
- Automated pipeline execution

**Example:**
```powershell
Invoke-Build CI
```

---

## .NET Build Tasks

### Restore-DotNet

**File:** `dotnet/Restore-DotNet.Task.ps1`

**Purpose:** Restores NuGet packages for the solution

**Dependencies:** None

**Condition:** Only runs if `$dotnetSolution` is set

**Inputs:**
- Solution file (`$dotnetSolution`)
- All `.csproj` files in solution

**Outputs:**
- `project.assets.json` files in obj directories

**What it does:**
```powershell
dotnet restore $dotnetSolution @options
```

**Options applied:**
- `-verbosity minimal` (or from `$dotnetOptions`)
- Additional options from `$dotnetOptions` hashtable

**When to use:**
- First step in any build
- After modifying package references
- After pulling changes that affect dependencies

**Example:**
```powershell
Invoke-Build Restore-DotNet
```

---

### Build-DotNet

**File:** `dotnet/Build-DotNet.Task.ps1`

**Purpose:** Compiles all projects in the solution

**Dependencies:** `Restore-DotNet`, `Get-Version`

**Condition:** Only runs if `$dotnetSolution` is set

**Inputs:**
- All `.csproj` files
- All `.cs`, `.resx`, `.json` source files (excluding `bin/` and `obj/`)

**Outputs:**
- Compiled DLLs in `Output/<Solution>/bin/<ProjectName>/Release/<TargetFramework>/<TargetRuntime>/<ProjectName>.dll`

**What it does:**
```powershell
dotnet build $dotnetSolution --no-restore -configuration $Configuration -p:Version=$Version
```

**Version handling:**
- Uses `${script:Version}.$Name.InformationalVersion` if available (for multi-solution repos)
- Falls back to `${script:Version}.InformationalVersion`

**When to use:**
- After restore
- Before running tests
- Before publishing or packing

**Example:**
```powershell
Invoke-Build Build-DotNet
```

---

### Test-DotNet

**File:** `dotnet/Test-DotNet.Task.ps1`

**Purpose:** Runs unit tests and generates test results

**Dependencies:** `Build-DotNet`

**Condition:** Only runs if `$dotnetSolution` is set

**Inputs:**
- Test project files (`$dotnetTestProjects`)
- All `.cs`, `.csproj`, `.resx`, `.json` files in test projects

**Outputs:**
- `.trx` test result files in `$TestResultsRoot`

**What it does:**

**Without coverage:**
```powershell
dotnet test $dotnetSolution --no-build -logger trx -results-directory $TestResultsRoot -configuration $Configuration
```

**With coverage** (if `$CollectCoverage` is true):
```powershell
dotnet coverage collect "dotnet test $dotnetSolution --no-build ..." --output "$TestResultsRoot/coverage/$Name.xml" --output-format xml
```

**Coverage is enabled when:**
- `$CollectCoverage` switch is set
- `$SonarProjectKey` is set (SonarQube requires coverage)

**When to use:**
- After building
- Before deploying
- To validate changes

**Example:**
```powershell
Invoke-Build Test-DotNet
Invoke-Build Test-DotNet -CollectCoverage
```

---

### Publish-DotNet

**File:** `dotnet/Publish-DotNet.Task.ps1`

**Purpose:** Creates deployment artifacts for publishable projects

**Dependencies:** `Build-DotNet`

**Condition:** Only runs if `$dotnetSolution` is set

**Inputs:**
- Compiled DLLs of projects with `<IsPublishable>true</IsPublishable>`

**Outputs:**
- Published artifacts in `Output/<Solution>/publish/<ProjectName>/`

**What it does:**

1. **Identifies publishable projects:**
   - Reads each `.csproj` file
   - Checks for `<IsPublishable>true</IsPublishable>`

2. **Handles Microsoft.NET.Sdk.Web test projects:**
   - Temporarily removes test projects using `Microsoft.NET.Sdk.Web` from solution
   - Prevents accidental publishing of web-based test projects
   - Re-adds them after publish completes

3. **Publishes projects:**
```powershell
dotnet publish $dotnetSolution --no-build --no-restore -p:Version=$Version
```

4. **Copies Dockerfiles:**
   - If project has a Dockerfile, it's copied to publish directory

**Output structure:**
```
Output/<Solution>/publish/<ProjectName>/
├── <ProjectName>.dll
├── <ProjectName>.deps.json
├── <ProjectName>.runtimeconfig.json
├── Dockerfile (if exists)
└── [all runtime dependencies]
```

**When to use:**
- Before creating Docker images
- Before deploying to servers
- To create deployment packages

**Example:**
```powershell
Invoke-Build Publish-DotNet
```

---

### Pack-DotNet

**File:** `dotnet/Pack-DotNet.Task.ps1`

**Purpose:** Creates NuGet packages for packable projects

**Dependencies:** `Build-DotNet`

**Condition:** Only runs if `$dotnetSolution` is set

**Inputs:**
- Compiled DLLs of projects with `<IsPackable>true</IsPackable>`

**Outputs:**
- NuGet packages in `Output/<Solution>/nuget/<PackageName>.<Version>.nupkg`

**What it does:**

1. **Identifies packable projects:**
   - Reads each `.csproj` file
   - Checks for `<IsPackable>true</IsPackable>`

2. **Creates packages:**
```powershell
dotnet pack $dotnetSolution --no-build --no-restore -configuration $Configuration -p:Version=$Version --output $DotNetPackRoot
```

**Package metadata:**
- Version from GitVersion
- Package metadata from `.csproj` (Authors, Description, etc.)
- Dependencies from project references

**When to use:**
- Creating internal NuGet packages
- Publishing shared libraries
- Before pushing to NuGet feed

**Example:**
```powershell
Invoke-Build Pack-DotNet
```

---

### Push-DotNet

**File:** `dotnet/Push-DotNet.Task.ps1`

**Purpose:** Pushes NuGet packages to feed

**Dependencies:** `Pack-DotNet`

**Condition:** Only runs if `$PushEnabled` is true (CI builds on main/release/hotfix branches)

**Inputs:**
- `.nupkg` files in `$DotNetPackRoot`

**What it does:**
```powershell
dotnet nuget push "$DotNetPackRoot/*.nupkg" --source $NuGetPublishUri --api-key $NuGetPublishKey --skip-duplicate
```

**Environment variables:**
- `$NuGetPublishUri`: Default `https://nuget.loandepot.com/nuget/LDTS/v3/index.json`
- `$NuGetPublishKey`: From `$Env:NUGET_API_KEY`

**When to use:**
- Automatically in CI pipelines
- Manual publishing from main branch

**Example:**
```powershell
# Only works in CI on main/release/hotfix branches
Invoke-Build Push-DotNet
```

---

### Clean-DotNet

**File:** `dotnet/Clean-DotNet.Task.ps1`

**Purpose:** Cleans build outputs via `dotnet clean`

**Dependencies:** None

**Condition:** Only runs if `$dotnetSolution` is set

**What it does:**
```powershell
dotnet clean $dotnetSolution -configuration $Configuration
```

**When to use:**
- Before full rebuild
- To clear corrupted build state

**Example:**
```powershell
Invoke-Build Clean-DotNet
```

---

### Restore-DotNetTools

**File:** `dotnet/Restore-DotNetTools.Task.ps1`

**Purpose:** Restores .NET local tools from `dotnet-tools.json`

**Dependencies:** None

**Condition:** Only runs if `dotnet-tools.json` exists

**What it does:**
```powershell
dotnet tool restore
```

**Common tools restored:**
- `dotnet-gitversion` (GitVersion)
- `dotnet-sonarscanner` (SonarQube)
- Custom project-specific tools

**When to use:**
- Before using local tools
- After cloning repository
- In CI pipelines

**Example:**
```powershell
Invoke-Build Restore-DotNetTools
```

---

### Convert-Trx2JUnit

**File:** `dotnet/Convert-Trx2JUnit.Task.ps1`

**Purpose:** Converts TRX test results to JUnit format

**Dependencies:** None (typically called after `Test-DotNet`)

**Condition:** Only runs if `.trx` files exist in `$TestResultsRoot`

**What it does:**
- Converts Visual Studio `.trx` format to JUnit XML
- Required for some CI systems (Jenkins, GitLab CI)

**When to use:**
- In CI pipelines requiring JUnit format
- For test result visualization tools

**Example:**
```powershell
Invoke-Build Test-DotNet, Convert-Trx2JUnit
```

---

## Versioning Tasks

### Get-Version

**File:** `common/Get-Version.Task.ps1`

**Purpose:** Generates semantic version using GitVersion

**Dependencies:** `InstallGitVersion`, `Initialize-Git`

**Outputs:**
- `$script:Version` object with version properties
- `Output/<Solution>/version.json` file

**What it does:**

1. **Runs GitVersion:**
```powershell
dotnet gitversion /output json /showvariable FullSemVer
```

2. **Parses output** into `$script:Version` object:
```powershell
$script:Version = @{
    Major                    = "1"
    Minor                    = "2"
    Patch                    = "3"
    PreReleaseTag           = "alpha.feature-name.1"
    FullSemVer              = "1.2.3-alpha.feature-name.1"
    InformationalVersion    = "1.2.3-alpha.feature-name.1+Build.42.Date.20260331.Branch.feature-name.Sha.abc123"
    AssemblySemVer          = "1.2.3.42"
}
```

3. **Writes version.json:**
```json
{
  "Major": "1",
  "Minor": "2",
  "Patch": "3",
  "FullSemVer": "1.2.3-alpha.feature-name.1",
  "InformationalVersion": "1.2.3-alpha.feature-name.1+Build.42..."
}
```

**Version usage:**
- `Build-DotNet` applies version to assemblies
- `Pack-DotNet` applies version to NuGet packages
- `Publish-DotNet` includes version in artifacts

**When to use:**
- Before building
- To check current version
- In CI pipelines

**Example:**
```powershell
Invoke-Build Get-Version
# Access version: $script:Version.FullSemVer
```

---

### InstallGitVersion

**File:** `common/Get-Version.Task.ps1` (internal task)

**Purpose:** Ensures GitVersion tool is available

**What it does:**
- Checks if `dotnet gitversion` is available
- Installs from `dotnet-tools.json` if missing
- Falls back to global install if needed

**When to use:**
- Automatically called by `Get-Version`

---

### Initialize-Git

**File:** `common/Initialize-Git.Task.ps1`

**Purpose:** Initializes git repository if needed

**What it does:**
- Checks if `.git` directory exists
- Runs `git init` if missing
- Required for GitVersion to work

**When to use:**
- Automatically called by `Get-Version`
- In fresh clones or new repositories

---

## Docker Tasks

### DotNetDockerBuild

**File:** `archive/DotNetDockerBuild.Task.ps1`

**Purpose:** Builds Docker images from published artifacts

**Dependencies:** `Publish-DotNet`

**What it does:**

1. **Finds Dockerfiles** in publish directories
2. **Builds images:**
```powershell
docker build -t $ImageName:$Version -f $Dockerfile $PublishDir
```

**Image naming:**
- Uses project name as image name
- Tags with GitVersion version
- Optionally tags with `latest`

**When to use:**
- After publishing
- Before pushing to container registry
- For local testing

**Example:**
```powershell
Invoke-Build DotNetDockerBuild
```

---

## Test Reporting Tasks

### Convert-Coverage

**File:** `dotnet/Convert-Coverage.Task.ps1`

**Purpose:** Generates HTML code coverage reports

**Dependencies:** `Test-DotNet` (with coverage)

**Condition:** Only runs if coverage XML files exist

**What it does:**
```powershell
reportgenerator -reports:"$TestResultsRoot/coverage/*.xml" -targetdir:"$TestResultsRoot/coverage/html" -reporttypes:HtmlInline_AzurePipelines
```

**Output:**
- HTML coverage report in `Output/testresults/coverage/html/`
- Summary in CI pipeline logs

**When to use:**
- After running tests with coverage
- To visualize coverage locally
- In CI for coverage reporting

**Example:**
```powershell
Invoke-Build Test-DotNet -CollectCoverage
Invoke-Build Convert-Coverage
```

---

## SonarQube Tasks

### SonarQubeStart

**File:** `archive/SonarQubeStart.Task.ps1`

**Purpose:** Starts SonarQube analysis

**Dependencies:** None

**Condition:** Only runs if `$SonarProjectKey` is set

**What it does:**
```powershell
dotnet sonarscanner begin /k:"$SonarProjectKey" /d:sonar.host.url="$SonarHostURL" /d:sonar.login="$SonarToken"
```

**Environment variables required:**
- `$SonarProjectKey` (or `$Env:SONARQUBE_PROJECTKEY`)
- `$SonarHostURL` (or `$Env:SONARQUBE_URL`)
- `$SonarToken` (or `$Env:SONARQUBE_PAT`)

**When to use:**
- Before building in SonarQube-enabled pipelines
- Automatically called by `Build-DotNet` if configured

---

### SonarQubeEnd

**File:** `archive/SonarQubeEnd.Task.ps1`

**Purpose:** Completes SonarQube analysis

**Dependencies:** `Build-DotNet`, `Test-DotNet`

**Condition:** Only runs if `SonarQubeStart` ran

**What it does:**
```powershell
dotnet sonarscanner end /d:sonar.login="$SonarToken"
```

**When to use:**
- After building and testing
- Automatically in SonarQube pipelines

---

## Helm Tasks

### Pack-Helm

**File:** `helm/Pack-Helm.Task.ps1`

**Purpose:** Packages Helm charts

**Dependencies:** None

**Condition:** Only runs if `$HelmChartRoot` exists

**What it does:**
```powershell
helm package $ChartPath --destination $helmOutputPath --version $Version
```

**When to use:**
- Packaging Kubernetes deployments
- Before pushing to Helm registry

**Example:**
```powershell
Invoke-Build Pack-Helm
```

---

### Push-Helm

**File:** `helm/Push-Helm.Task.ps1`

**Purpose:** Pushes Helm charts to Azure Container Registry

**Dependencies:** `Pack-Helm`, `Connect-AzACR`

**What it does:**
```powershell
helm push $ChartPackage oci://$ACRName.azurecr.io/helm
```

**When to use:**
- Publishing Helm charts to ACR
- In CI pipelines

---

### Test-Helm

**File:** `helm/Test-Helm.Task.ps1`

**Purpose:** Validates Helm chart with kubeconform

**Dependencies:** `Install-GitHubTools`

**What it does:**
```powershell
helm template $ChartPath | kubeconform -strict -summary
```

**When to use:**
- Validating Helm chart syntax
- Before packaging
- In CI pipelines

---

## Utility Tasks

### Clean-Output

**File:** `common/Clean-Output.Task.ps1`

**Purpose:** Removes output directory

**Dependencies:** None

**What it does:**
```powershell
Remove-Item $OutputPath -Recurse -Force -ErrorAction SilentlyContinue
```

**When to use:**
- Before full rebuild
- To clear all build artifacts
- Automatically in CI

**Example:**
```powershell
Invoke-Build Clean-Output
```

---

### Install-BuildDependencies

**File:** `common/Install-BuildDependencies.Task.ps1`

**Purpose:** Installs required build tools

**What it does:**
- Installs PowerShell modules from `RequiredModules.psd1`
- Installs .NET tools from `dotnet-tools.json`
- Installs GitHub release tools from `$GHTools`

**When to use:**
- First-time setup
- After cloning repository
- In CI bootstrap

---

### Tag-Source

**File:** `common/Tag-Source.Task.ps1`

**Purpose:** Creates git tag for version

**Dependencies:** `Get-Version`

**Condition:** Only runs if `$PushEnabled` is true

**What it does:**
```powershell
git tag -a "v$Version" -m "Release v$Version"
git push origin "v$Version"
```

**When to use:**
- After successful release
- To mark release commits

---

## Universal Package Tasks

### Pack-UniversalPackage

**File:** `common/Pack-UniversalPackage.Task.ps1`

**Purpose:** Creates ProGet Universal Packages

**Dependencies:** `Publish-DotNet`

**What it does:**
- Packages published artifacts as Universal Packages
- Uploads to ProGet feed

**When to use:**
- Alternative to NuGet packages
- For non-.NET artifacts

---

## Azure Tasks

### Connect-AzAccount

**File:** `common/Connect-AzAccount.Task.ps1`

**Purpose:** Authenticates to Azure

**What it does:**
- Uses managed identity in CI
- Interactive login locally

---

### Connect-AzACR

**File:** `common/Connect-AzACR.Task.ps1`

**Purpose:** Authenticates to Azure Container Registry

**Dependencies:** `Connect-AzAccount`

**What it does:**
```powershell
az acr login --name $ACRName
```

---

## Task Aliases

The build system defines these aggregate tasks:

| Alias | Tasks |
|-------|-------|
| `Restore` | `Restore-DotNet` |
| `Version` | `Get-Version` |
| `Build` | `Build-DotNet` |
| `Test` | `Test-DotNet` |
| `Pack` | `Pack-DotNet` |
| `Publish` | `Publish-DotNet` |

**Example:**
```powershell
Invoke-Build Build    # Same as: Invoke-Build Build-DotNet
```

---

## Custom Task Creation

Projects can add custom tasks in their `build.build.ps1`:

```powershell
# After importing shared tasks
Add-BuildTask CustomTask {
    Write-Build Yellow "Running custom task"
    # Your custom logic here
}

# Add to CI pipeline
Add-BuildTask CI @(
    "Build-DotNet"
    "CustomTask"
    "Test-DotNet"
)
```

---

## Task Execution Order

Tasks respect dependencies and run in order:

```powershell
Invoke-Build Test-DotNet
```

**Execution order:**
1. `Restore-DotNet` (dependency of Build-DotNet)
2. `Get-Version` (dependency of Build-DotNet)
   - `InstallGitVersion` (dependency of Get-Version)
   - `Initialize-Git` (dependency of Get-Version)
3. `Build-DotNet` (dependency of Test-DotNet)
4. `Test-DotNet`

---

## Incremental Build Behavior

Tasks with `Inputs` and `Outputs` support incremental builds:

- **Skipped:** If all outputs exist and are newer than all inputs
- **Run:** If any output is missing or older than any input

**Force rebuild:**
```powershell
Invoke-Build Build-DotNet -Force
```

---

## Debugging Tasks

### Verbose Output

```powershell
Invoke-Build -Verbose
```

### Task Information

```powershell
# List all tasks
Invoke-Build ?

# Show task details
Invoke-Build ?? Build-DotNet
```

### Dry Run

```powershell
# Show what would run without executing
Invoke-Build Build-DotNet -WhatIf
```

---

## Environment Variables Reference

Tasks use these environment variables:

| Variable | Purpose | Set By |
|----------|---------|--------|
| `$Env:LDBUILD_OUTPUT_ROOT` | Output root path | `common/base.ps1` |
| `$Env:LDBUILD_TARGET_RUNTIME` | Runtime identifier | `common/base.ps1` |
| `$Env:BUILD_COUNT` | Build number | CI system |
| `$Env:NUGET_API_KEY` | NuGet push key | CI system |
| `$Env:SONARQUBE_PROJECTKEY` | SonarQube project | CI system |
| `$Env:SONARQUBE_PAT` | SonarQube token | CI system |

---

## Related Documentation

- **Overview:** `AI_AGENT_OVERVIEW.md` - Architecture and concepts
- **Troubleshooting:** `AI_AGENT_TROUBLESHOOTING.md` - Common issues and solutions
- **Implementation:** `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` - Repository refactoring guide
