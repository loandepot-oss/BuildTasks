Add-BuildTask HelmPushChart @{
    If   = ($script:HelmChartRoot)
    Jobs = "HelmPackChart", "ConnectAzACR", {
        if ($BuildSystem -ne 'None' -and
            $BranchName -in "master", "main" -or
            $BranchName -like "release*" -or
            $BranchName -like "acurley*" -or
            $BranchName -like "hotfix*") {

            foreach ($Chart in $script:HelmCharts) {
                $ChartToPush = Get-ChildItem (Join-Path $script:ChartOutputRoot $Chart.DirectoryName) -Filter *.tgz | Select-Object -Last 1
                Write-Build Gray "helm push $($ChartToPush.FullName) oci://$($script:ACRName).azurecr.io/helm/$($ChartToPush.Directory.Name)"
                Invoke-Native { helm push $ChartToPush.FullName "oci://$($script:ACRName).azurecr.io/helm" }
            }

        } else {
            Write-Warning ("Skipping push: To push charts ensure that...`n" +
                "`t* You are in a known build system (Current: $BuildSystem)`n" +
                "`t* You are committing to the main or release or hotfix branch (Current: $BranchName) `n")
        }
    }
}
