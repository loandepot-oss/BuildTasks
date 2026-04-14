Add-BuildTask BuildHelp @{
    If   = { $script:DocsPath }
    Jobs = "ImportModule", "GenerateMarkdown", "GenerateHelp"
}
