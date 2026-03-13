Add-BuildTask HelmTestChart {
    # helm lint requires the chart directory, not the chart.yaml file
    Set-Location $script:HelmChartRoot
    foreach ($chart in $script:HelmCharts) {
        $TestValues = Resolve-Path $chart.FullName

        Write-Build Yellow "helm lint $($chart.Name) --values $TestValues"
        Invoke-Native { helm lint $chart.Name --values $TestValues }
        if ($LASTEXITCODE -ne 0) {
            throw "Linting failed for $($chart.Name)"
        }

        Write-Build Yellow "helm template $($chart.Name) --values $TestValues --generate-name"
        $global:ErrorView = "ConciseView"
        Invoke-Native { helm template $chart.Name --values $TestValues --generate-name
        } > "$($chart.Name)-compiled.yaml"

        Write-Build Yellow "kubeconform template $($chart.Name) --values $TestValues --generate-name"
        Invoke-Native {
            kubeconform -strict -ignore-missing-schemas -schema-location default -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' "-verbose" -output pretty "$($chart.Name)-compiled.yaml"
        }
    }
}
