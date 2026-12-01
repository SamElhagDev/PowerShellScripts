<#
.SYNOPSIS
    Scaffolds a new script in this repository with comment-based help and CmdletBinding.

.DESCRIPTION
    Creates Scripts\<Category>\<Name>.ps1 from a standard template so every script in the
    repo has the same shape (help block, [CmdletBinding()], param block). Validates that
    the name uses an approved PowerShell verb, then opens the file in VS Code if available.

.PARAMETER Name
    Verb-Noun script name, e.g. Get-Something.

.PARAMETER Category
    Subfolder of Scripts to put it in, e.g. Git, System, Network, Dev, Files.

.PARAMETER Synopsis
    One-line description for the help block.

.EXAMPLE
    .\New-Script.ps1 Get-WifiPassword -Category Network -Synopsis 'Shows saved Wi-Fi passwords.'
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory, Position = 0)]
    [ValidatePattern('^[A-Z][a-z]+-[A-Za-z0-9]+$')]
    [string]$Name,

    [Parameter(Mandatory)]
    [string]$Category,

    [string]$Synopsis = 'TODO: describe what this script does.'
)

$verb = $Name.Split('-')[0]
if ($verb -notin (Get-Verb).Verb) {
    throw "'$verb' is not an approved PowerShell verb. Run Get-Verb to see the list."
}

$repoRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$folder = Join-Path $repoRoot "Scripts\$Category"
$file = Join-Path $folder "$Name.ps1"

if (Test-Path $file) {
    throw "'$file' already exists."
}

$template = @"
<#
.SYNOPSIS
    $Synopsis

.DESCRIPTION
    TODO: longer description.

.EXAMPLE
    .\$Name.ps1
#>
[CmdletBinding()]
param(
)

"@

if ($PSCmdlet.ShouldProcess($file, 'Create script')) {
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    Set-Content -Path $file -Value $template -Encoding utf8
    if (Get-Command code -ErrorAction SilentlyContinue) {
        code $file
    }
    Get-Item $file
}
