<#
.SYNOPSIS
    Removes old temporary files and reports how much space was freed.

.DESCRIPTION
    Deletes files older than -OlderThanDays from the user temp folder and, when running
    elevated, from C:\Windows\Temp. Optionally empties the Recycle Bin. Files that are in
    use are skipped silently. Supports -WhatIf to see how much would be freed.

.PARAMETER OlderThanDays
    Only delete files last written more than this many days ago. Defaults to 7.

.PARAMETER IncludeRecycleBin
    Also empty the Recycle Bin for all drives.

.EXAMPLE
    .\Clear-TempFiles.ps1 -WhatIf

.EXAMPLE
    .\Clear-TempFiles.ps1 -OlderThanDays 1 -IncludeRecycleBin
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateRange(0, 3650)]
    [int]$OlderThanDays = 7,

    [switch]$IncludeRecycleBin
)

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).
    IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

$folders = @([IO.Path]::GetTempPath())
if ($isAdmin) {
    $folders += Join-Path $env:SystemRoot 'Temp'
}
else {
    Write-Verbose 'Not elevated: skipping C:\Windows\Temp.'
}

$cutoff = (Get-Date).AddDays(-$OlderThanDays)

foreach ($folder in $folders) {
    $files = @(Get-ChildItem -Path $folder -File -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $cutoff })
    $total = ($files | Measure-Object -Property Length -Sum).Sum

    $freed = 0L
    $count = 0
    $action = 'Delete {0} file(s), {1:N1} MB' -f $files.Count, ($total / 1MB)
    if (-not $PSCmdlet.ShouldProcess($folder, $action)) {
        [pscustomobject]@{ Location = $folder; Files = $files.Count; FreedMB = [math]::Round($total / 1MB, 1) }
        continue
    }

    foreach ($file in $files) {
        try {
            Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop
            $freed += $file.Length
            $count++
        }
        catch {
            Write-Debug "In use, skipped: $($file.FullName)"
        }
    }

    # Remove old folders left empty by the cleanup (deepest first)
    Get-ChildItem -Path $folder -Directory -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $cutoff } |
        Sort-Object { $_.FullName.Length } -Descending |
        Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue) } |
        Remove-Item -Force -ErrorAction SilentlyContinue

    [pscustomobject]@{
        Location = $folder
        Files    = $count
        FreedMB  = [math]::Round($freed / 1MB, 1)
    }
}

if ($IncludeRecycleBin -and $PSCmdlet.ShouldProcess('Recycle Bin', 'Empty')) {
    Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    [pscustomobject]@{ Location = 'Recycle Bin'; Files = $null; FreedMB = $null }
}
