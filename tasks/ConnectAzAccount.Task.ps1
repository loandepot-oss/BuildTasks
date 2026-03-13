Add-BuildTask ConnectAzAccount @{
    If   = ($null -eq (Get-AzContext -ErrorAction SilentlyContinue) )
    Jobs = {
        Write-Build Yellow "No Azure context found. Connecting to Azure..."
        # https://learn.microsoft.com/en-us/entra/identity/managed-identities-azure-resources/how-to-use-vm-token

        $tokenResponse = Invoke-RestMethod -Uri "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://management.azure.com/" -Headers @{
            Metadata="true"
            object_id="04ab2ba0-e41d-49da-b46a-4b3a04d5a14c"
            client_id="ebbd70ba-fbf7-45ac-a278-81df62ec26e5"
            msi_res_id="/subscriptions/e053084c-6fbc-4b4f-a2a2-88f0d093b393/resourcegroups/rg-sharedresources-azusw2-dvo-sg1/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-harness-azusw2-dvo-sg1"
        }
        Write-Build Gray ($tokenResponse | ConvertTo-Json)
        # $token = Get-Content -Raw $env:AZURE_FEDERATED_TOKEN_FILE
        # $token = 'eyJhbGciOiJSUzI1NiIsImtpZCI6IjBfME9ZZDZQWXhqbnNKYVVyTHVSSW1DbHc3bWxwZmFuUFBLRDBRRmNFUUkifQ.eyJhdWQiOlsiYXBpOi8vQXp1cmVBRFRva2VuRXhjaGFuZ2UiXSwiZXhwIjoxNzczNDM5MDQxLCJpYXQiOjE3NzM0MzU0NDEsImlzcyI6Imh0dHBzOi8vd2VzdHVzMi5vaWMucHJvZC1ha3MuYXp1cmUuY29tLzE5NDc5Zjg4LThlYWMtNDVkMi1hMWJmLTY5ZDMzODU0YTNmYS9lNGE1NGQxNy0xZDg3LTQwZGEtYmM1OC1lM2Y0YWM4MDY5ZGEvIiwianRpIjoiMDdmN2YxMmEtYzVhMS00NWE2LTgzNTktMzk0MmVmZWNkM2ZlIiwia3ViZXJuZXRlcy5pbyI6eyJuYW1lc3BhY2UiOiJoYXJuZXNzIiwibm9kZSI6eyJuYW1lIjoiYWtzLW5waGFybnNsMDEtMjE1MDc3NjQtdm1zczAwMDAwMCIsInVpZCI6IjRmZTdlZTJiLTMxNWQtNGE4Yy1iZGViLWY1ZjU0N2RhZmNlNCJ9LCJwb2QiOnsibmFtZSI6Imhhcm5lc3NjaS1idWlsZC13OHZjOHNybCIsInVpZCI6ImM4Nzc5MGMyLWQyODYtNGJjYy05OGQwLTcxNjk5NGViZjdkOSJ9LCJzZXJ2aWNlYWNjb3VudCI6eyJuYW1lIjoiZGVmYXVsdCIsInVpZCI6ImM4OTkzOTY2LTRiMGYtNDU3ZS05ZjhkLTRkYjI5NzMwNjcyYSJ9fSwibmJmIjoxNzczNDM1NDQxLCJzdWIiOiJzeXN0ZW06c2VydmljZWFjY291bnQ6aGFybmVzczpkZWZhdWx0In0.re-c4ioOzsbleyTzaEDfyTa5FZDS3ANwQyotma3ZTg642BhUGmOE3gB79eNw1Sap-XqHkozyf1t4ZhvcKqqW9O2wf4t82QkYRyB2XXiTvjjrBDHWxkp0tOh6DejJ19b04ddzFjHf8KHgS8V4gDa3kc5w8aF-0h8rkfz9H1YVCd59JztuGStrunDrqU_5oEviJ_lA7MqkL1QqjC274YVado_lTahvonJtSsZt_nTsnWcLTTKBjJ0LcuS7QvC74-bJuFr3HwKxz9f9qbO314H78y4FID1nfCdKceALeWY3p-Vd-w-JS2oqIRVj_h42QpE76lOA4RqOSfG872n1p5UwUiiuXD-dOn-irEkAeGWrxPP9WeUaDEfqflpNmah483Ld5oze9kXzB_1G-GO9qkOcIs0936TdE_SJxNC4hDv0vtLJkqP0mJrRHWJTQosHMnaOBqYCjjbL6uqPApmVwMEuwP54dee3fRrsMgu5K6aTMmO2jwq3Y5A0V9nlu9bhrj6JR-yp-OuBtvMMm_6x7q_Uc7l923_slGOhWp9FqNtn1uRz5ZRnkuJC-iv_cLqzDLjFKMxlsKy7aHGSwpGfAKR2G_CehPw95HBV4puAwCJTMcBVRsuX1z5gDqdO4rvAaQrSz_u5bZSDMreUzYbdxeHe2Q3TUqW1154Csece7VW6ZfY'
        # Write-Build Gray "Token: $token"
        # Connect-AzAccount `
        #     -Tenant       '19479f88-8eac-45d2-a1bf-69d33854a3fa' `
        #     -ApplicationId     '04ab2ba0-e41d-49da-b46a-4b3a04d5a14c' `
        #     -FederatedToken $token
            
        #     # ObjectID
        #     # -ApplicationId     '04ab2ba0-e41d-49da-b46a-4b3a04d5a14c' 
        $AzContext = Get-AzContext
        Write-Build Green "Connected to Azure as $($AzContext.Account.Id) in subscription $($AzContext.Subscription.Name)"
    }
}
