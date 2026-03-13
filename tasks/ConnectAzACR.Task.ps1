Add-BuildTask ConnectAzACR @{
    Jobs = "ConnectAzAccount", {
        Write-Build Gray "Connect-AzContainerRegistry -Name $($script:ACRName)"
        Connect-AzContainerRegistry -Name $script:ACRName
    }
}
