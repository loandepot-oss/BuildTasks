<#
.SYNOPSIS
    ./build.build.ps1
.EXAMPLE
    Invoke-Build
#>
[CmdletBinding()]
param(
    [ValidateScript(
        {
            @(
                "../*BuildTasks/dotnet/base.ps1"
                "../*BuildTasks/helm/base.ps1"
            ) | Convert-Path
        }
    )]
    $Extends
)

## Self-contained build script - can be invoked directly or via Invoke-Build
if ($MyInvocation.ScriptName -notlike '*Invoke-Build.ps1') {
    Write-Information "Bootstrap Build Dependencies" -Tag "InvokeBuild"
    . (Convert-Path ../*BuildTasks/scripts/Bootstrap.ps1)

    Invoke-Build -File $MyInvocation.MyCommand.Path @PSBoundParameters -Result Result

    if ($Result.Error) {
        $Error[-1].ScriptStackTrace | Out-Host
        exit 1
    }
    exit 0
}
