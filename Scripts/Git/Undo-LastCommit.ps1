<#
.SYNOPSIS
    Undoes the last commit while keeping its changes.

.DESCRIPTION
    Runs 'git reset --soft HEAD~1' (changes stay staged) or, with -Unstage, a mixed reset
    (changes stay in the working tree but unstaged). Refuses to run if the commit has
    already been pushed to the upstream branch, unless -Force is given.

.PARAMETER Unstage
    Leave the changes unstaged instead of staged.

.PARAMETER Force
    Allow undoing a commit that already exists on the upstream branch.

.EXAMPLE
    .\Undo-LastCommit.ps1

.EXAMPLE
    .\Undo-LastCommit.ps1 -Unstage
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [switch]$Unstage,
    [switch]$Force
)

git rev-parse --verify HEAD~1 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw 'There is no previous commit to reset to.'
}

$upstream = git rev-parse --abbrev-ref '@{u}' 2>$null
if ($upstream -and -not $Force) {
    git merge-base --is-ancestor HEAD '@{u}' 2>$null
    if ($LASTEXITCODE -eq 0) {
        throw "The last commit is already on '$upstream'. Use -Force if you really want to rewrite it."
    }
}

$subject = git log -1 --format='%h %s'
$mode = if ($Unstage) { '--mixed' } else { '--soft' }

if ($PSCmdlet.ShouldProcess($subject, "git reset $mode HEAD~1")) {
    git reset $mode HEAD~1
    Write-Verbose "Undid commit: $subject"
}
