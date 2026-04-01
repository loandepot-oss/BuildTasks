<#
.SYNOPSIS
    ./build.build.ps1
.EXAMPLE
    Invoke-Build
.NOTES
    0.5.0 - Parameterize
    Add parameters to this script to control the build
#>
[CmdletBinding()]
param(
    # Add the clean task before the default build
    [switch]$Clean
)

$buildTasks = "$PSScriptRoot/../LD.Platform.BuildTasks", "$PSScriptRoot/../BuildTasks" | Convert-Path -ErrorAction Ignore | Select-Object -First 1

. "$buildTasks/scripts/PSFormatting.ps1"

$tasks = Join-Path $buildTasks "tasks"
Write-Information "$($PSStyle.Foreground.BrightCyan)Found shared tasks in $Tasks" -Tag "InvokeBuild"

## Self-contained build script - can be invoked directly or via Invoke-Build
if ($MyInvocation.ScriptName -notlike '*Invoke-Build.ps1') {
    foreach ($taskDir in @($Tasks)) {
        $bootstrap = Join-Path $taskDir "_BootStrap.ps1"
        Write-Information "Check for $bootstrap" -Tag "InvokeBuild"
        if (Test-Path $bootstrap) {
            Write-Information "Dotsource $bootstrap" -Tag "InvokeBuild"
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

## Initialize the build variables, and import shared tasks, including DotNet tasks
$initialize = Join-Path $tasks "_Initialize.ps1"
. $initialize
