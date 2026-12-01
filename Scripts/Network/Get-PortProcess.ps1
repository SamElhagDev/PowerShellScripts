<#
.SYNOPSIS
    Shows which process is listening on (or connected through) a local port, and can stop it.

.DESCRIPTION
    Answers the "something is already using port 5000" question. Looks up TCP listeners
    and UDP endpoints for the given port(s) and returns the owning process. With -Stop the
    owning process is terminated (confirmation required unless -Confirm:$false).

.PARAMETER Port
    One or more local ports. When omitted, every listening TCP port is listed.

.PARAMETER Stop
    Stop the process that owns the port.

.EXAMPLE
    .\Get-PortProcess.ps1 3000

.EXAMPLE
    .\Get-PortProcess.ps1 5000, 5001 -Stop

.EXAMPLE
    .\Get-PortProcess.ps1 | Sort-Object Port | Format-Table
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Position = 0)]
    [ValidateRange(1, 65535)]
    [int[]]$Port,

    [switch]$Stop
)

$tcp = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue
$udp = Get-NetUDPEndpoint -ErrorAction SilentlyContinue

if ($Port) {
    $tcp = $tcp | Where-Object LocalPort -in $Port
    $udp = $udp | Where-Object LocalPort -in $Port
}
else {
    $udp = @()
}

$entries = @($tcp | ForEach-Object { [pscustomobject]@{ Protocol = 'TCP'; Address = $_.LocalAddress; Port = $_.LocalPort; ProcessId = $_.OwningProcess } }) +
           @($udp | ForEach-Object { [pscustomobject]@{ Protocol = 'UDP'; Address = $_.LocalAddress; Port = $_.LocalPort; ProcessId = $_.OwningProcess } })

if (-not $entries -and $Port) {
    Write-Warning "Nothing is listening on port(s) $($Port -join ', ')."
    return
}

$processes = @{}
Get-Process -Id ($entries.ProcessId | Sort-Object -Unique) -ErrorAction SilentlyContinue |
    ForEach-Object { $processes[$_.Id] = $_ }

$entries | Sort-Object Protocol, Port, ProcessId -Unique | ForEach-Object {
    $proc = $processes[[int]$_.ProcessId]
    [pscustomobject]@{
        Protocol    = $_.Protocol
        Address     = $_.Address
        Port        = $_.Port
        ProcessId   = $_.ProcessId
        ProcessName = $proc.ProcessName
        Path        = $proc.Path
    }
}

if ($Stop) {
    foreach ($id in ($entries.ProcessId | Sort-Object -Unique)) {
        $proc = $processes[[int]$id]
        if (-not $proc -or $id -in 0, 4) {
            Write-Warning "Skipping PID $id (system process or already gone)."
            continue
        }
        if ($PSCmdlet.ShouldProcess("$($proc.ProcessName) (PID $id)", 'Stop process')) {
            Stop-Process -Id $id -Force
        }
    }
}
