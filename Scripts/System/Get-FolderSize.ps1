<#
.SYNOPSIS
    Lists the largest subfolders of a directory, sorted by size.

.DESCRIPTION
    Calculates the total size of each immediate subfolder (and loose files) under -Path
    and returns the biggest ones first. Handy for finding out where disk space went.

.PARAMETER Path
    Folder to analyse. Defaults to the current directory.

.PARAMETER Top
    Number of entries to return. Defaults to 15.

.EXAMPLE
    .\Get-FolderSize.ps1 -Path $env:USERPROFILE

.EXAMPLE
    .\Get-FolderSize.ps1 C:\ProgramData -Top 5
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path = '.',

    [ValidateRange(1, 1000)]
    [int]$Top = 15
)

$root = (Resolve-Path $Path).ProviderPath

$results = foreach ($dir in Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue) {
    Write-Progress -Activity "Measuring $root" -Status $dir.Name
    $measure = Get-ChildItem -LiteralPath $dir.FullName -File -Recurse -Force -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum

    [pscustomobject]@{
        Name   = $dir.Name
        SizeMB = [math]::Round(($measure.Sum / 1MB), 1)
        Files  = $measure.Count
    }
}

$loose = Get-ChildItem -LiteralPath $root -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum
if ($loose.Count) {
    $results = @($results) + [pscustomobject]@{
        Name   = '(files in root)'
        SizeMB = [math]::Round(($loose.Sum / 1MB), 1)
        Files  = $loose.Count
    }
}

Write-Progress -Activity "Measuring $root" -Completed
$results | Sort-Object SizeMB -Descending | Select-Object -First $Top
