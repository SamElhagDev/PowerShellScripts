<#
.SYNOPSIS
    Deletes local git branches that have already been merged (or whose remote is gone).

.DESCRIPTION
    Prunes remote-tracking refs, then deletes local branches that are fully merged into the
    base branch. With -IncludeGone it also deletes branches whose upstream was deleted on the
    remote, which is what happens after a squash-merged pull request.
    The current branch, the base branch and anything in -Protected are never touched.
    Supports -WhatIf so you can preview the list first.

.PARAMETER Path
    Path to the repository. Defaults to the current directory.

.PARAMETER BaseBranch
    Branch to compare against. Defaults to the remote's HEAD branch, falling back to 'main'.

.PARAMETER IncludeGone
    Also delete branches whose upstream branch no longer exists (forced delete).

.PARAMETER Protected
    Branch names that are never deleted.

.EXAMPLE
    .\Remove-MergedBranches.ps1 -WhatIf

.EXAMPLE
    .\Remove-MergedBranches.ps1 -IncludeGone -Confirm:$false
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [string]$Path = '.',

    [string]$BaseBranch,

    [switch]$IncludeGone,

    [string[]]$Protected = @('main', 'master', 'develop', 'dev', 'release')
)

Push-Location $Path
try {
    git rev-parse --is-inside-work-tree 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "'$Path' is not inside a git repository."
    }

    git fetch --prune --quiet 2>$null

    if (-not $BaseBranch) {
        $BaseBranch = (git symbolic-ref --short refs/remotes/origin/HEAD 2>$null) -replace '^origin/', ''
        if (-not $BaseBranch) { $BaseBranch = 'main' }
    }

    $current = git rev-parse --abbrev-ref HEAD
    $skip = @($current, $BaseBranch) + $Protected

    $merged = @(git branch --format='%(refname:short)' --merged $BaseBranch) |
        Where-Object { $_ -and $_ -notin $skip }

    $gone = @()
    if ($IncludeGone) {
        $gone = @(git branch --format='%(refname:short)|%(upstream:track)') |
            Where-Object { $_ -match '\|\[gone\]$' } |
            ForEach-Object { ($_ -split '\|')[0] } |
            Where-Object { $_ -notin $skip -and $_ -notin $merged }
    }

    if (-not $merged -and -not $gone) {
        Write-Verbose 'Nothing to clean up.'
        return
    }

    foreach ($branch in $merged) {
        if ($PSCmdlet.ShouldProcess($branch, "Delete branch (merged into $BaseBranch)")) {
            git branch -d $branch | Out-Null
            [pscustomobject]@{ Branch = $branch; Reason = "Merged into $BaseBranch" }
        }
    }

    foreach ($branch in $gone) {
        if ($PSCmdlet.ShouldProcess($branch, 'Force delete branch (upstream gone)')) {
            git branch -D $branch | Out-Null
            [pscustomobject]@{ Branch = $branch; Reason = 'Upstream gone' }
        }
    }
}
finally {
    Pop-Location
}
