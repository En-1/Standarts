<#
.SYNOPSIS
  Backup / restore of Claude Code Desktop workstation state.

.DESCRIPTION
  Backs up everything that is lost on app reinstall or OS reinstall and cannot be
  regenerated: session topology (titles, model, cwd, archived flag), conversation
  transcripts, agent memory, custom subagents and user settings.

  Deliberately NOT backed up (auth material and machine-local junk):
    %APPDATA%\Claude\buddy-tokens.json, Network\Cookies, Local Storage,
    Session Storage, WebStorage, Cache, blob_storage
    ~\.claude\{tasks,backups,shell-snapshots,session-env,ide,sessions}

.PARAMETER Mode
  Backup  - copy live state into this repository (default)
  Restore - copy this repository back onto a fresh machine
  Scan    - grep the backed-up content for probable secrets before pushing

.PARAMETER Root
  Backup repository root. Defaults to the folder containing this script.

.PARAMETER NoTranscripts
  Skip all *.jsonl transcripts (topology and memory only).

.PARAMETER IncludeArchived
  Also back up transcripts of archived sessions. Off by default: archived chats are
  the bulk of the volume (68 of 120 MB). Their session metadata is always kept, so
  the chat entry survives a restore even without its transcript.

.PARAMETER SkipOrphans
  Skip transcripts that have no session metadata left, i.e. chats deleted from the
  UI. Off by default.

.EXAMPLE
  powershell -File backup.ps1
  powershell -File backup.ps1 -Mode Scan
  powershell -File backup.ps1 -Mode Restore
#>
[CmdletBinding()]
param(
    [ValidateSet('Backup', 'Restore', 'Scan')]
    [string]$Mode = 'Backup',
    [string]$Root,
    [switch]$NoTranscripts,
    [switch]$IncludeArchived,
    [switch]$SkipOrphans
)

$ErrorActionPreference = 'Stop'

# $PSScriptRoot is not populated in param() defaults under powershell.exe -File.
if (-not $Root) { $Root = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $Root) { throw 'Cannot determine backup root; pass -Root explicitly.' }

$StoreParent = Join-Path $env:APPDATA 'Claude\claude-code-sessions'
$ClaudeHome = Join-Path $env:USERPROFILE '.claude'
$ProjectsDir = Join-Path $ClaudeHome 'projects'

$BkSessions = Join-Path $Root 'sessions'
$BkConfig = Join-Path $Root 'config'
$BkMemory = Join-Path $Root 'memory'
$BkTranscripts = Join-Path $Root 'transcripts'

function Write-Step($text) { Write-Host "  $text" }

function Ensure-Dir($path) {
    if (-not (Test-Path $path)) { New-Item -ItemType Directory -Force -Path $path | Out-Null }
}

# The live store lives at <APPDATA>\Claude\claude-code-sessions\<orgId>\<userId>.
# Both UUIDs come from the signed-in account, so they may differ after a reinstall;
# Restore always targets whatever pair exists on the current machine.
function Get-LiveStorePath {
    if (-not (Test-Path $StoreParent)) { return $null }
    $pairs = Get-ChildItem $StoreParent -Directory -ErrorAction SilentlyContinue |
        ForEach-Object { Get-ChildItem $_.FullName -Directory -ErrorAction SilentlyContinue }
    if (-not $pairs) { return $null }
    # After a sign-in to another org the old pair stays on disk with more sessions,
    # so pick the pair the app wrote to most recently, not the biggest one.
    $best = $pairs | Sort-Object -Descending {
        $newest = Get-ChildItem $_.FullName -Filter 'local_*.json' -File -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($newest) { $newest.LastWriteTime } else { [datetime]::MinValue }
    } | Select-Object -First 1
    return $best.FullName
}

function Read-SessionMeta($file) {
    try { return Get-Content $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json }
    catch { return $null }
}

function Format-Epoch($ms) {
    if (-not $ms) { return '' }
    return [datetimeoffset]::FromUnixTimeMilliseconds([int64]$ms).LocalDateTime.ToString('yyyy-MM-dd HH:mm')
}

