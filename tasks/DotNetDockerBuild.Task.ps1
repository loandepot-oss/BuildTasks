# TODO: Where is the repository name coming from?
Add-BuildTask DotNetDockerBuild @{
    If      = $dotnetSolution
    Inputs  = {
        $PublishedDockerfiles = Get-ChildItem $script:DotNetPublishRoot -Recurse -File -Filter "Dockerfile" -ErrorAction SilentlyContinue
        $PublishedDockerfiles.ForEach({
            Get-Childitem $_.Directory -File
        })
    }
    Outputs = {
        $PublishedDockerfiles = Get-ChildItem $script:DotNetPublishRoot -Recurse -File -Filter "Dockerfile" -ErrorAction SilentlyContinue
        if ($PublishedDockerFiles) {
            $PublishedDockerfiles.ForEach({
                $Project = $_.Directory.Name
                Join-Path $script:OutputPath "docker/$Project-metadata.json"
            })
        } else {
            $BuildRoot
        }
    }
    Jobs    = "GetVersion", "DotNetPublish", "ConnectAzACR", {
        $script:DockerMetadataRoot = New-Item (Join-Path $script:OutputPath "docker") -ItemType Directory -Force -ErrorAction SilentlyContinue | Convert-Path
        $PublishedDockerfiles = Get-ChildItem $script:DotNetPublishRoot -Recurse -File -Filter "Dockerfile" -ErrorAction SilentlyContinue
        $RepoUrl = git config get remote.origin.url
        foreach ($Dockerfile in $PublishedDockerfiles) {
            $ProjectName = $DockerFile.Directory.Name
            $Parts = $ProjectName.Split('.')
            $PathPrefix = ($Parts[0..($Parts.Length - 3)] -join '/').ToLower()
            $ImageName  = ($Parts[($Parts.Length - 2)..($Parts.Length - 1)] -join '-').ToLower()
            $Repository = "$PathPrefix/$ImageName"
            $Context = Join-Path $script:DotNetPublishRoot $ProjectName
            $Version = $script:Version.SemVer
            $FullImageName = "$script:ACRUri/$Repository`:$Version"

            $MetadataFile = Join-Path $script:DockerMetadataRoot "$ProjectName-metadata.json"

            $BuildArgs = @(
                "buildx", "build"
                "--rm=true"
                "-f", $Dockerfile
                "-t", $FullImageName
                "--metadata-file", $MetadataFile
            )

            if ($Version.Sha) {
                $BuildArgs += "--label", "org.opencontainers.image.revision=$($Version.Sha)"
            }

            if ($Version.CommitDate) {
                $BuildArgs += "--label", "org.opencontainers.image.created=$($Version.CommitDate)"
            }

            if ($RepoUrl) {
                $BuildArgs += "--label", "org.opencontainers.image.source=$RepoUrl"
                $RepoUrlWithoutGit = $RepoUrl -replace '\.git$', ''
                $BuildArgs += "--label", "org.opencontainers.image.url=$RepoUrlWithoutGit"
            }

            $BuildArgs += $Context

            Write-Build Yellow "docker $($BuildArgs -join ' ')"
            Invoke-Native { docker @BuildArgs } -ExceptionalExit
        }
    }
}
