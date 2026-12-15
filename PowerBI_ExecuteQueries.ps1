$TenantId = "asdf"
$DatasetId = "asdf" 

Connect-PowerBIServiceAccount -ServicePrincipal -Credential (Get-Credential) -Tenant $TenantId
$ClientId = $SpInlog.ClientId

$Body = @"
{
  "queries": [
    {
      "query": "EVALUATE VALUES('Date'[Date])"
    }
  ],
  "serializerSettings": {
    "includeNulls": true
  }
}
"@ 

Invoke-PowerBIRestMethod -Method POST -Url https://api.powerbi.com/v1.0/myorg/datasets/$DatasetId/executeQueries -Body $Body -verbose