function Assert-AppClosed {
    $proc = Get-Process -Name 'claude' -ErrorAction SilentlyContinue
    if ($proc) {
        throw 'Claude is running. Close the app before restoring, otherwise it will overwrite the restored session store on exit.'
    }
}

# ---------------------------------------------------------------- Backup ----

function Invoke-Backup {
    $live = Get-LiveStorePath
    if (-not $live) { throw "Session store not found under $StoreParent" }
    $rel = $live.Substring($StoreParent.Length).TrimStart('\')

    Write-Host 'Backing up Claude workstation state'
    Write-Host "  source store: $rel"

    # 1. Session topology --------------------------------------------------
    $dst = Join-Path $BkSessions $rel
    Ensure-Dir $dst
    Get-ChildItem $dst -File -ErrorAction SilentlyContinue | Remove-Item -Force
    Copy-Item (Join-Path $live '*') $dst -Force -Recurse
    $metaFiles = Get-ChildItem $dst -Filter 'local_*.json' -File
    $allMeta = $metaFiles | ForEach-Object { Read-SessionMeta $_ } | Where-Object { $_ }
    Write-Step ("sessions:    {0} files ({1} archived)" -f `
        $metaFiles.Count, ($allMeta | Where-Object { $_.isArchived }).Count)

    # A transcript file is named <cliSessionId>.jsonl, which is how it maps back to
    # a session. No metadata for it means the chat was deleted from the UI.
    $archivedCli = @{}
    $knownCli = @{}
    foreach ($m in $allMeta) {
        if ($m.cliSessionId) {
            $knownCli[$m.cliSessionId] = $true
            if ($m.isArchived) { $archivedCli[$m.cliSessionId] = $true }
        }
    }

    # 2. Subagents and user settings ---------------------------------------
    Ensure-Dir $BkConfig
    $agentsSrc = Join-Path $ClaudeHome 'agents'
    if (Test-Path $agentsSrc) {
        $agentsDst = Join-Path $BkConfig 'agents'
        Ensure-Dir $agentsDst
        Get-ChildItem $agentsDst -File -ErrorAction SilentlyContinue | Remove-Item -Force
        Copy-Item (Join-Path $agentsSrc '*') $agentsDst -Force -Recurse
        Write-Step ("agents:      {0} files" -f (Get-ChildItem $agentsDst -File).Count)
    }
    foreach ($f in @('settings.json')) {
        $src = Join-Path $ClaudeHome $f
        if (Test-Path $src) { Copy-Item $src (Join-Path $BkConfig $f) -Force }
    }

    # 3. Agent memory and transcripts, per project slug --------------------
    $memCount = 0
    $trCount = 0
    $trBytes = 0
    $skipArchived = 0
    $skipOrphan = 0
    $backedUpCli = @{}
    # Rebuilt from scratch so that files excluded by the current switches actually
    # disappear from the working copy instead of lingering from an earlier run.
    if (-not $NoTranscripts -and (Test-Path $BkTranscripts)) {
        Remove-Item $BkTranscripts -Recurse -Force
    }
    foreach ($slugDir in (Get-ChildItem $ProjectsDir -Directory -ErrorAction SilentlyContinue)) {
        $slug = $slugDir.Name

        $memSrc = Join-Path $slugDir.FullName 'memory'
        if (Test-Path $memSrc) {
            $memDst = Join-Path $BkMemory $slug
            Ensure-Dir $memDst
            Get-ChildItem $memDst -File -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force
            Copy-Item (Join-Path $memSrc '*') $memDst -Force -Recurse
            $memCount += (Get-ChildItem $memDst -File -Recurse).Count
        }

        if (-not $NoTranscripts) {
            $jsonl = Get-ChildItem $slugDir.FullName -Filter '*.jsonl' -File -ErrorAction SilentlyContinue
            foreach ($j in $jsonl) {
                $cli = [System.IO.Path]::GetFileNameWithoutExtension($j.Name)
                if (-not $IncludeArchived -and $archivedCli.ContainsKey($cli)) { $skipArchived++; continue }
                if ($SkipOrphans -and -not $knownCli.ContainsKey($cli)) { $skipOrphan++; continue }
                $trDst = Join-Path $BkTranscripts $slug
                Ensure-Dir $trDst
                Copy-Item $j.FullName (Join-Path $trDst $j.Name) -Force
                $backedUpCli[$cli] = $true
                $trCount++
                $trBytes += $j.Length
            }
        }
    }
    Write-Step ("memory:      {0} files" -f $memCount)
    if ($NoTranscripts) {
        Write-Step 'transcripts: skipped (-NoTranscripts)'
    } else {
        Write-Step ("transcripts: {0} files, {1} MB (skipped: {2} archived, {3} orphaned)" -f `
            $trCount, [math]::Round($trBytes / 1MB, 1), $skipArchived, $skipOrphan)
    }

    # 4. Human-readable index ----------------------------------------------
    $rows = $allMeta | Sort-Object -Descending { [int64]($_.lastActivityAt) }

    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Session index')
    $lines.Add('')
    $lines.Add(('Generated: {0}  |  sessions: {1}  |  store: `{2}`' -f `
        (Get-Date -Format 'yyyy-MM-dd HH:mm'), $rows.Count, $rel))
    $lines.Add('')
    $lines.Add('Restores the human-readable part by hand if the on-disk format ever changes.')
    $lines.Add('`transcript` is the file name under `transcripts/<slug>/`; a dash means the')
    $lines.Add('transcript was not backed up (archived chats are skipped by default).')
    $lines.Add('')
    $lines.Add('| Last activity | Title | Project | Model / effort | Arch | transcript |')
    $lines.Add('|---|---|---|---|---|---|')
    foreach ($r in $rows) {
        $title = ([string]$r.title) -replace '\|', '\|'
        $proj = ''
        if ($r.cwd) { $proj = Split-Path $r.cwd -Leaf }
        $model = [string]$r.model
        if ($r.effort) { $model = "$model / $($r.effort)" }
        $arch = ''
        if ($r.isArchived) { $arch = 'yes' }
        $tr = '-'
        if ($r.cliSessionId -and $backedUpCli.ContainsKey($r.cliSessionId)) {
            $tr = '`' + $r.cliSessionId + '`'
        }
        $lines.Add(('| {0} | {1} | {2} | {3} | {4} | {5} |' -f `
            (Format-Epoch $r.lastActivityAt), $title, $proj, $model, $arch, $tr))
    }
    $lines.Add('')
    $lines.Add('| sessionId | cliSessionId |')
    $lines.Add('|---|---|')
    foreach ($r in $rows) {
        $lines.Add(('| `{0}` | `{1}` |' -f $r.sessionId, $r.cliSessionId))
    }
    $lines -join "`r`n" | Out-File (Join-Path $Root 'INDEX.md') -Encoding utf8

    # 5. Manifest ------------------------------------------------------------
    [pscustomobject]@{
        generatedAt      = (Get-Date).ToString('o')
        machine          = $env:COMPUTERNAME
        user             = $env:USERNAME
        storeRelPath     = $rel
        sessions         = $metaFiles.Count
        archivedSessions = ($allMeta | Where-Object { $_.isArchived }).Count
        memoryFiles      = $memCount
        transcriptFiles  = $trCount
        transcriptBytes  = $trBytes
        skippedArchived  = $skipArchived
        skippedOrphaned  = $skipOrphan
        includeArchived  = [bool]$IncludeArchived
        skipOrphans      = [bool]$SkipOrphans
    } | ConvertTo-Json | Out-File (Join-Path $Root 'manifest.json') -Encoding utf8

    Write-Host 'Backup complete.'
}

