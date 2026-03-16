Add-BuildTask HelmUpdateValuesSchema @{
    # TODO: This desparately needs working inputs/outputs
    jobs = "ConnectAzACR", {
        foreach ($Chart in $script:HelmCharts) {
            $ChartContent = Get-Content "$($Chart.Directory)\Chart.yaml" | ConvertFrom-Yaml
            # # Don't publish schema for library charts (Helm has a bug where it expects the values if you have one)
            if ($ChartContent.type -eq "library") {
                continue
            }
            if ('devops-library' -notin $ChartContent.dependencies.name) {
                Write-Build Yellow "Chart $($Chart.DirectoryName) does not depend on devops-library, adding it..."
                @(
                    'dependencies:'
                    '- name: devops-library'
                    '  version: ">=0.9.0"'
                    '  repository: oci://crazusw2dvosl1.azurecr.io/helm'
                ) | Add-Content -Path "$($chart.Directory)/Chart.yaml"
            }
            Write-Build Yellow "Updating schema for charts/$($Chart.DirectoryName)"

            Set-Location $Chart.Directory
            Write-Build Yellow "helm dependency update $($Chart.DirectoryName)"
            # This creates a `charts` subdirectory with the dependencies i.e. devops-library
            # In general, we don't want to commit those, but we need the schemas
            # Invoke-Native { 
            helm dependency update . --skip-refresh 
            # }
            try {
                Invoke-Native { helm plugin install https://github.com/dadav/helm-schema } -ErrorAction Stop
            } catch {
                if ($_.ErrorRecord.Exception.Message -ilike "*Use --verify=false to skip verification*") {
                    helm plugin install https://github.com/dadav/helm-schema --verify=false # Invoke-Native throws an internalerror here
                }
            }
            Invoke-Native { helm schema }
        }
    }
}
