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
    [string]$DiffRange = '',
    [int]$Tries = 3
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path   # без git: кириллица пути не проходит ANSI-границу exe из PS5
$cwd = Join-Path $root 'tmp\util'
New-Item -ItemType Directory -Force $cwd | Out-Null
$recipe = "speckit-$Gate"
# 2026-10-23 (канон-в-бою): goose CLI при запуске из PS5 получает аргументы в ANSI —
# кириллица в пути репо («План2027») ломает и полный путь рецепта; рецепты
# синхронизируются в глобальный латинский каталог поиска ~/.agents/recipes.
$globalRecipes = Join-Path $env:USERPROFILE '.agents\recipes'
New-Item -ItemType Directory -Force $globalRecipes | Out-Null
Copy-Item (Join-Path $root ('.goose\recipes\' + $recipe + '.yaml')) `
          (Join-Path $globalRecipes ($recipe + '.yaml')) -Force
Push-Location $cwd
try {
    for ($i = 1; $i -le $Tries; $i++) {
        Write-Host "[run-gate] attempt $i/$Tries recipe=$recipe cwd=$cwd feature='$Feature'"
        $gooseArgs = @('run', '--recipe', $recipe)
        if ($Feature) { $gooseArgs += @('--params', "feature_directory=$Feature") }
        if ($DiffRange) { $gooseArgs += @('--params', "diff_range=$DiffRange") }
        # prompt не передаётся: у рецепта свой prompt в YAML; goose CLI: --recipe несовместим с --text
        & goose.exe @gooseArgs
        if ($LASTEXITCODE -eq 0) { Write-Host "[run-gate] OK (exit 0)"; exit 0 }
        Write-Host "[run-gate] attempt $i failed (exit $LASTEXITCODE)"
        if ($i -lt $Tries) { Start-Sleep -Seconds 30 }
    }
    exit $LASTEXITCODE
}
finally { Pop-Location }
