Add-BuildTask AnalyzeModule @{
    Outputs = {
        if ($Clean) {
            $BuildRoot # guaranteed to be old
        } else {
            "$script:OutputPath${/}results.sarif"
        }
    }
    Inputs = {
        Get-ChildItem $ModuleBase -Recurse -File
        $Tests = Join-Path $BuildRoot [Tt]ests | Resolve-Path
        Get-ChildItem $Tests -Recurse -File -Filter *.tests.ps1
    }
    Jobs = "BuildModule", {
        $ScriptAnalyzer = @{
            IncludeDefaultRules = $true
            Path                = $ManifestPath -replace "d1$","*1"
            Settings            = Get-Item "$BuildRoot/PSScriptAnalyzerSettings.psd1",
                                            "$BuildRoot/../PSScriptAnalyzerSettings.psd1" -ErrorAction SilentlyContinue |
                                    Select-Object -First 1 -ExpandProperty FullName
        }

        "Analyzing $($ScriptAnalyzer.Path)..."
        $results = Invoke-ScriptAnalyzer @ScriptAnalyzer
        if (Get-Module ConvertToSARIF -List) {
            Write-Verbose "Converting ScriptAnalyzer results to SARIF..."
            $results | ConvertToSARIF\ConvertTo-SARIF -FilePath "$script:OutputPath/results.sarif"
        } else {
            Write-Warning "ConvertToSARIF module not found. Sarif results will not be generated. Please add ConvertToSARIF to your RequiredModules.psd1 file."
        }

        if ($results) {
            'One or more PSScriptAnalyzer errors/warnings were found.'
            'Please investigate or add the required SuppressMessage attribute.'
            $results | Format-Table -AutoSize
        }
    }
}

# Basically just an alias for backwards compatibility
Add-BuildTask Analyze AnalyzeModule
