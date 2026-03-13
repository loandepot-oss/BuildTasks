Add-BuildTask HelmUpdateValuesSchema @{
    jobs = {
        foreach ($Chart in $script:HelmCharts) {
            # # Don't publish schema for library charts (Helm has a bug where it expects the values if you have one)
            if ((Get-Content "$($Chart.Directory)\Chart.yaml" | ConvertFrom-Yaml).type -eq "library") {
                continue
            }

            Write-Build Yellow "Updating schema for charts/$($Chart.Name)"

            Set-Location $Chart.Directory
            Write-Build Yellow "helm dependency update $($Chart.Name)"
            # This creates a `charts` subdirectory with the dependencies i.e. devops-library
            # In general, we don't want to commit those, but we need the schemas
            Invoke-Native { helm dependency update . --skip-refresh }
            try {
                Invoke-Native { helm plugin install https://github.com/dadav/helm-schema } -ErrorAction Stop
            } catch {
                Write-Warning "Failed to install helm-schema plugin: $_"
                helm plugin install https://github.com/dadav/helm-schema --verify=false # Invoke-Native throws an internalerror here
            }
            Invoke-Native { helm schema }
        }
    }
}
