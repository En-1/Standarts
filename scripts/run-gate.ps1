# Wrapper гейт-рецептов: устойчивость к сетевым сбоям + чистый список чатов.
# Решение владельца 2026-10-22 (корректировки C+D аудита Ф006).
# Запуск: powershell -File scripts\run-gate.ps1 -Gate verify [-Feature specs/NNN-...] [-Tries 3]
#   Gate: verify | review
#   Feature: каталог фичи (specs/NNN-*), пусто = взять из .specify/feature.json
# Сессия создаётся с cwd <repo>\tmp\util (группа служебных чатов Desktop);
# сами рецепты работают от корня репо (git rev-parse --show-toplevel).
param(
    [Parameter(Mandatory = $true)][ValidateSet('verify', 'review')][string]$Gate,
    [string]$Feature = '',
    [int]$Tries = 3
)
$ErrorActionPreference = 'Stop'
$root = (git -C $PSScriptRoot rev-parse --show-toplevel).Trim()
$cwd = Join-Path $root 'tmp\util'
New-Item -ItemType Directory -Force $cwd | Out-Null
$recipe = "speckit-$Gate"
$prompt = "Выполни гейт $Gate по инструкциям для текущих изменений проекта."
Push-Location $cwd
try {
    for ($i = 1; $i -le $Tries; $i++) {
        Write-Host "[run-gate] attempt $i/$Tries recipe=$recipe cwd=$cwd feature='$Feature'"
        $gooseArgs = @('run', '--recipe', $recipe)
        if ($Feature) { $gooseArgs += @('--params', "feature_directory=$Feature") }
        $gooseArgs += $prompt
        & goose.exe @gooseArgs
        if ($LASTEXITCODE -eq 0) { Write-Host "[run-gate] OK (exit 0)"; exit 0 }
        Write-Host "[run-gate] attempt $i failed (exit $LASTEXITCODE)"
        if ($i -lt $Tries) { Start-Sleep -Seconds 30 }
    }
    exit $LASTEXITCODE
}
finally { Pop-Location }
