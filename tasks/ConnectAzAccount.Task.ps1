Add-BuildTask ConnectAzAccount @{
    If = ($null -eq (Get-AzContext -ErrorAction SilentlyContinue) )
    Jobs = {
            Write-Build Yellow "No Azure context found. Connecting to Azure..."

            # if ($env:AZURE_FEDERATED_TOKEN_FILE -and $env:AZURE_CLIENT_ID -and $env:AZURE_TENANT_ID) {
            #     Write-Build Gray "Using workload identity federation (OIDC)"
            #     $FederatedToken = Get-Content $env:AZURE_FEDERATED_TOKEN_FILE -Raw
            #     Connect-AzAccount -ServicePrincipal -ApplicationId $env:AZURE_CLIENT_ID -TenantId $env:AZURE_TENANT_ID -FederatedToken $FederatedToken -Environment AzureCloud | Out-Null
            # } elseif ($env:AZURE_CLIENT_ID -and $env:AZURE_CLIENT_SECRET -and $env:AZURE_TENANT_ID) {
            #     Write-Build Gray "Using service principal authentication from environment variables"
            #     $SecurePassword = ConvertTo-SecureString $env:AZURE_CLIENT_SECRET -AsPlainText -Force
            #     $Credential = New-Object System.Management.Automation.PSCredential($env:AZURE_CLIENT_ID, $SecurePassword)
            #     Connect-AzAccount -ServicePrincipal -Credential $Credential -Tenant $env:AZURE_TENANT_ID | Out-Null
            # } else {
            #     Write-Build Gray "Using interactive authentication"
            #     Connect-AzAccount | Out-Null
            # }

            $AzContext = Get-AzContext
            Write-Build Green "Connected to Azure as $($AzContext.Account.Id) in subscription $($AzContext.Subscription.Name)"
        }
}
