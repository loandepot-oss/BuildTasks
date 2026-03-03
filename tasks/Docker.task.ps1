# Only run for local build.
Add-BuildTask DockerBuild @{
    If =  $dotnetPublishProjects -and $BuildSystem -eq 'None'
    Jobs = {}
}