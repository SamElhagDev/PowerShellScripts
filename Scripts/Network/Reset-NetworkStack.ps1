<#
.SYNOPSIS
    Flushes DNS and renews DHCP leases; optionally resets Winsock and the TCP/IP stack.

.DESCRIPTION
    The "turn the network off and on again" script. By default it only does the safe,
    non-disruptive steps (flush DNS cache, release/renew DHCP). -Full also runs
    'netsh winsock reset' and 'netsh int ip reset', which require elevation and a reboot.

.PARAMETER Full
    Also reset Winsock and TCP/IP. Requires an elevated session; reboot afterwards.

.EXAMPLE
    .\Reset-NetworkStack.ps1

.EXAMPLE
    .\Reset-NetworkStack.ps1 -Full
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [switch]$Full
)

if ($PSCmdlet.ShouldProcess('DNS client cache', 'Flush')) {
    Clear-DnsClientCache
    Write-Verbose 'DNS cache flushed.'
}

if ($PSCmdlet.ShouldProcess('DHCP leases', 'Release and renew')) {
    ipconfig /release | Out-Null
    ipconfig /renew | Out-Null
    Write-Verbose 'DHCP leases renewed.'
}

if ($Full) {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).
        IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        throw '-Full requires an elevated PowerShell session.'
    }

    if ($PSCmdlet.ShouldProcess('Winsock catalog and TCP/IP stack', 'Reset')) {
        netsh winsock reset | Out-Null
        netsh int ip reset | Out-Null
        Write-Warning 'Winsock and TCP/IP were reset. Restart the computer to finish.'
    }
}
