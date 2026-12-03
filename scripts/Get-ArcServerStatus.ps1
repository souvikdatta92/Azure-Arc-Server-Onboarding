<#
.SYNOPSIS
    Lists Azure Arc-enabled servers in a resource group with their status.

.PARAMETER ResourceGroupName
    Resource group that holds the Arc machine resources.

.EXAMPLE
    .\Get-ArcServerStatus.ps1 -ResourceGroupName "<resource-group>"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $ResourceGroupName
)

$ErrorActionPreference = "Stop"

if (-not (Get-Module -ListAvailable -Name Az.ConnectedMachine)) {
    throw "Install the module first: Install-Module Az.ConnectedMachine -Scope CurrentUser"
}

Get-AzConnectedMachine -ResourceGroupName $ResourceGroupName |
    Select-Object Name, Status, AgentVersion, OSName, LastStatusChange |
    Sort-Object Name |
    Format-Table -AutoSize