#Requires -RunAsAdministrator

param (
    [Parameter(Mandatory = $true)]
    [string]$ManagerIP,

    [string]$AgentName = $env:COMPUTERNAME
)

$ErrorActionPreference = "Stop"
$WazuhVersion = "4.9.2"



Write-Host "[1/4] Checking manager connectivity..."

foreach ($Port in @(1514, 1515)) {
    if (-not (Test-NetConnection -ComputerName $ManagerIP `
        -Port $Port -InformationLevel Quiet)) {
        throw "Cannot connect to manager ${ManagerIP}:${Port}"
    }
}



Write-Host "[2/4] Installing Wazuh Agent..."

$Service = Get-Service -Name "WazuhSvc" `
    -ErrorAction SilentlyContinue

if (-not $Service) {
    $Installer = "$env:TEMP\wazuh-agent-$WazuhVersion-1.msi"
    $Url = "https://packages.wazuh.com/4.x/windows/wazuh-agent-$WazuhVersion-1.msi"

    Invoke-WebRequest -Uri $Url -OutFile $Installer

    $Signature = Get-AuthenticodeSignature $Installer

    if ($Signature.Status -ne "Valid") {
        throw "Installer signature validation failed."
    }

    $Arguments = "/i `"$Installer`" /qn /norestart " +
        "WAZUH_MANAGER=`"$ManagerIP`" " +
        "WAZUH_REGISTRATION_SERVER=`"$ManagerIP`" " +
        "WAZUH_AGENT_NAME=`"$AgentName`""

    $Process = Start-Process msiexec.exe `
        -ArgumentList $Arguments -Wait -PassThru

    if ($Process.ExitCode -eq 3010) {
        throw "Installation successful. Restart Windows and rerun the script."
    }

    if ($Process.ExitCode -ne 0) {
        throw "MSI installation failed: $($Process.ExitCode)"
    }

    Remove-Item $Installer
}
else {
    Write-Host "Wazuh Agent is already installed."
    Write-Warning "Existing agent registration will not be modified."
}



Write-Host "[3/4] Configuring Windows audit policies..."

auditpol /set /subcategory:"{0CCE922B-69AE-11D9-BED3-505054503030}" /success:enable

if ($LASTEXITCODE -ne 0) {
    throw "Failed to configure Process Creation auditing."
}

auditpol /set /subcategory:"{0CCE9237-69AE-11D9-BED3-505054503030}" /success:enable /failure:enable

if ($LASTEXITCODE -ne 0) {
    throw "Failed to configure Security Group Management auditing."
}


$ProcessAuditPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit"

New-Item -Path $ProcessAuditPath -Force | Out-Null

New-ItemProperty -Path $ProcessAuditPath `
    -Name "ProcessCreationIncludeCmdLine_Enabled" `
    -PropertyType DWord -Value 1 -Force | Out-Null


$PowerShellPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"

New-Item -Path $PowerShellPath -Force | Out-Null

New-ItemProperty -Path $PowerShellPath `
    -Name "EnableScriptBlockLogging" `
    -PropertyType DWord -Value 1 -Force | Out-Null



# 4. Ensure Wazuh Agent is running

Write-Host "[4/4] Checking Wazuh Agent service..."

Set-Service -Name "WazuhSvc" -StartupType Automatic

$Service = Get-Service -Name "WazuhSvc"
$Timeout = [TimeSpan]::FromSeconds(60)

if ($Service.Status -eq "StopPending") {
    $Service.WaitForStatus("Stopped", $Timeout)
}

$Service.Refresh()

switch ($Service.Status.ToString()) {
    "Running" {
        Write-Host "Wazuh Agent is already running."
    }

    "Stopped" {
        Write-Host "Starting Wazuh Agent..."
        Start-Service -Name "WazuhSvc"
    }

    "StartPending" {
        Write-Host "Wazuh Agent is starting..."
    }

    default {
        throw "Unexpected service status: $($Service.Status)"
    }
}

$Service.WaitForStatus("Running", $Timeout)

Get-Service -Name "WazuhSvc"

Write-Host "Windows endpoint configuration completed." `
    -ForegroundColor Green

Write-Host "Verify agent registration in Wazuh Dashboard."
