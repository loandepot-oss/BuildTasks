Add-BuildTask GenerateMarkdown @{
    If      = {
        $ExportedCommands = (Get-Module $ManifestPath -ListAvailable).ExportedCommands.Values
        if ($ExportedCommands.Count -eq 0) {
            return $false
        }
        foreach($Command in $ExportedCommands) {
            $Source = Get-ChildItem -Path $BuildRoot -Recurse -Filter "$($Command.Name).*" -ErrorAction Ignore

            # If any of the source files are newer than their markdown file, we need to update
            $HelpFile = $Source.Where({ $_.Extension -eq '.md' }, 'First')
            $SourceFile = $Source.Where({ $_.Extension -ne '.md' }) |
                Sort-Object LastWriteTime -Descending |
                Select-Object -First 1
            if (!$HelpFile -or !$SourceFile -or $HelpFile.LastWriteTime -lt $SourceFile.LastWriteTime) {
                return $true
            }
        }
    }
    Inputs = { Get-ChildItem -Path $ManifestPath }
    Outputs = {
        # Outputs can't be empty, so if there's no markdown, generate it.
        Get-ChildItem -Path $DocsPath -Filter "$ModuleName.md" -Recurse -ErrorAction Ignore && Get-Item -Path $script:OutputPath
    }
    Jobs    = "BuildModule", {
        if (Get-ChildItem -Path $DocsPath -Filter "$ModuleName.md" -Recurse -ErrorAction Ignore) {
            # This should update all help files and with -Force, remove help files for missing commands
            Update-MarkdownHelpModule -Path (Join-Path $DocsPath en-US) -RefreshModulePage -AlphabeticParamsOrder -ExcludeDontShow -Force |
                ForEach-Object {
                    # Fake update things
                    $_.LastWriteTime = Get-Date
                    $_
                } | Format-Table
        } else {
            $MarkdownHelp = @{
                AlphabeticParamsOrder = $true
                Locale                = 'en-US'
                Module                = $ModuleName
                OutputFolder          = (Join-Path $DocsPath en-US)
                WithModulePage        = $true
            }

            # ErrorAction is set to SilentlyContinue so this
            # command will not overwrite an existing Markdown file.
            "Creating new Markdown help for [$ModuleName]..."
            New-MarkdownHelp @MarkdownHelp | Format-Table
        }
    }
}
