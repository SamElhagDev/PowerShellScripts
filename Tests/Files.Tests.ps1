#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0' }

BeforeAll {
    $scripts = Join-Path (Split-Path $PSScriptRoot -Parent) 'Scripts'
}

Describe 'Find-DuplicateFiles' {
    BeforeAll {
        $content = 'x' * 4096
        Set-Content -Path "$TestDrive\a.txt" -Value $content
        Set-Content -Path "$TestDrive\b.txt" -Value $content
        New-Item -ItemType Directory "$TestDrive\sub" | Out-Null
        Set-Content -Path "$TestDrive\sub\c.txt" -Value $content
        Set-Content -Path "$TestDrive\unique.txt" -Value ('y' * 4096)
        Set-Content -Path "$TestDrive\tiny1.txt" -Value 'same'
        Set-Content -Path "$TestDrive\tiny2.txt" -Value 'same'

        $result = & "$scripts\Files\Find-DuplicateFiles.ps1" -Path $TestDrive
    }

    It 'returns one group for the three identical files' {
        @($result).Count | Should -Be 1
        $result.Count | Should -Be 3
    }

    It 'ignores files below the minimum size' {
        $result.Files | Should -Not -Contain "$TestDrive\tiny1.txt"
    }

    It 'does not include unique files' {
        $result.Files | Should -Not -Contain "$TestDrive\unique.txt"
    }
}

Describe 'Move-FilesByType' {
    BeforeEach {
        $dir = Join-Path $TestDrive ([guid]::NewGuid())
        New-Item -ItemType Directory $dir | Out-Null
        'img' | Set-Content "$dir\photo.JPG"
        'doc' | Set-Content "$dir\report.pdf"
        'bin' | Set-Content "$dir\thing.unknownext"
    }

    It 'sorts files into category folders' {
        & "$scripts\Files\Move-FilesByType.ps1" -Path $dir | Out-Null
        "$dir\Images\photo.JPG" | Should -Exist
        "$dir\Documents\report.pdf" | Should -Exist
        "$dir\Other\thing.unknownext" | Should -Exist
    }

    It 'does not overwrite existing files' {
        New-Item -ItemType Directory "$dir\Documents" | Out-Null
        'older' | Set-Content "$dir\Documents\report.pdf"
        & "$scripts\Files\Move-FilesByType.ps1" -Path $dir | Out-Null
        "$dir\Documents\report (1).pdf" | Should -Exist
        Get-Content "$dir\Documents\report.pdf" | Should -Be 'older'
    }

    It 'changes nothing with -WhatIf' {
        & "$scripts\Files\Move-FilesByType.ps1" -Path $dir -WhatIf | Out-Null
        "$dir\photo.JPG" | Should -Exist
        "$dir\Images" | Should -Not -Exist
    }
}

Describe 'Backup-Folder' {
    It 'keeps only the newest archives' {
        $src = New-Item -ItemType Directory "$TestDrive\data" -Force
        'hello' | Set-Content "$src\file.txt"
        $dest = "$TestDrive\backups"
        New-Item -ItemType Directory $dest | Out-Null
        # Pre-seed older archives so the test does not depend on the clock
        foreach ($stamp in '20200101_000000', '20200102_000000', '20200103_000000') {
            Set-Content "$dest\data_$stamp.zip" -Value 'old'
        }

        & "$scripts\Files\Backup-Folder.ps1" -Path $src -Destination $dest -Keep 2 | Out-Null

        $remaining = (Get-ChildItem $dest -Filter 'data_*.zip').Name
        $remaining.Count | Should -Be 2
        $remaining | Should -Contain 'data_20200103_000000.zip'
        $remaining | Should -Not -Contain 'data_20200101_000000.zip'
    }
}

Describe 'Remove-BuildArtifacts' {
    BeforeEach {
        $root = Join-Path $TestDrive ([guid]::NewGuid())
        New-Item -ItemType Directory "$root\app\bin", "$root\app\obj", "$root\web\node_modules\pkg\bin", "$root\.git\objects\bin", "$root\app\src" | Out-Null
        'code' | Set-Content "$root\app\src\Program.cs"
    }

    It 'removes artifact folders but keeps source and .git' {
        & "$scripts\Dev\Remove-BuildArtifacts.ps1" -Path $root -Confirm:$false | Out-Null
        "$root\app\bin" | Should -Not -Exist
        "$root\app\obj" | Should -Not -Exist
        "$root\web\node_modules" | Should -Not -Exist
        "$root\app\src\Program.cs" | Should -Exist
        "$root\.git\objects\bin" | Should -Exist
    }

    It 'reports nested artifact folders only once' {
        $result = & "$scripts\Dev\Remove-BuildArtifacts.ps1" -Path $root -WhatIf
        $result.Folder | Should -Not -Contain 'web\node_modules\pkg\bin'
        @($result).Count | Should -Be 3
    }
}
