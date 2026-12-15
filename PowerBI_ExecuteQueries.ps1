$TenantId = "05baed4d-e049-45c7-b47d-c99c66fdb589"
$DatasetId = "9755c023-e27a-418a-9665-337cacfb5e71" 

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
