function Test-WithPester {
    <#
        .Synopsis
            Wrap Invoke-Pester for Invoke-Build
        .Description
            Wrap Invoke-Pester to support RequiredModules specifying the Pester version.
            Pester 5 only — v4 is not supported.
    #>
    [CmdletBinding(DefaultParameterSetName = "NoCoverage")]
    param(
        # The source root, where RequiredModules, Source, and Tests live
        $Path = $script:BuildRoot,

        # The output path, by convention: TestResult.xml in your test results folder
        $TestResultOutputPath = $(if ($script:TestResultOutputPath) { $script:TestResultOutputPath } else { "$TestResultsRoot/TestResult.xml" }),

        # The version of Pester to use (by default, reads RequiredModules)
        [Version]$Version,

        [ValidateScript({
            if (($Problems = $_.Keys -notin "Tag", "ExcludeTag", "ExcludeTags")) {
                throw "Filter only accepts 'Tag' and 'ExcludeTag', not: $($Problems -join ', ')"
            }
            if ($_.Keys -contains "ExcludeTags") {
                Write-Warning "ExcludeTags is deprecated, please use ExcludeTag"
            }

            $true
        })]
        $Filter = $(if ($script:PesterFilter) { $script:PesterFilter } elseif($BuildSystem -ne "None") { @{ "ExcludeTag" = 'NoCI' } }),

        # Path to files where code coverage should be measured
        [Parameter(ParameterSetName = "CodeCoverage", Mandatory)]
        $CodeCoveragePath,

        # Path to files where code coverage should be measured
        [Parameter(ParameterSetName = "CodeCoverage", Mandatory)]
        $CodeCoverageOutputPath,

        # Code coverage percent as a decimal
        [Parameter(ParameterSetName = "CodeCoverage", Mandatory)]
        $CodeCoveragePercentTarget = $Script:RequiredCodeCoverage
    )

    if (!$Version) {
        $Version = Get-Item $Path/RequiredModules.psd1, $Script:BuildRoot/RequiredModules.psd1 -ErrorAction SilentlyContinue |
            Select-Object -First 1 |
            Import-Metadata |
            ForEach-Object { $_.Pester -Split "[[,]" } |
            Where-Object { $_ -as [Version] } |
            Select-Object -First 1
    }

    if ($Version) {
        Write-Information "$($PSStyle.Formatting.Verbose)Using Pester v$Version" -InformationAction Continue
    }
    if ($Filter) {
        Write-Information "$($PSStyle.Formatting.Verbose)Using Pester Filter:`n$(if($Filter.Tag) { "  Tag:" + ($Filter.Tag -join ',') + "`n" }) $(if($Filter.ExcludeTag) { "  ExcludeTag:" + ($Filter.ExcludeTag -join ',') + "`n" })" -InformationAction Continue
    }

    # Force reimporting Pester
    Get-Module Pester -All | Remove-Module -Force -Verbose:$false

    $PesterModule = @{
        Name           = "Pester"
        MinimumVersion = if ($Version) { $Version } else { "5.3.0" }
    }

    $Configuration = @{
        Run = @{
            Path    = $Path
            Passthru = $true
        }
        Filter = $Filter
        TestResult = @{
            Enabled    = $true
            OutputPath = $TestResultOutputPath
        }
        Debug = @{
            ShowNavigationMarkers = $Host.Name -match "Visual Studio Code"
        }
        Output = @{
            Verbosity  = if ($ENV:AGENT_DIAGNOSTIC -eq 'True') { "Diagnostic" } elseif ($VerbosePreference -eq "Continue") { "Detailed" } else { "Normal" }
            RenderMode = "Ansi"
            CIFormat   = $BuildSystem
        }
    }
    if ($PSCmdlet.ParameterSetName -eq "CodeCoverage") {
        $Configuration['CodeCoverage'] = @{
            Enabled               = $true
            Path                  = $CodeCoveragePath
            OutputPath            = $CodeCoverageOutputPath
            CoveragePercentTarget = $CodeCoveragePercentTarget * 100
            UseBreakpoints        = $false
        }
    }
    $PesterOptions = @{
        Config = New-PesterConfiguration $Configuration
    }

    Import-Module @PesterModule -Verbose:$false
    $results = Invoke-Pester @PesterOptions

    if ($null -eq $results -or $results.FailedCount -gt 0 -or $results.FailedContainersCount -gt 0) {
        throw "##[error]Failed Pester tests."
    }

    if ($PSCmdlet.ParameterSetName -eq "CodeCoverage") {
        $ExecutedPercent = if ($results.CodeCoverage.NumberOfCommandsExecuted) {
            $results.CodeCoverage.NumberOfCommandsExecuted / $results.CodeCoverage.NumberOfCommandsAnalyzed
        } else {
            $results.CodeCoverage.CommandsExecutedCount / $results.CodeCoverage.CommandsAnalyzedCount
        }
        if ($ExecutedPercent -lt $CodeCoveragePercentTarget) {
            throw ("##[error]Failed {0:P} code coverage is below {1:P}." -f $ExecutedPercent, $CodeCoveragePercentTarget)
        }
    }
}

Add-BuildTask InvokePester @{
    <#
        DO NOT USE InvokePester to test PowerShell Modules -- use the TestModule task.
        We need this because the TestModule task is very module-centric and requires code coverage
    #>
    Inputs = {
        Get-ChildItem $BuildRoot -Recurse -File
    }
    Outputs = {
        if (!$script:TestResultOutputPath) {
            $script:TestResultOutputPath = "$TestResultsRoot/TestResult.xml"
        }
        if ($Clean) {
            $BuildRoot # guaranteed to be old
        } else {
            $TestResultOutputPath
        }
    }

    # This is the simplest Pester test, with no code coverage
    Jobs    = {
        Test-WithPester -Verbose:$($script:VerbosePreference -eq "Continue")
    }
}
