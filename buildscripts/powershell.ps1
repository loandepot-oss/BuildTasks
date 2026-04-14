<#
.SYNOPSIS
    PowerShell module build script — extends always.ps1 with PowerShell module build support.
.DESCRIPTION
    Extends always.ps1 to provide PowerShell module compilation (via ModuleBuilder), MAML help
    generation (via platyPS), Pester 5 test execution, PSScriptAnalyzer analysis, and PS
    repository publishing. Each module.build.ps1 extends this script via $Extends.
.EXAMPLE
    Invoke-Build
.NOTES
    Use $Extends in your module.build.ps1 to point to this file:
        [ValidateScript({ "../../LD.Platform.BuildTasks/buildscripts/powershell.ps1" })]
        $Extends,
#>
[CmdletBinding()]
param(
    [ValidateScript({"always.ps1"})]
    $Extends,

    # Name of the PowerShell module (defaults to the directory/project name)
    [string]$ModuleName,

    # Name of the PSRepository to publish to
    [string]$PSRepository = "DevOpsPowerShell",

    # NuGet-compatible publish URI for the PS module repository
    [string]$PowerShellModulePublishUri,

    # API key for publishing to the PS module repository
    [string]$PowerShellModulePublishKey,

    # Pester filter hashtable (Tag, ExcludeTag, etc.)
    $PesterFilter,

    # Skip code coverage measurement
    [switch]$SkipCoverage
)

# Redirect $BuildRoot to the consuming project's directory
if ($BuildRoots.Count -gt 1) {
    $BuildRoot = $BuildRoots[-1]
}

# Assign params to script scope early — task If conditions evaluate at definition time
$script:ModuleName ??= $ModuleName
$script:PSRepository ??= $PSRepository

Enter-Build {
    # Resolve credentials and repository from environment if not passed as parameters
    $script:PSRepository = Get-Content Variable:PSRepository, Env:PSREPOSITORY -ErrorAction Ignore |
        Select-Object -First 1
    if (-not $script:PSRepository) { $script:PSRepository = "DevOpsPowerShell" }

    $script:PowerShellModulePublishUri = Get-Content Variable:PowerShellModulePublishUri,
                                                      Env:POWERSHELLMODULEPUBLISHURI -ErrorAction Ignore |
        Select-Object -First 1

    $script:PowerShellModulePublishKey = Get-Content Variable:PowerShellModulePublishKey,
                                                      Env:POWERSHELLMODULEPUBLISHKEY -ErrorAction Ignore |
        Select-Object -First 1

    # Default ModuleName to the project folder name
    if (-not $script:ModuleName) {
        $script:ModuleName = Split-Path $BuildRoot -Leaf
    }

    # Discover whether the module has already been built in OutputPath
    $Module = Get-ChildItem -Path $script:OutputPath -Recurse -Filter "$script:ModuleName.psd1" -ErrorAction Ignore |
        Where-Object { $_.Name -notlike '*.requires.psd1' } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1

    if ($Module) {
        $script:ManifestPath = $Module.FullName
        $script:ModuleBase   = $Module.DirectoryName
    } else {
        Write-Warning "  Module output not found. BuildModule will run before ImportModule, TestModule, AnalyzeModule, and PublishModule."
        Add-BuildTask BuildModuleRequired -Jobs BuildModule -Before ImportModule, TestModule, AnalyzeModule, PublishModule
    }

    Write-Information "$($PSStyle.Foreground.BrightBlue)  ModuleName   [$script:ModuleName]$($PSStyle.Reset)"
    Write-Information "$($PSStyle.Foreground.BrightBlue)  ManifestPath [$script:ManifestPath]$($PSStyle.Reset)"
    Write-Information "$($PSStyle.Foreground.BrightBlue)  ModuleBase   [$script:ModuleBase]$($PSStyle.Reset)"

    $script:SourcePath ??= Join-Path $BuildRoot src
    $script:DocsPath = Join-Path $BuildRoot '[Dd]ocs' |
        Resolve-Path -ErrorAction Ignore |
        Select-Object -First 1

    Write-Information "$($PSStyle.Foreground.BrightBlue)  DocsPath     [$script:DocsPath]$($PSStyle.Reset)"
    Write-Information "$($PSStyle.Foreground.BrightBlue)  PSRepository [$script:PSRepository]$($PSStyle.Reset)"

    $script:PesterFilter ??= $PesterFilter

    # Register PSRepository if a publish URI is provided and it isn't already registered correctly
    if ($script:PowerShellModulePublishUri -and $script:PSRepository) {
        $existing = Get-PSRepository -Name $script:PSRepository -ErrorAction Ignore
        if (-not $existing -or $existing.PublishLocation -ne $script:PowerShellModulePublishUri) {
            if ($existing) { Unregister-PSRepository -Name $script:PSRepository }
            Register-PSRepository -Name $script:PSRepository `
                -SourceLocation $script:PowerShellModulePublishUri `
                -PublishLocation $script:PowerShellModulePublishUri `
                -InstallationPolicy Trusted
        }
    }

    # SkipCoverage overrides any RequiredCodeCoverage set in module body (Enter-Build runs after body)
    if ($SkipCoverage) {
        $Script:RequiredCodeCoverage = -1.0
    }
}

## Aggregate tasks

Add-BuildTask Build @(
    if ($script:BuildSystem -ne "None" -or $Clean) { "Clean" }
    "InstallBuildDependencies"
    "DotNetToolRestore"
    "GetVersion"
    "BuildModule"
    "BuildHelp"
)

Add-BuildTask Test    Build, AnalyzeModule, ImportModule, TestModule
Add-BuildTask Publish Test, TagSource, PublishModule
Add-BuildTask CI      Publish
