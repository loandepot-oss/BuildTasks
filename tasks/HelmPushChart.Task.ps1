Add-BuildTask HelmPushChart @{
    If   = ($script:HelmCharts)
    Jobs = "HelmPackChart", "ConnectAzACR", {
        if ($BuildSystem -ne 'None' -and
            $BranchName -in "master", "main" -or
            $BranchName -like "release*" -or
            $BranchName -like "acurley*" -or
            $BranchName -like "hotfix*") {

            foreach ($Chart in $script:HelmCharts) {
                # If this sort turns out to not be enough, we need to split the name and cast to [semver] to sort
                $ChartToPush = Get-ChildItem (Join-Path $script:ChartOutputRoot $Chart.Name) -Filter *.tgz | Sort-Object LastWriteTime | Select-Object -Last 1
                Write-Build Gray "helm push $($ChartToPush.FullName) oci://$($script:ACRName).azurecr.io/helm"
                Invoke-Native { helm push $ChartToPush.FullName "oci://$($script:ACRName).azurecr.io/helm" }
            }

        } else {
            Write-Warning ("Skipping push: To push charts ensure that...`n" +
                "`t* You are in a known build system (Current: $BuildSystem)`n" +
                "`t* You are committing to the main or release or hotfix branch (Current: $BranchName) `n")
        }
    }
}
