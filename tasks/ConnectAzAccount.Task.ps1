Add-BuildTask ConnectAzAccount @{
    If = ($null -eq (Get-AzContext -ErrorAction SilentlyContinue) )
    Jobs = {
            Write-Build Yellow "No Azure context found. Connecting to Azure..."

            $token = Get-Content -Raw $env:AZURE_FEDERATED_TOKEN_FILE
            Connect-AzAccount `
            -ServicePrincipal `
            -Tenant       $env:AZURE_TENANT_ID `
            -ClientId     $env:AZURE_CLIENT_ID `
            -FederatedToken $token

            $AzContext = Get-AzContext
            Write-Build Green "Connected to Azure as $($AzContext.Account.Id) in subscription $($AzContext.Subscription.Name)"
        }
}
