# Shared PowerShell profile. Dot-sourced from $PROFILE by Install-Profile.ps1.
# Keep this fast: it runs every time a shell starts.

$script:RepoRoot = Split-Path $PSScriptRoot -Parent

# --- Make every script under Scripts\ callable by name -----------------------
Get-ChildItem (Join-Path $RepoRoot 'Scripts') -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    if (($env:Path -split ';') -notcontains $_.FullName) {
        $env:Path += ";$($_.FullName)"
    }
}

# --- PSReadLine -------------------------------------------------------------
# PSReadLine is already loaded in interactive consoles; skip when it isn't (e.g. in CI)
$psrl = Get-Module PSReadLine
if ($psrl) {
    Set-PSReadLineOption -HistoryNoDuplicates -BellStyle None
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    if ($psrl.Version -ge [version]'2.2.0') {
        # Fails when output is redirected; that's fine
        try { Set-PSReadLineOption -PredictionSource History -ErrorAction Stop } catch { $null = $_ }
    }
}
Remove-Variable psrl

# --- Prompt: path + git branch ---------------------------------------------
function prompt {
    $lastOk = $?
    $path = $ExecutionContext.SessionState.Path.CurrentLocation.Path
    if ($path.StartsWith($HOME, [StringComparison]::OrdinalIgnoreCase)) {
        $path = '~' + $path.Substring($HOME.Length)
    }

    $branch = $null
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $branch = git rev-parse --abbrev-ref HEAD 2>$null
    }

    Write-Host $path -NoNewline -ForegroundColor Cyan
    if ($branch) {
        Write-Host " ($branch)" -NoNewline -ForegroundColor Magenta
    }
    Write-Host ''
    $symbol = if ($lastOk) { '>' } else { '!' }
    $color = if ($lastOk) { 'Green' } else { 'Red' }
    Write-Host $symbol -NoNewline -ForegroundColor $color
    ' '
}

# --- Navigation -------------------------------------------------------------
function Set-LocationRepos { Set-Location (Join-Path $HOME 'source\repos') }
function Set-LocationScripts { Set-Location $script:RepoRoot }
function Set-LocationUp { Set-Location .. }
Set-Alias -Name repos -Value Set-LocationRepos
Set-Alias -Name scripts -Value Set-LocationScripts
Set-Alias -Name .. -Value Set-LocationUp

function New-AndEnterDirectory {
    param([Parameter(Mandatory)][string]$Path)
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
    Set-Location $Path
}
Set-Alias -Name mkcd -Value New-AndEnterDirectory

# --- Unix-ish helpers -------------------------------------------------------
function Get-CommandPath {
    param([Parameter(Mandatory)][string]$Name)
    Get-Command $Name -All -ErrorAction SilentlyContinue | Select-Object CommandType, Name, Source
}
Set-Alias -Name which -Value Get-CommandPath

function Update-FileTimestamp {
    param([Parameter(Mandatory)][string[]]$Path)
    foreach ($p in $Path) {
        if (Test-Path $p) { (Get-Item $p).LastWriteTime = Get-Date }
        else { New-Item -ItemType File -Path $p | Out-Null }
    }
}
Set-Alias -Name touch -Value Update-FileTimestamp

function Get-ChildItemWide { Get-ChildItem -Force @args | Format-Table Mode, LastWriteTime, Length, Name -AutoSize }
Set-Alias -Name ll -Value Get-ChildItemWide

# --- Git shortcuts ----------------------------------------------------------
function Get-GitStatusShort { git status -sb @args }
function Get-GitLogGraph { git log --oneline --graph --decorate -20 @args }
Set-Alias -Name gs -Value Get-GitStatusShort
Set-Alias -Name glog -Value Get-GitLogGraph

# --- Profile management -----------------------------------------------------
# To reload after editing, run:  . $PROFILE
$script:SharedProfilePath = $PSCommandPath
function Edit-Profile {
    $editor = if (Get-Command code -ErrorAction SilentlyContinue) { 'code' } else { 'notepad' }
    & $editor $script:SharedProfilePath
}

# Local, machine-specific additions that should not be committed
$localProfile = Join-Path $PSScriptRoot 'profile.local.ps1'
if (Test-Path $localProfile) { . $localProfile }
