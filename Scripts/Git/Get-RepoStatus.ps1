<#
.SYNOPSIS
    Shows a one-line status summary for every git repository under a folder.

.DESCRIPTION
    For each repository reports the current branch, how far it is ahead of / behind its
    upstream, how many files have uncommitted changes, and when the last commit was made.
    Uses whatever remote-tracking refs are already present; pass -Fetch to refresh them first.

.PARAMETER Path
    Root folder that contains your repositories. Defaults to ~\source\repos.

.PARAMETER Fetch
    Run 'git fetch' in each repository before reporting.

.PARAMETER DirtyOnly
    Only list repositories that have uncommitted changes or unpushed commits.

.EXAMPLE
    .\Get-RepoStatus.ps1 | Format-Table

.EXAMPLE
    .\Get-RepoStatus.ps1 -Fetch -DirtyOnly
#>
[CmdletBinding()]
param(
    [ValidateScript({ Test-Path $_ -PathType Container })]
    [string]$Path = (Join-Path $HOME 'source\repos'),

    [switch]$Fetch,

    [switch]$DirtyOnly
)

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'git was not found on PATH.'
}

$repos = Get-ChildItem -Path $Path -Directory |
    Where-Object { Test-Path (Join-Path $_.FullName '.git') }

foreach ($repo in $repos) {
    Push-Location $repo.FullName
    try {
        if ($Fetch) { git fetch --prune --quiet 2>$null }

        $branch = git rev-parse --abbrev-ref HEAD 2>$null
        $changes = @(git status --porcelain 2>$null).Count
        $ahead = 0
        $behind = 0
        if (git rev-parse --abbrev-ref '@{u}' 2>$null) {
            $counts = (git rev-list --left-right --count 'HEAD...@{u}' 2>$null) -split '\s+'
            $ahead = [int]$counts[0]
            $behind = [int]$counts[1]
        }
        $lastCommit = git log -1 --format='%cr' 2>$null

        $result = [pscustomobject]@{
            Repository = $repo.Name
            Branch     = $branch
            Ahead      = $ahead
            Behind     = $behind
            Changes    = $changes
            LastCommit = $lastCommit
        }

        if (-not $DirtyOnly -or $changes -gt 0 -or $ahead -gt 0) {
            $result
        }
    }
    finally {
        Pop-Location
    }
}
