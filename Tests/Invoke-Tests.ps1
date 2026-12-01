<#
.SYNOPSIS
    Runs PSScriptAnalyzer and the Pester test suite, the same way CI does.

.DESCRIPTION
    Installs Pester 5 and PSScriptAnalyzer for the current user if they are missing, lints
    everything under Scripts and Profile with the repo's analyzer settings, then runs all
    *.Tests.ps1 files. Exits non-zero if either step fails.

.PARAMETER SkipAnalyzer
    Only run the Pester tests.

.EXAMPLE
    .\Tests\Invoke-Tests.ps1
#>
[CmdletBinding()]
param(
    [switch]$SkipAnalyzer
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent

foreach ($req in @(@{ Name = 'Pester'; Min = '5.5.0' }, @{ Name = 'PSScriptAnalyzer'; Min = '1.21.0' })) {
    $installed = Get-Module -ListAvailable $req.Name | Where-Object Version -GE $req.Min
    if (-not $installed) {
        Write-Verbose "Installing $($req.Name) >= $($req.Min)"
        Install-Module $req.Name -MinimumVersion $req.Min -Scope CurrentUser -Force -SkipPublisherCheck
    }
}

$failed = $false

if (-not $SkipAnalyzer) {
    Import-Module PSScriptAnalyzer
    $settings = Join-Path $repoRoot 'PSScriptAnalyzerSettings.psd1'
    # Tests are excluded: Pester's BeforeAll/It scoping trips the unused-variable rule
    $issues = foreach ($folder in 'Scripts', 'Profile') {
        Invoke-ScriptAnalyzer -Path (Join-Path $repoRoot $folder) -Recurse -Settings $settings
    }
    if ($issues) {
        $issues | Format-Table RuleName, Severity, ScriptName, Line, Message -AutoSize -Wrap | Out-String | Write-Host
        $failed = $true
    }
    else {
        Write-Host 'PSScriptAnalyzer: no issues found.' -ForegroundColor Green
    }
}

Import-Module Pester -MinimumVersion 5.5.0
$config = New-PesterConfiguration
$config.Run.Path = $PSScriptRoot
$config.Run.PassThru = $true
$config.Output.Verbosity = 'Detailed'
$config.TestResult.Enabled = [bool]$env:CI
$config.TestResult.OutputPath = Join-Path $repoRoot 'TestResults\testResults.xml'

$result = Invoke-Pester -Configuration $config
if ($result.FailedCount -gt 0) { $failed = $true }

if ($failed) { exit 1 }
