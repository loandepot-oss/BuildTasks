Add-BuildTask HelmTestChart @{
    Inputs  = { Get-ChildItem $script:HelmChartRoot -File -Recurse -Depth 1 -Filter "*values.yaml" }
    Outputs = { 
        $CompiledCharts =Get-ChildItem $script:ChartOutputRoot -File -Filter "*-compiled.yaml" -ErrorAction Ignore 
        if ($CompiledCharts) {
            $CompiledCharts
        } else { $BuildRoot}
    }
    Jobs    = {
        # helm lint requires the chart directory, not the chart.yaml file
        Set-Location $script:HelmChartRoot
        New-Item $script:ChartOutputRoot -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null
        foreach ($chart in $script:HelmCharts) {
            $TestValues = Resolve-Path $chart.FullName

            Write-Build Yellow "helm lint $($Chart.FullName) --values $TestValues"
            Invoke-Native { helm lint $chart.DirectoryName --values $TestValues }
            if ($LASTEXITCODE -ne 0) {
                throw "Linting failed for $($chart.FullName)"
            }

            Write-Build Yellow "helm template $($chart.FullName) --values $TestValues --generate-name"
            $global:ErrorView = "ConciseView"
            Invoke-Native { helm template $chart.DirectoryName --values $TestValues --generate-name
            } > (Join-Path $script:ChartOutputRoot "$($Chart.DirectoryName)-compiled.yaml")

            if (-not (Get-Command kubeconform -ErrorAction SilentlyContinue)) {
                Write-Build Yellow "kubeconform not found, attempting installation..."
                &(Join-Path $script:BuildTaskScriptsDirectory "Install-GithubRelease.ps1") -Org "yannh" -Repo "kubeconform" -Verbose -ErrorAction SilentlyContinue
            }
            Write-Build Yellow "kubeconform template $($chart.FullName) --values $TestValues --generate-name"
            Invoke-Native {
                kubeconform -strict -ignore-missing-schemas -schema-location default -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' "-verbose" -output pretty "$(Join-Path $script:ChartOutputRoot "$($chart.DirectoryName)-compiled.yaml")"
            }
        }
    }
}
