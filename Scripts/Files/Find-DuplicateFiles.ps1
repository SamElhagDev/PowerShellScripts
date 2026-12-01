<#
.SYNOPSIS
    Finds files with identical content under a folder.

.DESCRIPTION
    Groups files by size first (cheap), then hashes only the files that share a size
    (SHA256), so large trees are scanned quickly. Returns one object per set of duplicates
    with the wasted space, which you can review before deleting anything.

.PARAMETER Path
    Folder to scan. Defaults to the current directory.

.PARAMETER MinimumSizeKB
    Ignore files smaller than this. Defaults to 1 KB.

.PARAMETER Filter
    Optional wildcard filter, e.g. *.jpg.

.EXAMPLE
    .\Find-DuplicateFiles.ps1 ~\Pictures -Filter *.jpg

.EXAMPLE
    .\Find-DuplicateFiles.ps1 ~\Downloads | Sort-Object WastedMB -Descending | Select-Object -First 10
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path = '.',

    [ValidateRange(0, [int]::MaxValue)]
    [int]$MinimumSizeKB = 1,

    [string]$Filter = '*'
)

$minBytes = $MinimumSizeKB * 1KB

$candidates = Get-ChildItem -Path $Path -Filter $Filter -File -Recurse -ErrorAction SilentlyContinue |
    Where-Object Length -GE $minBytes |
    Group-Object Length |
    Where-Object Count -GT 1

$i = 0
$total = @($candidates).Count
foreach ($sizeGroup in $candidates) {
    $i++
    Write-Progress -Activity 'Hashing candidate files' -Status "$i of $total size groups" -PercentComplete ($i / [math]::Max($total, 1) * 100)

    $sizeGroup.Group |
        ForEach-Object { Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256 -ErrorAction SilentlyContinue } |
        Group-Object Hash |
        Where-Object Count -GT 1 |
        ForEach-Object {
            $size = [long]$sizeGroup.Name
            [pscustomobject]@{
                Hash     = $_.Name.Substring(0, 12)
                Count    = $_.Count
                SizeKB   = [math]::Round($size / 1KB, 1)
                WastedMB = [math]::Round($size * ($_.Count - 1) / 1MB, 2)
                Files    = $_.Group.Path
            }
        }
}

Write-Progress -Activity 'Hashing candidate files' -Completed
