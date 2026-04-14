Add-BuildTask TestModule @{
    Inputs  = {
        Get-ChildItem $ModuleBase -Recurse -File
        $Tests = Join-Path $BuildRoot [Tt]ests | Resolve-Path
        Get-ChildItem $Tests -Recurse -File -Filter *.tests.ps1
    }
    Outputs = {
        if ($Clean) {
            $BuildRoot # guaranteed to be old
        } else {
            "$TestResultsRoot${/}TestResult.xml"
        }
    }
    Jobs    = "ImportModule", {

        # For PowerShell Modules with classes to work in tests:
        # 1. The $OutputPath directory must be first on Env:PSModulePath
        # 2. The $ModuleName directory must be in $OutputPath directory
        # 3. The $ModuleName.psd1 file must be in the $ModuleName directory
        if (-not (Test-Path $script:ManifestPath)) {
            throw "Cannot test module if it's not in $script:ManifestPath"
        } else {
            $TestModulePath = @($script:OutputPath) + @($Env:PSModulePath -split [IO.Path]::PathSeparator -ne $script:OutputPath) -join ([IO.Path]::PathSeparator)
            $Env:PSModulePath, $OldModulePath = $TestModulePath, $Env:PSModulePath
            try {
                Write-Output (@(
                        "Set PSModulePath:"
                        $Env:PSModulePath
                        ""
                        "Module Under Test at: $ManifestPath"
                        Get-Module $ModuleName -ListAvailable | Format-Table Version, Path | Out-String
                        ""
                        "Module Imported:"
                        Get-Module $ModuleName -ErrorAction SilentlyContinue | Format-Table Version, Path | Out-String
                    ) -join "`n")

                $Pester = @{
                    Path = "$BuildRoot/[Tt]ests" | Convert-Path
                }

                if ($Script:RequiredCodeCoverage -gt 0.00) {
                    $Pester += @{
                        CodeCoveragePath          = [IO.Path]::ChangeExtension($ManifestPath, ".psm1")
                        CodeCoverageOutputPath    = "$TestResultsRoot/coverage.xml"
                        CodeCoveragePercentTarget = $RequiredCodeCoverage
                    }
                }

                Test-WithPester @Pester

            } finally {
                Write-Verbose "Restoring PSModulePath to $OldModulePath" -Verbose
                $Env:PSModulePath = $OldModulePath
            }
        }
    }
}
