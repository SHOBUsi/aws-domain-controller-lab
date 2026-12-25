<#
.SYNOPSIS
    Runs the lab's domain controller checks. Read-only.
.DESCRIPTION
    Run on the domain controller in an elevated PowerShell window.
.EXAMPLE
    .\Verify-DC.ps1
#>

$ErrorActionPreference = 'Stop'

Write-Host '== Domain =='
Get-ADDomain | Format-List DNSRoot, NetBIOSName, Forest, PDCEmulator

Write-Host '== DNS servers (should include this server or 127.0.0.1) =='
Get-DnsClientServerAddress -AddressFamily IPv4 |
    Where-Object ServerAddresses |
    Format-Table InterfaceAlias, ServerAddresses -AutoSize

Write-Host '== dcdiag /q (no output means every test passed) =='
dcdiag /q
