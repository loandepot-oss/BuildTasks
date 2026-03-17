Add-BuildTask HelmUpdateValuesSchema @{
    # TODO: This desparately needs working inputs/outputs
    jobs = "HelmInstall", "InstallGithubTools", "ConnectAzACR", {
        foreach ($Chart in $script:HelmCharts) {
            Set-Location $Chart.Directory
            Write-Build Yellow "helm dependency update $($Chart.DirectoryName)"
            # This creates a `charts` subdirectory with the dependencies i.e. devops-library
            # In general, we don't want to commit those, but we need the schemas
            Invoke-Native { helm dependency update . --skip-refresh }
            Invoke-Native { helm schema }
        }
    }
}
