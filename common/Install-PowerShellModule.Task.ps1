Add-BuildTask Install-PowerShellModule @{
    If      = { Test-Path $BuildRoot/*.requires.psd1 }
    Inputs  = { "$BuildRoot/*.requires.psd1" }
    Outputs = { "$OutputPath/*.requires.psd1" }
    Jobs    = (Get-Command "$PSScriptRoot/../scripts/Install-PowerShellModule.ps1").ScriptBlock,
    { Copy-Item "$BuildRoot/*.requires.psd1" -Destination "$OutputPath/" }
}
