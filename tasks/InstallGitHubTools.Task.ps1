# TODO: in pipeline environments, we should trigger the "cache" task for these to speed up using them
Add-BuildTask InstallGitHubTools @{
    If = $script:GHTools.Count -gt 0
    Jobs = {
        foreach ($tool in $script:GHTools) {
            $exe=$tool.psobject.properties.name
            if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) {
                Write-Build Gray "Installing $exe..."
                $script:GHTools.$exe | &(Join-Path (Split-Path $PSScriptRoot) "scripts/Install-GithubRelease.ps1") -ErrorAction SilentlyContinue
            }
        }
    }
}
