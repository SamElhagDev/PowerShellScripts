<#
.SYNOPSIS
    Hooks the shared profile from this repository into your PowerShell $PROFILE.

.DESCRIPTION
    Adds a single dot-source line pointing at Profile\profile.ps1 to the profile file of the
    current host (creating it if needed). Your existing profile contents are left alone and
    the line is only added once. Run it from both Windows PowerShell and PowerShell 7 if you
    use both. Use -Uninstall to remove the line again.

.PARAMETER ProfilePath
    Profile file to modify. Defaults to $PROFILE.CurrentUserAllHosts.

.PARAMETER Uninstall
    Remove the dot-source line instead of adding it.

.EXAMPLE
    .\Install-Profile.ps1

.EXAMPLE
    .\Install-Profile.ps1 -Uninstall
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$ProfilePath = $PROFILE.CurrentUserAllHosts,

    [switch]$Uninstall
)

$sharedProfile = Join-Path $PSScriptRoot 'profile.ps1'
$line = ". '$sharedProfile'  # PowerShellScripts shared profile"
$marker = '# PowerShellScripts shared profile'

$existing = if (Test-Path $ProfilePath) { @(Get-Content $ProfilePath) } else { @() }
$present = $existing | Where-Object { $_ -like "*$marker*" }

if ($Uninstall) {
    if (-not $present) {
        Write-Verbose 'Shared profile is not installed.'
        return
    }
    if ($PSCmdlet.ShouldProcess($ProfilePath, 'Remove shared profile hook')) {
        $existing | Where-Object { $_ -notlike "*$marker*" } | Set-Content $ProfilePath
        Write-Verbose "Removed hook from $ProfilePath"
    }
    return
}

if ($present) {
    Write-Verbose "Already installed in $ProfilePath"
    return
}

if ($PSCmdlet.ShouldProcess($ProfilePath, 'Add shared profile hook')) {
    New-Item -ItemType Directory -Path (Split-Path $ProfilePath) -Force | Out-Null
    Add-Content -Path $ProfilePath -Value $line
    Write-Verbose "Installed. Restart your shell or run: . '$ProfilePath'"
}
