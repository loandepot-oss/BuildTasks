Add-BuildTask HelmPackChart @{
    If      = ($script:HelmChartRoot)
    Inputs  = {
        foreach ($Chart in $script:HelmCharts) {
            $DepsDir = Join-Path $Chart.Directory "charts"
            Get-ChildItem $Chart.Directory -File -Recurse | Where-Object {
                -not $_.FullName.StartsWith($DepsDir) -and
                $_.Name -notin 'Chart.lock', 'values.schema.json'
            }
        }
    }
    Outputs = {
        foreach ($Chart in $script:HelmCharts) {
            Join-Path $script:ChartOutputRoot $Chart.DirectoryName "$($Chart.DirectoryName)-$($script:Version.SemVer).tgz"
        }
    }
    Jobs    = "GetVersion", {
        foreach ($Chart in $script:HelmCharts) {
            $Destination = Join-Path $script:ChartOutputRoot $Chart.DirectoryName
            New-Item $Destination -ItemType Directory -Force -ErrorAction SilentlyContinue | Out-Null
            $options = @(
                "--destination", $Destination,
                "--version", $script:Version.SemVer,
                "--app-version", $script:Version.SemVer
            )
            Write-Build Gray "helm package $($Chart.Directory) $($options -join ' ')"
            helm package $Chart.Directory $options
        }
    }
}
