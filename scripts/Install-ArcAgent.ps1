<#
.SYNOPSIS
    Installs the Azure Connected Machine agent and connects a Windows server to Azure Arc.

.DESCRIPTION
    Downloads and installs the agent if it is missing, then connects the server
    to Azure Arc with a service principal. Skips onboarding when the agent is
    already connected. Run with -WhatIf first to see what would happen.

.EXAMPLE
    $secret = Read-Host "Service principal secret" -AsSecureString
    .\Install-ArcAgent.ps1 -TenantId "<tenant-id>" -SubscriptionId "<subscription-id>" -ResourceGroupName "<resource-group>" -Location "<azure-region>" -ServicePrincipalId "<app-id>" -ServicePrincipalSecret $secret -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $TenantId,
    [Parameter(Mandatory)] [string] $SubscriptionId,
    [Parameter(Mandatory)] [string] $ResourceGroupName,
    [Parameter(Mandatory)] [string] $Location,
    [Parameter(Mandatory)] [string] $ServicePrincipalId,
    [Parameter(Mandatory)] [securestring] $ServicePrincipalSecret,
    [string] $Tags = "",
    [string] $AgentExe = "C:\Program Files\AzureConnectedMachineAgent\azcmagent.exe"
)

$ErrorActionPreference = "Stop"

$principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw "Run this script from an elevated (administrator) PowerShell session."
}

# Step 1: install the agent if missing
if (Test-Path $AgentExe) {
    Write-Output "Connected Machine agent already installed."
}
elseif ($PSCmdlet.ShouldProcess("https://aka.ms/AzureConnectedMachineAgent", "Download and install the Connected Machine agent")) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $msi = Join-Path $env:TEMP "AzureConnectedMachineAgent.msi"
    $log = Join-Path $env:TEMP "arc-agent-install.log"
    Invoke-WebRequest -Uri "https://aka.ms/AzureConnectedMachineAgent" -OutFile $msi -UseBasicParsing
    $proc = Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /l*v `"$log`" /qn" -Wait -PassThru
    if ($proc.ExitCode -ne 0) { throw "Agent install failed with exit code $($proc.ExitCode). See $log" }
    Write-Output "Agent installed."
}

# Step 2: skip if already connected
if (Test-Path $AgentExe) {
    $status = (& $AgentExe show 2>&1 | Out-String)
    if ($status -match "Agent Status\s*:\s*Connected") {
        Write-Output "Server is already connected to Azure Arc. Nothing to do."
        return
    }
}

# Step 3: connect
if ($PSCmdlet.ShouldProcess("$ResourceGroupName in $Location", "Connect this server to Azure Arc")) {
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($ServicePrincipalSecret)
    try {
        $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        $connectArgs = @(
            "connect",
            "--service-principal-id", $ServicePrincipalId,
            "--service-principal-secret", $plain,
            "--tenant-id", $TenantId,
            "--subscription-id", $SubscriptionId,
            "--resource-group", $ResourceGroupName,
            "--location", $Location,
            "--cloud", "AzureCloud"
        )
        if ($Tags) { $connectArgs += @("--tags", $Tags) }
        & $AgentExe @connectArgs
        if ($LASTEXITCODE -ne 0) { throw "azcmagent connect failed with exit code $LASTEXITCODE" }
    }
    finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
    Write-Output "Connected. Verify with: & '$AgentExe' show"
}