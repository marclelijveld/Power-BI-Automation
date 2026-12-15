Connect-PowerBIServiceAccount

$StartDate = Get-Date .AddDays(-30) -Format "yyyy-MM-dd"

$DefineDate = "2023-05-02" #Format YYYY-MM-DD
$FolderName = "AuditLogsDump"
$OutputLocation = "c:\"

# Create folder to dump results
$Fullpath = $OutputLocation + $FolderName
 if (-not (Test-Path $Fullpath)) {
        # Destination path does not exist, let's create it
        try {
            New-Item -Path $Fullpath -ItemType Directory -ErrorAction Stop
        } catch {
            throw "Could not create path '$Fullpath'!"
        }
    }

# Run script
$StartTime = $DefineDate + "T00:00:00"
$EndTime = $DefineDate + "T23:59:59"
$CollectActivities = Get-PowerBIActivityEvent -StartDateTime $StartTime -EndDateTime $EndTime -ActivityType ViewReport 

# Write audit logs to file
$DefaultFilePath = $Fullpath + "\" + $DefineDate + "_"
$OutputLocation = $DefaultFilePath + 'AuditLog' + '.json'
$CollectActivities  | Out-File $OutputLocation -ErrorAction Stop
Write-Host "Auditlogs for $DefineDate saved on defined location" -ForegroundColor Green
