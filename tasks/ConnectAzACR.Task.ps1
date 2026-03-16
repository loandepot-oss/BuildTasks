Add-BuildTask ConnectAzACR @{
    Jobs = {
        $RegistryName = "$($script:ACRName).azurecr.io"

        # Use the OIDC plugin token if available, otherwise get one from the Az context
        if ($env:AZURE_ACCESS_TOKEN) {
            Write-Build Gray "Using AZURE_ACCESS_TOKEN from OIDC plugin"
            $AccessToken = $env:AZURE_ACCESS_TOKEN
        } else {
            # Need an Az context to get a token — ensure ConnectAzAccount has run
            if ($null -eq (Get-AzContext -ErrorAction SilentlyContinue)) {
                throw "No AZURE_ACCESS_TOKEN and no Az context. Run ConnectAzAccount first or provide AZURE_ACCESS_TOKEN."
            }
            Write-Build Gray "Acquiring access token from Az context..."
            $AccessToken = (Get-AzAccessToken -ResourceUrl "https://management.azure.com/").Token
        }

        # Exchange the access token for an ACR refresh token
        Write-Build Gray "Exchanging access token for ACR refresh token..."
        $RefreshToken = (Invoke-RestMethod -Uri "https://$RegistryName/oauth2/exchange" -Method Post -Body @{
            grant_type   = "access_token"
            service      = $RegistryName
            access_token = $AccessToken
            tenant       = $env:AZURE_TENANT_ID
        }).refresh_token

        # Log into the ACR with helm
        Write-Build Gray "helm registry login $RegistryName"
        $RefreshToken | helm registry login $RegistryName --username "00000000-0000-0000-0000-000000000000" --password-stdin
    }
}
