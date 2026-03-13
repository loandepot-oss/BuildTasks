Add-BuildTask HelmPackChart @{
    If      = ($script:HelmChartRoot)
    Inputs  = {
        Get-ChildItem $script:HelmChartRoot -File -Recurse
    }
    Outputs = {
       $OutputFiles = Get-ChildItem $script:ChartOutputRoot -File -Recurse
       if (-not $OutputFiles) { $OutputFiles = $BuildRoot }
       $OutputFiles
    }
    Jobs    = {
        $script:ChartPackRoot = New-Item $script:ChartOutputRoot -ItemType Directory -Force -ErrorAction SilentlyContinue
        foreach ($Chart in $script:HelmCharts) {
            $options = @(
                "--destination", (Join-Path $script:ChartPackRoot $Chart.DirectoryName),
                "--version", $script:Version.SemVer,
                "--app-version", $script:Version.SemVer
            )
            Write-Build Gray "helm package $($Chart.Directory) $($options -join ' ')"
            helm package $Chart.Directory $options
        }
    }
}
