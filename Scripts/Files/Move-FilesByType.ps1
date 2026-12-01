<#
.SYNOPSIS
    Sorts loose files in a folder (Downloads by default) into subfolders by file type.

.DESCRIPTION
    Moves each file in the top level of -Path into a category folder such as Images,
    Documents, Archives, Installers or Code. Files that do not match a category go to
    'Other'. Name collisions are resolved by appending a number, so nothing is overwritten.
    Use -OlderThanDays to leave recent downloads where they are.

.PARAMETER Path
    Folder to organise. Defaults to the user's Downloads folder.

.PARAMETER OlderThanDays
    Only move files last modified more than this many days ago. Defaults to 0 (all files).

.EXAMPLE
    .\Move-FilesByType.ps1 -WhatIf

.EXAMPLE
    .\Move-FilesByType.ps1 -OlderThanDays 14
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path = (Join-Path $HOME 'Downloads'),

    [ValidateRange(0, 3650)]
    [int]$OlderThanDays = 0
)

$categories = [ordered]@{
    Images     = '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.svg', '.webp', '.heic', '.ico', '.tiff'
    Documents  = '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt', '.md', '.rtf', '.odt', '.csv'
    Archives   = '.zip', '.rar', '.7z', '.tar', '.gz', '.tgz', '.bz2', '.xz'
    Installers = '.exe', '.msi', '.msix', '.appx', '.appinstaller'
    DiskImages = '.iso', '.img', '.vhd', '.vhdx'
    Audio      = '.mp3', '.wav', '.flac', '.m4a', '.ogg', '.aac'
    Video      = '.mp4', '.mkv', '.mov', '.avi', '.webm', '.wmv'
    Code       = '.ps1', '.psm1', '.py', '.js', '.ts', '.json', '.xml', '.yml', '.yaml', '.cs', '.sql', '.sh', '.html', '.css'
}

$lookup = @{}
foreach ($category in $categories.Keys) {
    foreach ($ext in $categories[$category]) { $lookup[$ext] = $category }
}

$cutoff = (Get-Date).AddDays(-$OlderThanDays)
$files = Get-ChildItem -LiteralPath $Path -File |
    Where-Object { $_.LastWriteTime -le $cutoff -and $_.Extension -notin '.crdownload', '.part', '.tmp' }

foreach ($file in $files) {
    $category = $lookup[$file.Extension.ToLowerInvariant()]
    if (-not $category) { $category = 'Other' }

    $targetDir = Join-Path $Path $category
    $target = Join-Path $targetDir $file.Name
    $n = 1
    while (Test-Path -LiteralPath $target) {
        $target = Join-Path $targetDir ('{0} ({1}){2}' -f $file.BaseName, $n++, $file.Extension)
    }

    if ($PSCmdlet.ShouldProcess($file.Name, "Move to $category")) {
        New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
        Move-Item -LiteralPath $file.FullName -Destination $target
    }

    [pscustomobject]@{
        File     = $file.Name
        Category = $category
    }
}