# --------------------------------------------------------------- Restore ----

function Invoke-Restore {
    Assert-AppClosed

    $live = Get-LiveStorePath
    if (-not $live) {
        throw "No session store on this machine yet. Install Claude, sign in, open one session so that $StoreParent\<orgId>\<userId> is created, close the app, then re-run Restore."
    }
    Write-Host 'Restoring Claude workstation state'
    Write-Step "target store: $($live.Substring($StoreParent.Length).TrimStart('\'))"

    # 1. Session topology --------------------------------------------------
    $srcMeta = Get-ChildItem $BkSessions -Filter 'local_*.json' -File -Recurse -ErrorAction SilentlyContinue
    foreach ($m in $srcMeta) { Copy-Item $m.FullName (Join-Path $live $m.Name) -Force }
    Write-Step ("sessions:    {0} files" -f $srcMeta.Count)

    # 2. Subagents and settings --------------------------------------------
    $agentsSrc = Join-Path $BkConfig 'agents'
    if (Test-Path $agentsSrc) {
        $agentsDst = Join-Path $ClaudeHome 'agents'
        Ensure-Dir $agentsDst
        Copy-Item (Join-Path $agentsSrc '*') $agentsDst -Force -Recurse
        Write-Step ("agents:      {0} files" -f (Get-ChildItem $agentsSrc -File).Count)
    }
    $settingsSrc = Join-Path $BkConfig 'settings.json'
    if (Test-Path $settingsSrc) { Copy-Item $settingsSrc (Join-Path $ClaudeHome 'settings.json') -Force }

    # 3. Memory and transcripts --------------------------------------------
    $memCount = 0
    foreach ($slugDir in (Get-ChildItem $BkMemory -Directory -ErrorAction SilentlyContinue)) {
        $dst = Join-Path $ProjectsDir "$($slugDir.Name)\memory"
        Ensure-Dir $dst
        Copy-Item (Join-Path $slugDir.FullName '*') $dst -Force -Recurse
        $memCount += (Get-ChildItem $slugDir.FullName -File -Recurse).Count
    }
    Write-Step ("memory:      {0} files" -f $memCount)

    $trCount = 0
    foreach ($slugDir in (Get-ChildItem $BkTranscripts -Directory -ErrorAction SilentlyContinue)) {
        $dst = Join-Path $ProjectsDir $slugDir.Name
        Ensure-Dir $dst
        foreach ($j in (Get-ChildItem $slugDir.FullName -Filter '*.jsonl' -File)) {
            Copy-Item $j.FullName (Join-Path $dst $j.Name) -Force
            $trCount++
        }
    }
    Write-Step ("transcripts: {0} files" -f $trCount)

    Write-Host 'Restore complete. Start Claude and check the session list.'
    Write-Host 'Note: project folders must sit at the same paths as before, otherwise cwd links break.'
}

