Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

function Read-File([string]$relativePath) {
    $path = Join-Path $repoRoot $relativePath
    if (-not (Test-Path $path)) {
        throw "Missing required file: $relativePath"
    }

    return Get-Content $path -Raw
}

$checks = @(
    @{
        Name = "CLAUDE canUnlock uses 3-argument signature"
        Text = Read-File "CLAUDE.md"
        Pattern = "canUnlock\(trick: Trick, prereqs: TrickPrereq\[\], userUnlocks: Set<string>\): boolean"
    }
    @{
        Name = "CLAUDE documents attempt-videos thumbnail strategy"
        Text = Read-File "CLAUDE.md"
        Pattern = "play-button placeholder over a static poster frame"
    }
    @{
        Name = "CLAUDE narrows accepted upload formats"
        Text = Read-File "CLAUDE.md"
        Pattern = "mp4, mov only"
    }
    @{
        Name = "FEAT-001 adds self-reference check constraint"
        Text = Read-File ".claude/specs/feat-001-bootstrap-data-layer.md"
        Pattern = "CHECK \(trick_id != prereq_id\)"
    }
    @{
        Name = "FEAT-001 pins deterministic trick count"
        Text = Read-File ".claude/specs/feat-001-bootstrap-data-layer.md"
        Pattern = "\b18 tricks\b"
    }
    @{
        Name = "FEAT-001 documents username sign-up flow"
        Text = Read-File ".claude/specs/feat-001-bootstrap-data-layer.md"
        Pattern = "options\.data\.username"
    }
    @{
        Name = "FEAT-001 includes attempt-videos bucket creation"
        Text = Read-File ".claude/specs/feat-001-bootstrap-data-layer.md"
        Pattern = "attempt-videos"
    }
    @{
        Name = "FEAT-001 includes DAG validation query or script"
        Text = Read-File ".claude/specs/feat-001-bootstrap-data-layer.md"
        Pattern = "DAG validation (query|script)"
    }
    @{
        Name = "FEAT-001 adds CI smoke test for AC1"
        Text = Read-File ".claude/specs/feat-001-bootstrap-data-layer.md"
        Pattern = "npx expo export --platform web"
    }
    @{
        Name = "FEAT-002 defines 3-state lock model"
        Text = Read-File ".claude/specs/feat-002-skill-tree-unlock.md"
        Pattern = "Locked.*Unlockable.*Unlocked"
    }
    @{
        Name = "FEAT-002 makes unlocks permanent"
        Text = Read-File ".claude/specs/feat-002-skill-tree-unlock.md"
        Pattern = "Unlocks are permanent"
    }
    @{
        Name = "FEAT-002 clarifies upload progress limitation"
        Text = Read-File ".claude/specs/feat-002-skill-tree-unlock.md"
        Pattern = 'Supabase `upload\(\)` doesn''t expose native progress'
    }
    @{
        Name = "FEAT-002 narrows accepted upload formats"
        Text = Read-File ".claude/specs/feat-002-skill-tree-unlock.md"
        Pattern = "mp4/mov"
    }
    @{
        Name = "FEAT-002 specifies toast unlock confirmation"
        Text = Read-File ".claude/specs/feat-002-skill-tree-unlock.md"
        Pattern = "toast"
    }
    @{
        Name = "FEAT-002 documents disabled upload tooltip for locked tricks"
        Text = Read-File ".claude/specs/feat-002-skill-tree-unlock.md"
        Pattern = "disabled Upload button with tooltip listing missing prereqs"
    }
    @{
        Name = "FEAT-003 places search UI in Feed tab"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = "search bar at top of Feed tab"
    }
    @{
        Name = "FEAT-003 clarifies own-profile route reuse"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = 'Profile tab reuses `profile/\[id\]\.tsx` with `id = currentUser`'
    }
    @{
        Name = "FEAT-003 adds text_pattern_ops index"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = "text_pattern_ops"
    }
    @{
        Name = "FEAT-003 pins profile attempt grid to latest 9"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = "latest 9 attempts \(3x3 grid\)"
    }
    @{
        Name = "FEAT-003 specifies like debounce interval"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = "500ms"
    }
    @{
        Name = "FEAT-003 clarifies XSS sanitization"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = 'React Native `Text` auto-escapes on render'
    }
    @{
        Name = "FEAT-003 notes feed query scaling concern"
        Text = Read-File ".claude/specs/feat-003-social-feed.md"
        Pattern = "correlated subqueries for counts are fine for MVP"
    }
)

$failures = @()

foreach ($check in $checks) {
    if ($check.Text -notmatch $check.Pattern) {
        $failures += $check.Name
    }
}

if ($failures.Count -gt 0) {
    Write-Host "Spec revision checks failed:" -ForegroundColor Red
    foreach ($failure in $failures) {
        Write-Host " - $failure" -ForegroundColor Red
    }
    exit 1
}

Write-Host "All spec revision checks passed." -ForegroundColor Green
