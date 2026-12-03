# Azure Arc server onboarding

Servers that live outside Azure (on-premises, other clouds) can be brought under Azure management with Azure Arc. This repo has a script that installs the Connected Machine agent and connects a Windows server to Azure Arc using a service principal, and a script that reports the status of the Arc machines in a resource group.

## Prerequisites

- An Azure subscription with the resource providers Microsoft.HybridCompute, Microsoft.GuestConfiguration and Microsoft.HybridConnectivity registered
- A resource group to hold the Arc machine resources
- A service principal with the built-in role "Azure Connected Machine Onboarding" scoped to that resource group
- Outbound HTTPS (port 443) from the server to Azure. Run `azcmagent check` on the server to test the required endpoints
- Local administrator rights on the server

## Usage

Run in an elevated PowerShell session on the server. Dry run first:

    $secret = Read-Host "Service principal secret" -AsSecureString
    .\scripts\Install-ArcAgent.ps1 -TenantId "<tenant-id>" -SubscriptionId "<subscription-id>" -ResourceGroupName "<resource-group>" -Location "<azure-region>" -ServicePrincipalId "<app-id>" -ServicePrincipalSecret $secret -WhatIf

Real run: the same command without `-WhatIf`. To list the Arc machines afterwards:

    .\scripts\Get-ArcServerStatus.ps1 -ResourceGroupName "<resource-group>"

## How it works

1. Checks that the session is elevated
2. Downloads and installs the Connected Machine agent if it is missing
3. Skips onboarding if the agent is already connected
4. Connects the server to Azure Arc with the service principal
5. The status script lists each Arc machine with its status, agent version and OS

## Security notes

- The secret is read as a secure string and is never written to disk by the script
- Give the service principal only the onboarding role, scoped to one resource group
- Use a short-lived secret, and rotate or delete it after a rollout
- Never commit secrets, tenant details or server names to this repo

## Roadmap

- Azure Monitor alert for low disk space on Arc-enabled servers
- Onboarding at scale with Group Policy or Intune

## Status

These scripts follow Microsoft's documented Azure Arc onboarding method but have not yet been tested end to end. Run them with `-WhatIf` and try them on a non-production machine first.
