# PowerShell Scripts

[![CI](https://github.com/SamElhagDev/PowerShellScripts/actions/workflows/ci.yml/badge.svg)](https://github.com/SamElhagDev/PowerShellScripts/actions/workflows/ci.yml)
![PowerShell 5.1 | 7+](https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-5391FE?logo=powershell&logoColor=white)
![Platform: Windows](https://img.shields.io/badge/platform-Windows-0078D6?logo=windows&logoColor=white)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

The PowerShell scripts and shell profile I use day to day on Windows dev machines. They cover keeping many git repos in sync, cleaning up disk space and build output, debugging ports and network issues, and tidying files.

Every script is self-contained. Each one has comment-based help (`Get-Help .\Script.ps1 -Full`) and returns objects rather than formatted text. Anything that changes state supports `-WhatIf` and `-Confirm`.

## Quick start

```powershell
git clone https://github.com/SamElhagDev/PowerShellScripts.git
cd PowerShellScripts

# Hook the shared profile into your $PROFILE (adds one line, idempotent)
.\Profile\Install-Profile.ps1 -Verbose

# Restart the shell. Every script under Scripts\ is now on PATH:
Get-RepoStatus.ps1 -DirtyOnly
```

If script execution is blocked, allow local scripts for your user first:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

## What's inside

### Git — `Scripts/Git`

| Script | What it does |
| --- | --- |
| `Update-AllRepos.ps1` | Fetches every repo under `~\source\repos` and fast-forwards the ones that are clean. Skips dirty, detached and upstream-less repos. |
| `Get-RepoStatus.ps1` | One row per repo with its branch, ahead/behind counts, uncommitted changes and last commit time. |
| `Remove-MergedBranches.ps1` | Deletes local branches already merged into the base branch. With `-IncludeGone` it also deletes branches whose remote was deleted (squash merges). |
| `Undo-LastCommit.ps1` | Soft-resets the last commit and keeps its changes. Refuses if the commit is already pushed. |

### System — `Scripts/System`

| Script | What it does |
| --- | --- |
| `Get-SystemInfo.ps1` | OS, build, uptime, CPU, RAM, GPU and disk usage as a single object. |
| `Clear-TempFiles.ps1` | Removes old files from the temp folders and reports the MB freed. Can also empty the Recycle Bin. |
| `Get-FolderSize.ps1` | Lists the largest subfolders of a directory, for finding where disk space went. |
| `Update-Software.ps1` | Runs `winget upgrade --all`, and can also update PowerShell modules and WSL. |

### Network — `Scripts/Network`

| Script | What it does |
| --- | --- |
| `Test-Port.ps1` | Fast TCP port checks across many hosts and ports with a real timeout. |
| `Get-PortProcess.ps1` | Shows which process owns a port, and can stop it with `-Stop`. Answers "port 5000 is already in use". |
| `Get-NetworkSummary.ps1` | Shows the IPs, gateway, DNS, link speed and network profile of active adapters. Can also look up your public IP. |
| `Reset-NetworkStack.ps1` | Flushes DNS and renews DHCP. `-Full` also resets Winsock and TCP/IP (requires admin). |

### Dev — `Scripts/Dev`

| Script | What it does |
| --- | --- |
| `Remove-BuildArtifacts.ps1` | Recursively deletes `bin`, `obj`, `node_modules`, `__pycache__` and similar folders, and reports the space reclaimed. |
| `Add-PathEntry.ps1` | Adds a folder to the user or machine PATH without duplicates and updates the current session. |
| `New-Script.ps1` | Creates a new script in this repo from the standard template, with an approved-verb check. |

### Files — `Scripts/Files`

| Script | What it does |
| --- | --- |
| `Backup-Folder.ps1` | Zips a folder to a timestamped archive and keeps only the newest N. |
| `Find-DuplicateFiles.ps1` | Finds identical files, grouping by size first and then hashing, and reports the wasted space. |
| `Move-FilesByType.ps1` | Sorts Downloads (or any folder) into Images, Documents, Installers and similar folders without overwriting anything. |

### Profile — `Profile/`

`profile.ps1` is dot-sourced from your `$PROFILE` and adds:

- A prompt that shows the current path and git branch, with a red `!` after a failed command
- PSReadLine history search on the up and down arrows, menu completion and history predictions
- All `Scripts\*` folders on `PATH`
- Aliases: `repos`, `scripts`, `..`, `mkcd`, `which`, `touch`, `ll`, `gs`, `glog`, `Edit-Profile`

Machine-specific additions go in `Profile/profile.local.ps1`, which git ignores and the profile loads automatically if it exists.

### Learning — `Learning/`

Exercise files from when I was first learning PowerShell: variables, branching and loops, providers, functions and simple UIs. I kept them for reference. They are not linted or tested.

## Examples

```powershell
# Morning sync: pull everything that's safe to pull
Update-AllRepos.ps1 | Where-Object Status -like 'Pulled*'

# What's holding port 3000? Kill it.
Get-PortProcess.ps1 3000 -Stop

# Reclaim space from old build output across all projects (preview first)
Remove-BuildArtifacts.ps1 ~\source\repos -WhatIf
Remove-BuildArtifacts.ps1 ~\source\repos | Measure-Object SizeMB -Sum

# Is the database reachable from here?
'sql01', 'sql02' | Test-Port.ps1 -Port 1433 -TimeoutMs 500

# Weekly backup via Task Scheduler
Backup-Folder.ps1 ~\Documents\Notes -Destination D:\Backups -Keep 8
```

## Development

```powershell
# Scaffold a new script
.\Scripts\Dev\New-Script.ps1 Get-Something -Category System -Synopsis 'Gets something useful.'

# Lint and test, the same as CI (installs Pester 5 and PSScriptAnalyzer if missing)
.\Tests\Invoke-Tests.ps1
```

Conventions, enforced by `Tests/Scripts.Tests.ps1`:

- `Verb-Noun.ps1` file names that use approved verbs (`Get-Verb`)
- `[CmdletBinding()]` on every script, plus `SupportsShouldProcess` for anything that changes state
- Comment-based help with a `.SYNOPSIS` and at least one `.EXAMPLE`
- Output objects, not formatted strings, so results can be piped, filtered and exported
- Runs on both Windows PowerShell 5.1 and PowerShell 7

CI runs PSScriptAnalyzer and Pester on both PowerShell editions for every push and pull request.

## License

[MIT](LICENSE)
