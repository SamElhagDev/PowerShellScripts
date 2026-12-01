<#
.SYNOPSIS
    Zips a folder into a timestamped archive and keeps only the newest N backups.

.DESCRIPTION
    Creates <Destination>\<FolderName>_yyyyMMdd_HHmmss.zip from -Path, then deletes the
    oldest archives for that folder beyond -Keep. Good for quick snapshots of config
    folders, notes or a project before a risky change, or as a scheduled task.

.PARAMETER Path
    Folder to back up.

.PARAMETER Destination
    Folder to write archives to. Defaults to ~\Backups.

.PARAMETER Keep
    Number of archives to retain for this folder. Defaults to 10. Use 0 to keep everything.

.EXAMPLE
    .\Backup-Folder.ps1 ~\Documents\Notes

.EXAMPLE
    .\Backup-Folder.ps1 C:\Projects\App -Destination D:\Backups -Keep 3
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path,

    [Parameter(Position = 1)]
    [string]$Destination = (Join-Path $HOME 'Backups'),

    [ValidateRange(0, 1000)]
    [int]$Keep = 10
)

$source = Get-Item (Resolve-Path $Path).ProviderPath
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$archive = Join-Path $Destination "$($source.Name)_$stamp.zip"

if ($PSCmdlet.ShouldProcess($source.FullName, "Back up to $archive")) {
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    Compress-Archive -Path (Join-Path $source.FullName '*') -DestinationPath $archive -CompressionLevel Optimal
    Get-Item $archive | Select-Object FullName, @{ n = 'SizeMB'; e = { [math]::Round($_.Length / 1MB, 2) } }, LastWriteTime
}

if ($Keep -gt 0 -and (Test-Path $Destination)) {
    $pattern = '^' + [regex]::Escape($source.Name) + '_\d{8}_\d{6}\.zip$'
    Get-ChildItem -Path $Destination -Filter '*.zip' |
        Where-Object Name -Match $pattern |
        Sort-Object Name -Descending |
        Select-Object -Skip $Keep |
        ForEach-Object {
            if ($PSCmdlet.ShouldProcess($_.Name, 'Delete old backup')) {
                Remove-Item -LiteralPath $_.FullName -Force
            }
        }
}
