<#
.SYNOPSIS
    Install or uninstall pstack-t3-code skills for T3 Code (Antigravity, Codex, Claude, Agents).
.EXAMPLE
    .\install.ps1
    .\install.ps1 -Target antigravity,codex
    .\install.ps1 -Target all -Full
    .\install.ps1 -Target C:\custom\skills
    .\install.ps1 -Uninstall
#>
[CmdletBinding()]
param(
    [string[]]$Target = @('auto'),
    [switch]$Full,
    [switch]$Uninstall,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$SkillsSrc = Join-Path $RepoRoot 'skills'
$AuxSrc = Join-Path $SkillsSrc 'poteto-mode\references\skills'
$HomeDir = [Environment]::GetFolderPath('UserProfile')

$KnownTargets = @{
    'antigravity' = Join-Path $HomeDir '.cc-switch\skills'
    'cc-switch'   = Join-Path $HomeDir '.cc-switch\skills'
    'gemini'      = Join-Path $HomeDir '.gemini\config\skills'
    'codex'       = Join-Path $HomeDir '.codex\skills'
    'claude'      = Join-Path $HomeDir '.claude\skills'
    'agents'      = Join-Path $HomeDir '.agents\skills'
}

function Resolve-TargetDirs {
    param([string[]]$Requested)
    $dirs = New-Object System.Collections.Generic.List[string]
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($t in $Requested) {
        $key = $t.Trim()
        if ($key -eq 'auto' -or $key -eq 'all') {
            foreach ($k in @('antigravity', 'codex', 'claude', 'agents')) {
                $p = $KnownTargets[$k]
                if ((Test-Path $p) -and $seen.Add($p)) {
                    $dirs.Add($p)
                }
            }
            if ($dirs.Count -eq 0) {
                $fallback = $KnownTargets['agents']
                if ($seen.Add($fallback)) { $dirs.Add($fallback) }
            }
        } elseif ($KnownTargets.ContainsKey($key.ToLowerInvariant())) {
            $p = $KnownTargets[$key.ToLowerInvariant()]
            if ($seen.Add($p)) { $dirs.Add($p) }
        } else {
            $p = [System.IO.Path]::GetFullPath($key)
            if ($seen.Add($p)) { $dirs.Add($p) }
        }
    }
    return $dirs
}

function Adapt-AuxSkillFrontmatter {
    param(
        [string]$SkillMdPath,
        [string]$NewName
    )
    $raw = [System.IO.File]::ReadAllText($SkillMdPath, [System.Text.UTF8Encoding]::new($false))
    if ($raw -match '(?s)^---\r?\n(.*?)\r?\n---\r?\n(.*)$') {
        $fmLines = $Matches[1] -split '\r?\n'
        $body = $Matches[2]
        $kept = New-Object System.Collections.Generic.List[string]
        $hasName = $false
        foreach ($line in $fmLines) {
            if ($line -match '^\s*(disable-model-invocation|icon|color)\s*:') { continue }
            if ($line -match '^\s*name\s*:') {
                $kept.Add("name: $NewName")
                $hasName = $true
            } else {
                $kept.Add($line)
            }
        }
        if (-not $hasName) {
            $kept.Insert(0, "name: $NewName")
        }
        $updated = "---`n" + ($kept -join "`n") + "`n---`n" + $body
        [System.IO.File]::WriteAllText($SkillMdPath, $updated, [System.Text.UTF8Encoding]::new($false))
    }
}

$CoreSkills = @(Get-ChildItem -Path $SkillsSrc -Directory | Select-Object -ExpandProperty Name | Sort-Object)
$AuxSkills = @(Get-ChildItem -Path $AuxSrc -Directory | Select-Object -ExpandProperty Name | Sort-Object)
$TargetDirs = Resolve-TargetDirs -Requested $Target

Write-Host "pstack-t3-code installer" -ForegroundColor Cyan
Write-Host "Targets: $($TargetDirs -join ', ')"
Write-Host "Mode: $(if ($Uninstall) { 'UNINSTALL' } elseif ($Full) { 'FULL (8 core + 28 auxiliary skills)' } else { 'COMPACT (8 top-level skills; all 22 playbooks, 24 principles, 28 auxiliary skills bundled inside poteto-mode)' })"

foreach ($destRoot in $TargetDirs) {
    if ($Uninstall) {
        if (-not (Test-Path $destRoot)) { continue }
        $toRemove = New-Object System.Collections.Generic.List[string]
        foreach ($s in $CoreSkills) { $toRemove.Add($s) }
        foreach ($a in $AuxSkills) { $toRemove.Add("pstack-$a") }
        foreach ($name in $toRemove) {
            $p = Join-Path $destRoot $name
            if (Test-Path $p) {
                if ($DryRun) {
                    Write-Host "[DRY-RUN] Remove $p"
                } else {
                    Remove-Item -Recurse -Force $p
                    Write-Host "Removed $p"
                }
            }
        }
        continue
    }

    if (-not $DryRun -and -not (Test-Path $destRoot)) {
        New-Item -ItemType Directory -Path $destRoot -Force | Out-Null
    }

    foreach ($skill in $CoreSkills) {
        $src = Join-Path $SkillsSrc $skill
        $dst = Join-Path $destRoot $skill
        if ($DryRun) {
            Write-Host "[DRY-RUN] Install $skill -> $dst"
        } else {
            if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
            Copy-Item -Recurse -Force $src $dst
        }
    }

    if ($Full) {
        foreach ($aux in $AuxSkills) {
            $src = Join-Path $AuxSrc $aux
            $prefixed = "pstack-$aux"
            $dst = Join-Path $destRoot $prefixed
            if ($DryRun) {
                Write-Host "[DRY-RUN] Install $prefixed -> $dst"
            } else {
                if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
                Copy-Item -Recurse -Force $src $dst
                $md = Join-Path $dst 'SKILL.md'
                if (Test-Path $md) {
                    Adapt-AuxSkillFrontmatter -SkillMdPath $md -NewName $prefixed
                }
            }
        }
    }

    $installedCount = if ($Full) { $CoreSkills.Count + $AuxSkills.Count } else { $CoreSkills.Count }
    Write-Host "Installed $installedCount skills into $destRoot" -ForegroundColor Green
}

if (-not $Uninstall) {
    $modelCfg = Join-Path $HomeDir '.t3\pstack-models.md'
    if (-not (Test-Path $modelCfg)) {
        Write-Host ""
        Write-Host "Next step: open T3 Code and run 'pstack-setup' to detect your enabled providers and write $modelCfg" -ForegroundColor Yellow
    } else {
        Write-Host ""
        Write-Host "Existing model config preserved at $modelCfg" -ForegroundColor Green
    }
}
