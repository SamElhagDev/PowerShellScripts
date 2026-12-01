<#
.SYNOPSIS
    Tests TCP connectivity to one or more host/port combinations with a short timeout.

.DESCRIPTION
    A faster alternative to Test-NetConnection: it opens a raw TCP socket and gives up
    after -TimeoutMs instead of waiting on ICMP and long default timeouts. Every
    combination of -ComputerName and -Port is tested, and one result object is returned per test.

.PARAMETER ComputerName
    One or more hostnames or IP addresses. Accepts pipeline input.

.PARAMETER Port
    One or more TCP ports.

.PARAMETER TimeoutMs
    Connection timeout in milliseconds. Defaults to 1000.

.EXAMPLE
    .\Test-Port.ps1 github.com 22, 443

.EXAMPLE
    'db01', 'db02' | .\Test-Port.ps1 -Port 1433 -TimeoutMs 500
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
    [string[]]$ComputerName,

    [Parameter(Mandatory, Position = 1)]
    [ValidateRange(1, 65535)]
    [int[]]$Port,

    [ValidateRange(50, 60000)]
    [int]$TimeoutMs = 1000
)

process {
    foreach ($computer in $ComputerName) {
        foreach ($p in $Port) {
            $client = [System.Net.Sockets.TcpClient]::new()
            $timer = [System.Diagnostics.Stopwatch]::StartNew()
            $open = $false
            $errorMessage = $null
            try {
                $task = $client.ConnectAsync($computer, $p)
                if ($task.Wait($TimeoutMs)) {
                    $open = $client.Connected
                }
                else {
                    $errorMessage = 'Timed out'
                }
            }
            catch {
                $errorMessage = $_.Exception.GetBaseException().Message
            }
            finally {
                $timer.Stop()
                $client.Dispose()
            }

            [pscustomobject]@{
                ComputerName = $computer
                Port         = $p
                Open         = $open
                LatencyMs    = if ($open) { $timer.ElapsedMilliseconds } else { $null }
                Error        = $errorMessage
            }
        }
    }
}
