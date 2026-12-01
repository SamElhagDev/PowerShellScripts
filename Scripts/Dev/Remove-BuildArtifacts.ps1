<#
.SYNOPSIS
    Deletes build output and dependency folders (bin, obj, node_modules, ...) under a path.

.DESCRIPTION
    Recursively finds well-known build artifact folders and removes them, reporting how
    much space each one used. Folders inside an artifact folder are not searched, and
    nothing inside a .git directory is ever touched. Always try -WhatIf first.

.PARAMETER Path
    Root folder to clean. Defaults to the current directory.

.PARAMETER Include
    Folder names to treat as build artifacts.

.EXAMPLE
    .\Remove-BuildArtifacts.ps1 -WhatIf

.EXAMPLE
    .\Remove-BuildArtifacts.ps1 ~\source\repos -Include bin, obj
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [Parameter(Position = 0)]
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path = '.',

    [string[]]$Include = @('bin', 'obj', 'node_modules', '.vs', '__pycache__', '.pytest_cache', 'TestResults', 'dist', '.next', '.parcel-cache')
)

function Find-ArtifactFolder {
    param([string]$Folder, [string[]]$Names)

    foreach ($child in Get-ChildItem -LiteralPath $Folder -Directory -Force -ErrorAction SilentlyContinue) {
        if ($child.Name -eq '.git') { continue }
        if ($child.Name -in $Names) {
            $child
        }
        else {
            Find-ArtifactFolder -Folder $child.FullName -Names $Names
        }
    }
}

$root = (Resolve-Path $Path).ProviderPath
$totalBytes = 0L

foreach ($folder in Find-ArtifactFolder -Folder $root -Names $Include) {
    $bytes = (Get-ChildItem -LiteralPath $folder.FullName -File -Recurse -Force -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum).Sum
    $relative = $folder.FullName.Substring($root.Length).TrimStart('\', '/')

    if ($PSCmdlet.ShouldProcess($relative, ('Remove ({0:N1} MB)' -f ($bytes / 1MB)))) {
        Remove-Item -LiteralPath $folder.FullName -Recurse -Force -ErrorAction Continue
    }

    $totalBytes += $bytes
    [pscustomobject]@{
        Folder = $relative
        SizeMB = [math]::Round($bytes / 1MB, 1)
    }
}

Write-Verbose ('Total: {0:N1} MB' -f ($totalBytes / 1MB))
