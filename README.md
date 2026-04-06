# LD.Platform.BuildTasks

Centralized, reusable Invoke-Build task system for .NET monorepo projects at LoanDepot.

## Overview

LD.Platform.BuildTasks provides:
- **Reusable Invoke-Build tasks** for .NET build, test, publish, and pack operations
- **Centralized output management** via MSBuild Directory.Build.props
- **GitVersion integration** for semantic versioning
- **CI/CD pipeline templates** for Azure DevOps, GitHub Actions, and Harness
- **Docker and Helm support** for containerized deployments

## Quick Start

### For Consumer Projects

1. **Clone this repository as a sibling** to your project:
   ```powershell
   cd C:\LDX
   git clone <repo-url> LD.Platform.BuildTasks
   ```

2. **Create `build.build.ps1`** in your project root (see templates in `docs/`)

3. **Copy `Directory.Build.props`** template to your project root

4. **Run the build:**
   ```powershell
   Invoke-Build
   ```

### Common Commands

```powershell
# Full CI build
Invoke-Build

# Build only
Invoke-Build DotNetBuild

# Run tests
Invoke-Build DotNetTest

# Publish artifacts
Invoke-Build DotNetPublish

# Create NuGet packages
Invoke-Build DotNetPack
```

## Documentation

### For AI Agents

Comprehensive documentation for AI agents (Cascade, GitHub Copilot, etc.) is available in the `docs/` directory:

- **[docs/AI_AGENT_OVERVIEW.md](docs/AI_AGENT_OVERVIEW.md)** - Architecture and core concepts
- **[docs/AI_AGENT_TASK_REFERENCE.md](docs/AI_AGENT_TASK_REFERENCE.md)** - Detailed task documentation
- **[docs/AI_AGENT_TROUBLESHOOTING.md](docs/AI_AGENT_TROUBLESHOOTING.md)** - Common issues and solutions
- **[docs/AI_AGENT_QUICK_REFERENCE.md](docs/AI_AGENT_QUICK_REFERENCE.md)** - Quick lookup and templates

### For Implementation

- **[BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD](BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD)** - Step-by-step guide for refactoring repositories to use this build system

## Repository Structure

```
LD.Platform.BuildTasks/
├── tasks/                          # Reusable Invoke-Build tasks
│   ├── _BootStrap.ps1             # Dependency installation
│   ├── _Initialize.ps1            # Build environment setup
│   ├── DotNetBuild.Task.ps1       # .NET build task
│   ├── DotNetTest.Task.ps1        # Test execution
│   ├── DotNetPublish.Task.ps1     # Deployment artifacts
│   └── [30+ other tasks]
├── scripts/                        # Utility scripts
├── docs/                           # AI agent documentation
├── Directory.Build.props           # Output path template
├── GitVersion.yml                  # Versioning configuration
└── BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD
```

## Key Features

### Centralized Output Management

All build outputs go to a centralized `Output/` directory:
```
Output/
├── <SolutionName>/
│   ├── bin/          # Compiled assemblies
│   ├── obj/          # Intermediate files
│   ├── publish/      # Deployment artifacts
│   ├── nuget/        # NuGet packages
│   └── version.json  # GitVersion output
└── testresults/      # Test results
```

### Semantic Versioning

GitVersion integration with TrunkBased workflow:
- Automatic version increments based on branch and commit messages
- Support for `semver:` commit trailers (major, minor, patch, none)
- Version information embedded in assemblies and packages

### Project Classification

Projects are classified using MSBuild properties:
- `<IsPublishable>True</IsPublishable>` - Web apps, services (creates deployment artifacts)
- `<IsPackable>True</IsPackable>` - Libraries (creates NuGet packages)
- `<IsTestProject>True</IsTestProject>` - Test projects

## TODO

- [ ] Clean up tasks to use exec (or Invoke-Native) so native tool failures fail the build
- [ x ] CSC : error CS5001: Program does not contain a static 'Main' method suitable for an entry point
- [ x ] Handle dotnet-tools.json (copy to build root)
- [ x ] Use solution filter for test projects using microsoft.net.sdk.web
- [ ] Handle tasks for publishing to ACR vs universal package ProGet
