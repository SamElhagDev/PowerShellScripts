#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0' }

BeforeDiscovery {
    $repoRoot = Split-Path $PSScriptRoot -Parent
    $scripts = Get-ChildItem (Join-Path $repoRoot 'Scripts'), (Join-Path $repoRoot 'Profile') -Filter *.ps1 -Recurse |
        Where-Object Name -NE 'profile.ps1' |
        ForEach-Object { @{ Name = $_.Name; Path = $_.FullName } }
}

Describe 'Script conventions: <Name>' -ForEach $scripts {
    BeforeAll {
        $tokens = $null
        $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
        $help = Get-Help $Path -ErrorAction SilentlyContinue
    }

    It 'parses without syntax errors' {
        $errors | Should -BeNullOrEmpty
    }

    It 'uses an approved verb in its file name' {
        $verb = ($Name -split '-')[0]
        (Get-Verb).Verb | Should -Contain $verb
    }

    It 'declares [CmdletBinding()]' {
        $ast.ParamBlock.Attributes.TypeName.Name | Should -Contain 'CmdletBinding'
    }

    It 'has a synopsis' {
        $help.Synopsis | Should -Not -BeNullOrEmpty
        $help.Synopsis | Should -Not -Match 'TODO'
    }

    It 'has at least one example' {
        @($help.Examples.Example).Count | Should -BeGreaterThan 0
    }
}

Describe 'Shared profile' {
    It 'parses without syntax errors' {
        $errors = $null
        $profilePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'Profile\profile.ps1'
        [System.Management.Automation.Language.Parser]::ParseFile($profilePath, [ref]$null, [ref]$errors) | Out-Null
        $errors | Should -BeNullOrEmpty
    }
}
