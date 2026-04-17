# AI Agent Documentation for LD.Platform.BuildTasks

## Overview

This directory contains comprehensive documentation designed for AI agents (like Cascade, GitHub Copilot, etc.) to understand and work with the LD.Platform.BuildTasks build system.

## Documentation Files

### 1. AI_AGENT_OVERVIEW.md
**Purpose:** Complete architectural overview and core concepts

**Use this when:**
- Learning about the build system for the first time
- Understanding how components fit together
- Needing context about design decisions
- Explaining the build system to others

**Key Topics:**
- Repository structure and architecture
- Build system workflow (Bootstrap → Initialize → Execute)
- Centralized output management
- GitVersion integration
- Project classification (IsPublishable, IsPackable, IsTestProject)
- Environment detection
- Critical concepts for AI agents

### 2. AI_AGENT_TASK_REFERENCE.md
**Purpose:** Detailed reference for all Invoke-Build tasks

**Use this when:**
- Looking up specific task behavior
- Understanding task dependencies
- Checking task inputs/outputs
- Learning what each task does
- Debugging task execution

**Key Topics:**
- Core tasks (CI, Build, Test, Publish, Pack)
- .NET build tasks
- Versioning tasks (Get-Version, GitVersion)
- Docker tasks
- Test reporting tasks
- SonarQube tasks
- Helm tasks
- Utility tasks
- Task execution order and dependencies

### 3. AI_AGENT_TROUBLESHOOTING.md
**Purpose:** Solutions for common problems and edge cases

**Use this when:**
- Build is failing
- Tests aren't running
- Encountering specific error messages
- Dealing with legacy dependencies
- Debugging CI/CD issues
- Performance problems

**Key Topics:**
- Critical edge cases (SpecRun, package downgrades, source mapping)
- Common build issues
- NuGet issues
- CI/CD issues
- Performance issues
- Diagnostic commands
- Prevention strategies

### 4. AI_AGENT_QUICK_REFERENCE.md
**Purpose:** Quick lookup for common operations and templates

**Use this when:**
- Need a quick command reference
- Looking for file templates
- Need variable names
- Want common troubleshooting fixes
- Creating new build scripts
- Setting up new projects

**Key Topics:**
- Common commands
- File templates (build.build.ps1, Directory.Build.props, etc.)
- Key variables reference
- Output directory structure
- Task dependencies diagram
- GitVersion commit messages
- Quick troubleshooting table
- Implementation checklist

## How to Use This Documentation

### For New Projects

1. **Start with:** `AI_AGENT_OVERVIEW.md` - Understand the architecture
2. **Then read:** `AI_AGENT_QUICK_REFERENCE.md` - Get templates and commands
3. **Implement using:** `../BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` - Step-by-step guide
4. **Reference:** `AI_AGENT_TASK_REFERENCE.md` - As needed for specific tasks
5. **Troubleshoot with:** `AI_AGENT_TROUBLESHOOTING.md` - When issues arise

### For Existing Projects

1. **Start with:** `AI_AGENT_QUICK_REFERENCE.md` - Quick commands and fixes
2. **Deep dive with:** `AI_AGENT_TASK_REFERENCE.md` - Specific task details
3. **Solve problems with:** `AI_AGENT_TROUBLESHOOTING.md` - Common issues
4. **Understand context with:** `AI_AGENT_OVERVIEW.md` - Why things work this way

### For Troubleshooting

1. **Check:** `AI_AGENT_QUICK_REFERENCE.md` - Common troubleshooting table
2. **Search:** `AI_AGENT_TROUBLESHOOTING.md` - For specific error messages
3. **Understand:** `AI_AGENT_OVERVIEW.md` - Root cause context
4. **Verify:** `AI_AGENT_TASK_REFERENCE.md` - Task behavior

## Documentation Structure

```
docs/
├── README.md                           # This file
├── AI_AGENT_OVERVIEW.md               # Architecture and concepts
├── AI_AGENT_TASK_REFERENCE.md         # Task documentation
├── AI_AGENT_TROUBLESHOOTING.md        # Problem solving
└── AI_AGENT_QUICK_REFERENCE.md        # Quick lookup
```

## Key Concepts Summary

### Build System Pattern
- **Sibling repository** (not NuGet package or submodule)
- **Shared tasks** via Invoke-Build
- **Centralized output** via Directory.Build.props
- **Semantic versioning** via GitVersion

