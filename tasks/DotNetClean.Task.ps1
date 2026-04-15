Add-BuildTask DotNetClean @{
    Jobs    = {    
        Write-Build Yellow "dotnet clean $Name"
        dotnet clean $dotnetSolution         
    }
}
