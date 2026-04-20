Add-BuildTask GenerateHelp @{
    If  = {
        $ExportedCommands = (Get-Module $ManifestPath -ListAvailable).ExportedCommands.Values
        if ($ExportedCommands.Count -eq 0) {
            return $false
        }
    }
    Inputs  = { Get-ChildItem -Path $DocsPath -Filter '*.md' -Recurse }
    Outputs = { "$ModuleBase/en-US/${ModuleName}-help.xml" }
    Jobs = "BuildModule", {
        $locales = (Get-ChildItem -Path $DocsPath -Directory).Name
        foreach ($locale in $locales)
        {
            $ExternalHelp = @{
                ErrorAction = 'SilentlyContinue'
                Force       = $true
                OutputPath  = "$ModuleBase/$locale"
                Path        = "$DocsPath/$locale"
            }

            # Generate the module's primary MAML help file.
            "Creating new External help for [$ModuleName]..."
            $null = New-ExternalHelp @ExternalHelp
        }
    }
}
