<#
.SYNOPSIS
    Summarises active network adapters: IP addresses, gateway, DNS servers and link speed.

.DESCRIPTION
    Returns one object per connected adapter with the information you usually dig through
    ipconfig /all for. With -IncludePublicIP it also looks up your public IPv4 address
    (this makes a request to api.ipify.org).

.PARAMETER IncludePublicIP
    Look up the public IPv4 address as seen from the internet.

.EXAMPLE
    .\Get-NetworkSummary.ps1

.EXAMPLE
    .\Get-NetworkSummary.ps1 -IncludePublicIP | Format-List
#>
[CmdletBinding()]
param(
    [switch]$IncludePublicIP
)

$publicIP = $null
if ($IncludePublicIP) {
    try {
        $publicIP = (Invoke-RestMethod -Uri 'https://api.ipify.org' -TimeoutSec 5).Trim()
    }
    catch {
        Write-Warning "Could not determine public IP: $($_.Exception.Message)"
    }
}

$configs = Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' }

foreach ($config in $configs) {
    [pscustomobject]@{
        Adapter   = $config.InterfaceAlias
        Type      = $config.NetAdapter.MediaType
        LinkSpeed = $config.NetAdapter.LinkSpeed
        MAC       = $config.NetAdapter.MacAddress
        IPv4      = ($config.IPv4Address.IPAddress -join ', ')
        IPv6      = ($config.IPv6Address.IPAddress -join ', ')
        Gateway   = ($config.IPv4DefaultGateway.NextHop -join ', ')
        DNS       = ($config.DNSServer | Where-Object AddressFamily -eq 2).ServerAddresses -join ', '
        Profile   = $config.NetProfile.NetworkCategory
        PublicIP  = $publicIP
    }
}