# ------------------------------------------------------------------ Scan ----

function Invoke-Scan {
    # Same heuristics as the project-level secret-scan hook. Reports location only,
    # never the matched value.
    $patterns = @{
        'assignment'  = '(password|passwd|pwd|secret|token|api[_-]?key|apikey|access[_-]?key)\s*[:=]\s*[''"][^''"]{3,}[''"]'
        'known-token' = '(?:AKIA|ASIA|ghp_|glpat-|xox[baprs]-)[A-Za-z0-9_-]{16,}'
        'url-creds'   = '://[^/\s:@"]+:[^/\s:@"]+@'
        'private-key' = '-----BEGIN [A-Z ]*PRIVATE KEY-----'
    }
    $targets = Get-ChildItem $Root -File -Recurse |
        Where-Object { $_.FullName -notmatch '\\\.git\\' -and $_.Name -ne 'backup.ps1' }

    Write-Host ("Scanning {0} files ({1} MB) for probable secrets" -f `
        $targets.Count, [math]::Round(($targets | Measure-Object Length -Sum).Sum / 1MB, 1))

    $hits = 0
    foreach ($name in $patterns.Keys) {
        $found = $targets | Select-String -Pattern $patterns[$name] -AllMatches -ErrorAction SilentlyContinue
        foreach ($f in $found) {
            $hits++
            if ($hits -le 60) {
                Write-Host ("  [{0}] {1}:{2}" -f $name, `
                    $f.Path.Substring($Root.Length).TrimStart('\'), $f.LineNumber)
            }
        }
    }
    if ($hits -eq 0) {
        Write-Host 'Clean: no probable secrets found.'
    } else {
        Write-Host ("{0} hit(s). Review each before pushing to a remote." -f $hits)
        if ($hits -gt 60) { Write-Host '(output truncated at 60)' }
    }
    return $hits
}

switch ($Mode) {
    'Backup' { Invoke-Backup }
    'Restore' { Invoke-Restore }
    'Scan' { Invoke-Scan | Out-Null }
}
