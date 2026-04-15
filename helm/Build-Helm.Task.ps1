Add-BuildTask Build-Helm @{
    # TODO: This desparately needs working inputs/outputs
    jobs = "Install-Helm", "Install-GitHubTools", "Connect-AzACR", {
        foreach ($Chart in $script:HelmCharts) {
            Set-Location $Chart
            Write-Build Yellow "helm dependency build $Chart"
            # If the developers have not already done so
            # This may create a `charts` subdirectory with the dependencies i.e. devops-library
            # In general, we don't care if they commit those, but we need them for the schemas to be complete
            Invoke-Native { helm dependency build . } -ExceptionalExit
            Write-Build Yellow "helm schema"
            Invoke-Native { helm schema } -ExceptionalExit
        }
    }
}
