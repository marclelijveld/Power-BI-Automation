# Run parameters, please specify below parameters
$WorkspaceName = "" #Here it is the workspace name! Not the id! 
$DatasetName = "" #Also known as database name

# Base variables
$PbiBaseConnection = "powerbi://api.powerbi.com/v1.0/myorg/"
$XmlaEndpoint = $PbiBaseConnection + $WorkspaceName

# Cancel refresh
$Script = 
@"
   <Cancel xmlns="http://schemas.microsoft.com/analysisservices/2003/engine">
     <SessionID>0175483B-EE3B-4071-8D64-87BCFDE80497</SessionID>
    </Cancel>
"@

Invoke-ASCmd -Query $Script -Server: $XmlaEndpoint -Database $DatasetName