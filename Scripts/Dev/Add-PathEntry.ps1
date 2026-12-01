<#
.SYNOPSIS
    Adds a folder to the user (or machine) PATH without creating duplicates.

.DESCRIPTION
    Appends -Path to the persistent PATH environment variable if it is not already there
    (comparison ignores case and trailing slashes) and updates the current session's
    $env:Path so the change is usable immediately. Machine scope requires elevation.

.PARAMETER Path
    Folder to add.

.PARAMETER Scope
    'User' (default) or 'Machine'.

.PARAMETER Prepend
    Put the folder at the front of PATH instead of the end.

.EXAMPLE
    .\Add-PathEntry.ps1 C:\tools\bin

.EXAMPLE
    .\Add-PathEntry.ps1 'C:\Program Files\MyTool' -Scope Machine -Prepend
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path,

    [ValidateSet('User', 'Machine')]
    [string]$Scope = 'User',

    [switch]$Prepend
)

$full = (Resolve-Path $Path).ProviderPath.TrimEnd('\')
$target = [EnvironmentVariableTarget]::$Scope
$current = [Environment]::GetEnvironmentVariable('Path', $target)
$entries = @($current -split ';' | Where-Object { $_ })

if ($entries | Where-Object { $_.TrimEnd('\') -ieq $full }) {
    Write-Verbose "'$full' is already on the $Scope PATH."
}
elseif ($PSCmdlet.ShouldProcess("$Scope PATH", "Add '$full'")) {
    $entries = if ($Prepend) { @($full) + $entries } else { $entries + $full }
    [Environment]::SetEnvironmentVariable('Path', ($entries -join ';'), $target)
    Write-Verbose "Added '$full' to the $Scope PATH."
}

if (-not (($env:Path -split ';') | Where-Object { $_.TrimEnd('\') -ieq $full })) {
    $env:Path = if ($Prepend) { "$full;$env:Path" } else { "$env:Path;$full" }
}
