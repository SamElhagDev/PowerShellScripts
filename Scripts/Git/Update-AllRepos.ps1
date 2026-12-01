<#
.SYNOPSIS
    Fetches and fast-forwards every git repository under a root folder.

.DESCRIPTION
    Finds git repositories under -Path (immediate children by default, deeper with -Depth),
    runs 'git fetch --prune' in each one and then 'git pull --ff-only' when it is safe to do so.
    Repositories with uncommitted changes, a detached HEAD or no upstream branch are fetched
    but never pulled, so nothing gets merged or overwritten behind your back.

.PARAMETER Path
    Root folder that contains your repositories. Defaults to ~\source\repos.

.PARAMETER Depth
    How many folder levels below -Path to search for repositories. Defaults to 1.

.EXAMPLE
    .\Update-AllRepos.ps1

.EXAMPLE
    .\Update-AllRepos.ps1 -Path D:\work -Depth 2 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path = (Join-Path $HOME 'source\repos'),

    [ValidateRange(1, 5)]
    [int]$Depth = 1
)

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'git was not found on PATH.'
}

$repos = Get-ChildItem -Path $Path -Directory -Recurse -Depth ($Depth - 1) -ErrorAction SilentlyContinue |
    Where-Object { Test-Path (Join-Path $_.FullName '.git') }

if (-not $repos) {
    Write-Warning "No git repositories found under '$Path'."
    return
}

$i = 0
foreach ($repo in $repos) {
    $i++
    Write-Progress -Activity 'Updating repositories' -Status $repo.Name -PercentComplete ($i / @($repos).Count * 100)

    Push-Location $repo.FullName
    try {
        $branch = git rev-parse --abbrev-ref HEAD 2>$null
        git fetch --prune --quiet 2>$null
        $upstream = git rev-parse --abbrev-ref '@{u}' 2>$null
        $behind = if ($upstream) { [int](git rev-list --count 'HEAD..@{u}' 2>$null) } else { 0 }

        $status =
            if (git status --porcelain) { 'Skipped (uncommitted changes)' }
            elseif ($branch -eq 'HEAD') { 'Skipped (detached HEAD)' }
            elseif (-not $upstream) { 'Skipped (no upstream)' }
            elseif ($behind -eq 0) { 'Up to date' }
            elseif ($PSCmdlet.ShouldProcess($repo.Name, "git pull --ff-only ($behind commit(s))")) {
                git pull --ff-only --quiet 2>$null
                if ($LASTEXITCODE -eq 0) { "Pulled $behind commit(s)" } else { 'Failed (branch has diverged)' }
            }
            else { "Behind by $behind" }

        [pscustomobject]@{
            Repository = $repo.Name
            Branch     = $branch
            Status     = $status
        }
    }
    finally {
        Pop-Location
    }
}

Write-Progress -Activity 'Updating repositories' -Completed