### Consumer Project Structure
```
MyProject/
├── build.build.ps1              # References ../LD.Platform.BuildTasks/tasks
├── Directory.Build.props        # Centralized output configuration
├── MyProject.sln                # Root-level solution
└── SubDir/
    ├── Directory.Build.props    # Imports parent
    └── Project/
        └── Project.csproj
```

### Output Structure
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

### Project Classification
- **IsPublishable=True** → Web apps, services (deployment artifacts)
- **IsPackable=True** → Libraries (NuGet packages)
- **IsTestProject=True** → Test projects
- **All False** → Internal utilities

## Common Commands

```powershell
# Full build
Invoke-Build

# Build and test
Invoke-Build Build, Test

# Publish artifacts
Invoke-Build Publish-DotNet

# Get version
Invoke-Build Get-Version

# List tasks
Invoke-Build ?

# Task details
Invoke-Build ?? Build-DotNet
```

## Quick Troubleshooting

| Symptom | Document | Section |
|---------|----------|---------|
| Tests not running | Troubleshooting | Edge Case 4 |
| Path duplication error | Troubleshooting | Edge Case 1 |
| Package downgrade errors | Troubleshooting | Edge Case 2 |
| NU1507 error | Troubleshooting | Edge Case 3 |
| GitVersion fails | Troubleshooting | Common Issues |
| Wrong output location | Troubleshooting | Common Issues |
| Docker build fails | Troubleshooting | Common Issues |

## Related Documentation

### In This Repository
- `../BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD` - Step-by-step implementation guide
- `../GitVersion.yml` - Semantic versioning configuration
- `../Directory.Build.props` - Output path template
- `../RequiredModules.psd1` - PowerShell dependencies

### External References
- Invoke-Build: `C:\LDX\Invoke-Build\Tasks\Extends\README.md`
- GitVersion: https://gitversion.net/
- MSBuild Directory.Build.props: https://learn.microsoft.com/visualstudio/msbuild/customize-by-directory

## Contributing to Documentation

When updating these docs:

1. **Keep AI agents in mind** - Write for automated consumption
2. **Be specific** - Include exact commands, paths, and code
3. **Include examples** - Show real-world usage
4. **Cross-reference** - Link between documents
5. **Update all affected docs** - Keep consistency

### Documentation Standards

- Use absolute paths when referencing files
- Include complete code examples
- Provide both symptoms and solutions
- Explain "why" not just "how"
- Include detection/diagnostic commands
- Show trade-offs for solutions

## Version History

- **Current:** Comprehensive AI agent documentation for monorepo build system
- **Target:** .NET 8.0+ projects with Invoke-Build
- **Pattern:** TrunkBased GitVersion workflow

## Feedback

These documents are living documentation. If you encounter:
- Missing information
- Unclear explanations
- Outdated examples
- New edge cases

Update the relevant document and document the change.

## Quick Start for AI Agents

```powershell
# 1. Read overview
Get-Content C:\LDX\LD.Platform.BuildTasks\docs\AI_AGENT_OVERVIEW.md

# 2. Check quick reference
Get-Content C:\LDX\LD.Platform.BuildTasks\docs\AI_AGENT_QUICK_REFERENCE.md

# 3. Implement in consumer project
Get-Content C:\LDX\LD.Platform.BuildTasks\BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD

# 4. Reference tasks as needed
Get-Content C:\LDX\LD.Platform.BuildTasks\docs\AI_AGENT_TASK_REFERENCE.md

# 5. Troubleshoot issues
Get-Content C:\LDX\LD.Platform.BuildTasks\docs\AI_AGENT_TROUBLESHOOTING.md
```

## Memory/Skill Creation

For AI systems that support persistent memories or skills, create memories for:

1. **Repository location:** `C:\LDX\LD.Platform.BuildTasks\`
2. **Sibling repository pattern:** Not a NuGet package, cloned alongside consumer projects
3. **Key files:** `scripts/Initialize.ps1`, `Directory.Build.props`, `GitVersion.yml`
4. **Common issues:** TargetFramework mismatch, SpecRun path handling, package downgrades
5. **Implementation guide:** `BUILD_SYSTEM_IMPLEMENTATION_PROMPT.MD`

## Documentation Maintenance

Review and update quarterly:
- [ ] Verify all paths are current
- [ ] Check for new edge cases
- [ ] Update .NET version references
- [ ] Add new tasks if created
- [ ] Validate all code examples
- [ ] Update troubleshooting based on recent issues
