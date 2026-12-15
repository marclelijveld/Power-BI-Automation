# =================================================================================================================================================
# Check if Power BI Module is available, if not install
# =================================================================================================================================================
$moduleName = Get-Module -ListAvailable -Verbose:$false | Where-Object { $_.Name -eq "MicrosoftPowerBIMgmt" } | Select-Object -ExpandProperty Name;
if ([string]::IsNullOrEmpty($moduleName)) {
    Write-Host -ForegroundColor White "==============================================================================";
    Write-Host -ForegroundColor White  "Install module MicrosoftPowerBIMgmt...";
    Install-Module MicrosoftPowerBIMgmt -SkipPublisherCheck -AllowClobber -Force
    Write-Host -ForegroundColor White "==============================================================================";
}

# =================================================================================================================================================
# Generic Tasks
# =================================================================================================================================================

# For documentation, please see:
# https://learn.microsoft.com/en-us/rest/api/fabric/core/git/update-from-git
# https://learn.microsoft.com/en-us/rest/api/fabric/core/git/get-status

$baseUrl = "https://api.fabric.microsoft.com/v1"
$workspaceName = "Deploy PBI as code [Dev]"
$UpnInput = "user@domain.com"
$PwdInput = "asdf"

param
(
    [parameter(Mandatory = $true)] [String] $baseUrl,            # The Fabric API base url, normally "https://api.fabric.microsoft.com/v1"
    [parameter(Mandatory = $true)] [String] $workspaceName,      # The name of the workspace,
    [parameter(Mandatory = $true)] [String] $UpnInput,                       
    [parameter(Mandatory = $true)] [String] $PwdInput
)

function GetErrorResponse($exception) {
    # Relevant only for PowerShell Core
    $errorResponse = $_.ErrorDetails.Message

    if(!$errorResponse) {
        # This is needed to support Windows PowerShell
        $result = $exception.Response.GetResponseStream()
        $reader = New-Object System.IO.StreamReader($result)
        $reader.BaseStream.Position = 0
        $reader.DiscardBufferedData()
        $errorResponse = $reader.ReadToEnd();
    }

    return $errorResponse
}

# =================================================================================================================================================
# Authorization tasks
# =================================================================================================================================================

Write-Output "Retrieve the Service Account credentials from the Automation Account credential.."
    $User = $UserInput 
    $Pwd = $PwdInput | ConvertTo-SecureString -asPlainText -Force
    $Credential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList $User, $Pwd

Connect-PowerBIServiceAccount -Credential $Credential
$fabricToken = Get-PowerBIAccessToken -AsString
# $fabricToken

# =================================================================================================================================================
# Main code
# =================================================================================================================================================

try {
    $fabricHeaders = @{
        'Content-Type' = "application/json"
        'Authorization' = "{0}" -f $fabricToken
    }

    $getWorkspacesUrl = "{0}/workspaces" -f $baseUrl
    $workspaces = (Invoke-RestMethod -Headers $fabricHeaders -Uri $getWorkspacesUrl -Method GET).value

    # Try to find the workspace by display name
    $workspace = $workspaces | Where-Object {$_.DisplayName -eq $workspaceName}
    
    # Verify the existence of the requested workspace
	if(!$workspace) {
	  Write-Host "A workspace with the requested name was not found." -ForegroundColor Red
	  return
	}
	
    # Get Status
    Write-Host "Calling GET Status REST API to construct the request body for UpdateFromGit REST API."

    $gitStatusUrl = "{0}/workspaces/{1}/git/status" -f $baseUrl, $workspace.Id
    $gitStatusResponse = Invoke-RestMethod -Headers $fabricHeaders -Uri $gitStatusUrl -Method GET 

    # Update from Git
    Write-Host "Updating the workspace '$workspaceName' from Git."

    $updateFromGitUrl = "{0}/workspaces/{1}/git/updateFromGit" -f $baseUrl, $workspace.Id

    $updateFromGitBody = @{ 
        remoteCommitHash = $gitStatusResponse.RemoteCommitHash
		workspaceHead = $gitStatusResponse.WorkspaceHead
        options = @{
            # Allows overwriting existing items if needed
            allowOverrideItems = $TRUE
        }
    } | ConvertTo-Json

    $updateFromGitResponse = Invoke-WebRequest -Headers $fabricHeaders -Uri $updateFromGitUrl -Method POST -Body $updateFromGitBody

    $operationId = $updateFromGitResponse.Headers['x-ms-operation-id']
    $retryAfter = $updateFromGitResponse.Headers['Retry-After']
    Write-Host "Long Running Operation ID: '$operationId' has been scheduled for updating the workspace '$workspaceName' from Git with a retry-after time of '$retryAfter' seconds." -ForegroundColor Green

    # Poll Long Running Operation
    Start-Sleep -Seconds 2 # wait 2 seconds before calling LRO state
    $getOperationState = "{0}/operations/{1}" -f $baseUrl, $($operationId)    
    do
    {
        $operationState = Invoke-RestMethod -Headers $fabricHeaders -Uri $getOperationState -Method GET
        Write-Host "Update from Git operation status: $($operationState.Status)"
        if ($operationState.Status -in @("NotStarted", "Running")) {
            Write-Host "Retry in: '$retryAfter' seconds."
            Start-Sleep -Seconds $($retryAfter)
        }
    } while($operationState.Status -in @("NotStarted", "Running"))

    if ($operationState.Status -eq "Failed") {
        Write-Host "Failed to update the workspace '$workspaceName' with content from Git. Error reponse: $($operationState.Error | ConvertTo-Json)" -ForegroundColor Red
    }
    else{
        Write-Host "The workspace '$workspaceName' has been successfully updated with content from Git." -ForegroundColor Green
    }

} catch {
    $errorResponse = GetErrorResponse($_.Exception)
    Write-Host "Failed to update the workspace '$workspaceName' from Git. Error reponse: $errorResponse" -ForegroundColor Red
    exit 1
}

