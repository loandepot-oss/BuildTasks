# TODO: in pipeline environments, we should trigger the "cache" task for these to speed up using them
Add-BuildTask InstallGitHubTools @{
    If = $script:GHTools.Count -gt 0
    Jobs = {
        foreach ($tool in $script:GHTools) {
            $tool | &(Join-Path (Split-Path $PSScriptRoot) "scripts/Install-GithubRelease.ps1") -ErrorAction SilentlyContinue
        }
    }
}
