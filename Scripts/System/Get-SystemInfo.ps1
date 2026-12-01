<#
.SYNOPSIS
    Returns a quick hardware and OS summary for the local or a remote machine.

.DESCRIPTION
    Collects OS version and build, uptime, CPU, memory usage, GPU and fixed-disk usage
    through CIM and returns them as a single object, which makes it easy to pipe to
    Format-List, ConvertTo-Json or Export-Csv.

.PARAMETER ComputerName
    Machine to query. Defaults to the local computer.

.EXAMPLE
    .\Get-SystemInfo.ps1

.EXAMPLE
    .\Get-SystemInfo.ps1 | ConvertTo-Json -Depth 3 | Set-Clipboard
#>
[CmdletBinding()]
param(
    [string]$ComputerName = $env:COMPUTERNAME
)

$cim = @{ ComputerName = $ComputerName; ErrorAction = 'Stop' }
if ($ComputerName -eq $env:COMPUTERNAME) { $cim.Remove('ComputerName') }

$os = Get-CimInstance Win32_OperatingSystem @cim
$cs = Get-CimInstance Win32_ComputerSystem @cim
$cpu = Get-CimInstance Win32_Processor @cim | Select-Object -First 1
$gpu = Get-CimInstance Win32_VideoController @cim
$disks = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType = 3' @cim

$uptime = (Get-Date) - $os.LastBootUpTime
$totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$freeGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)

[pscustomobject]@{
    ComputerName = $cs.Name
    Manufacturer = $cs.Manufacturer
    Model        = $cs.Model
    OS           = $os.Caption
    Version      = "$($os.Version) (build $($os.BuildNumber))"
    LastBoot     = $os.LastBootUpTime
    Uptime       = '{0}d {1}h {2}m' -f $uptime.Days, $uptime.Hours, $uptime.Minutes
    CPU          = $cpu.Name.Trim()
    Cores        = "$($cpu.NumberOfCores) cores / $($cpu.NumberOfLogicalProcessors) threads"
    MemoryGB     = $totalGB
    MemoryUsed   = '{0:P0}' -f (($totalGB - $freeGB) / $totalGB)
    GPU          = ($gpu.Name -join ', ')
    Disks        = foreach ($d in $disks) {
        [pscustomobject]@{
            Drive  = $d.DeviceID
            SizeGB = [math]::Round($d.Size / 1GB, 1)
            FreeGB = [math]::Round($d.FreeSpace / 1GB, 1)
            Used   = '{0:P0}' -f (1 - $d.FreeSpace / $d.Size)
        }
    }
}
