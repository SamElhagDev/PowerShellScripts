<#
.SYNOPSIS
    Upgrades installed software through winget, and optionally PowerShell modules and WSL.

.DESCRIPTION
    One command to bring a dev box up to date:
      - winget upgrade --all (skipped with -SkipWinget)
      - Update-Module for modules installed from the gallery (-IncludeModules)
      - wsl --update (-IncludeWsl)
    Use -WhatIf to list available winget upgrades without installing anything.

.PARAMETER SkipWinget
    Do not run winget.

.PARAMETER IncludeModules
    Also update PowerShell modules installed with Install-Module.

.PARAMETER IncludeWsl
    Also update the Windows Subsystem for Linux kernel.

.EXAMPLE
    .\Update-Software.ps1 -WhatIf

.EXAMPLE
    .\Update-Software.ps1 -IncludeModules -IncludeWsl
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$SkipWinget,
    [switch]$IncludeModules,
    [switch]$IncludeWsl
)

if (-not $SkipWinget) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Warning 'winget is not installed; skipping application upgrades.'
    }
    elseif ($PSCmdlet.ShouldProcess('All winget packages', 'Upgrade')) {
        winget upgrade --all --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
    }
    else {
        winget upgrade --include-unknown
    }
}

if ($IncludeModules) {
    $modules = Get-InstalledModule -ErrorAction SilentlyContinue
    foreach ($module in $modules) {
        $latest = Find-Module -Name $module.Name -Repository $module.Repository -ErrorAction SilentlyContinue
        if ($latest -and [version]$latest.Version -gt [version]$module.Version) {
            if ($PSCmdlet.ShouldProcess($module.Name, "Update module $($module.Version) -> $($latest.Version)")) {
                Update-Module -Name $module.Name -Force
            }
        }
    }
}

if ($IncludeWsl) {
    if (-not (Get-Command wsl -ErrorAction SilentlyContinue)) {
        Write-Warning 'WSL is not installed; skipping.'
    }
    elseif ($PSCmdlet.ShouldProcess('WSL', 'Update')) {
        wsl --update
    }
}
