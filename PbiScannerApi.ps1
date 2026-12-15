# Sign in to Power BI Service with Admin account
Connect-PowerBIServiceAccount

# Connect with SPN
$TenantId = "asdf"
Connect-PowerBIServiceAccount -ServicePrincipal -Credential (Get-Credential) -Tenant $TenantId
$ClientId = $SpInlog.ClientId

$body = @"
{
  "workspaces": [
    "63d59b99-6689-4675-b7c6-dc173be65711"
  ]
}
"@ 

# Start scan
$StartScanCall = "https://api.powerbi.com/v1.0/myorg/admin/workspaces/getInfo?lineage=True&datasourceDetails=True&datasetSchema=True&datasetExpressions=True"
$StartScan = Invoke-PowerBIRestMethod -Method POST -Url $StartScanCall -Body $body -Verbose 
$GetId = $StartScan | ConvertFrom-Json

# Scan status
$ScanStatusCall = "https://api.powerbi.com/v1.0/myorg/admin/workspaces/scanStatus/" + $GetId.id
$GetScanStatus = Invoke-PowerBIRestMethod -Method GET -Url $ScanStatusCall | ConvertFrom-Json
$GetScanStatus

# Get Scan Results
$ScanRresultsCall = "https://api.powerbi.com/v1.0/myorg/admin/workspaces/scanResult/" + $GetScanStatus.id
$GetScanResults = Invoke-PowerBIRestMethod -Method GET -Url $ScanRresultsCall | ConvertFrom-Json
$GetScanResults