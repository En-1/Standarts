# setup-mcp-endpoints.ps1 — первичная настройка адресов MCP на машине разработчика.
#
# Создаёт %USERPROFILE%\.archi-vibe\mcp-endpoints.env, ограничивает доступ ACL.
# Файл — единая точка правды для адресов GitLab MCP и Service Catalog MCP.
# Подробности — docs/process/mcp-endpoints.md.
#
# Использование:
#   pwsh scripts\setup-mcp-endpoints.ps1
#   pwsh scripts\setup-mcp-endpoints.ps1 -Gitlab URL -Catalog URL
#   pwsh scripts\setup-mcp-endpoints.ps1 -Gitlab URL -Catalog URL -Force

[CmdletBinding()]
param(
    [string]$Gitlab,
    [string]$Catalog,
    [string]$GitlabHealth,
    [string]$CatalogHealth,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Read-UrlOrDefault {
    param([string]$Label, [string]$Default)
    if ($Host.UI.RawUI -and -not [Console]::IsInputRedirected) {
        $prompt = if ($Default) { "$Label [$Default]" } else { $Label }
        $val = Read-Host -Prompt $prompt
        if ([string]::IsNullOrWhiteSpace($val)) { return $Default }
        return $val
    }
    return $Default
}

if (-not $Gitlab) {
    $Gitlab = Read-UrlOrDefault 'URL GitLab MCP' 'http://mcp.<company>.local:8990/mcp'
}
if (-not $Catalog) {
    $Catalog = Read-UrlOrDefault 'URL Service Catalog MCP' 'http://mcp.<company>.local:8991/mcp'
}
if (-not $GitlabHealth) {
    $GitlabHealth = ($Gitlab -replace '/mcp$', '') + '/healthz'
}
if (-not $CatalogHealth) {
    $CatalogHealth = ($Catalog -replace '/mcp$', '') + '/healthz'
}

$destDir  = Join-Path $env:USERPROFILE '.archi-vibe'
$destFile = Join-Path $destDir 'mcp-endpoints.env'

if ((Test-Path $destFile) -and -not $Force) {
    $ans = Read-Host -Prompt "$destFile уже существует. Перезаписать? [y/N]"
    if ($ans -notmatch '^(y|Y|yes|YES)$') {
        Write-Host 'Отменено.'
        exit 0
    }
}

if (-not (Test-Path $destDir)) {
    New-Item -ItemType Directory -Path $destDir | Out-Null
}

$content = @"
# %USERPROFILE%\.archi-vibe\mcp-endpoints.env — адреса MCP-стека для этого пользователя.
# Сгенерировано scripts\setup-mcp-endpoints.ps1.
# Подробности — docs/process/mcp-endpoints.md.

export MCP_GITLAB_URL="$Gitlab"
export MCP_CATALOG_URL="$Catalog"
export MCP_GITLAB_HEALTH_URL="$GitlabHealth"
export MCP_CATALOG_HEALTH_URL="$CatalogHealth"
"@

$content | Out-File -FilePath $destFile -Encoding utf8 -NoNewline

# Ограничить ACL только текущему пользователю
try {
    $acl = Get-Acl $destFile
    $acl.SetAccessRuleProtection($true, $false)
    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
        [System.Security.Principal.WindowsIdentity]::GetCurrent().Name,
        'FullControl', 'Allow'
    )
    $acl.AddAccessRule($rule)
    Set-Acl -Path $destFile -AclObject $acl
} catch {
    Write-Warning "Не удалось задать ACL: $_"
}

Write-Host ""
Write-Host "Записано в $destFile :"
Write-Host "  MCP_GITLAB_URL=$Gitlab"
Write-Host "  MCP_CATALOG_URL=$Catalog"
Write-Host ""
Write-Host "Чтобы значения применились в текущей сессии PowerShell:"
Write-Host "  Get-Content '$destFile' | ForEach-Object {"
Write-Host "      if ($_ -match '^\s*export\s+([^=]+)=`"([^`"]*)`"') {"
Write-Host "          [Environment]::SetEnvironmentVariable($matches[1], $matches[2], 'Process')"
Write-Host "      }"
Write-Host "  }"
Write-Host ""
Write-Host "Чтобы сделать постоянно (User-level):"
Write-Host "  [Environment]::SetEnvironmentVariable('MCP_GITLAB_URL', '$Gitlab', 'User')"
Write-Host "  [Environment]::SetEnvironmentVariable('MCP_CATALOG_URL', '$Catalog', 'User')"
Write-Host ""
Write-Host "Проверка доступности MCP:"
Write-Host "  curl.exe -s -o NUL -w '%{http_code}' '$GitlabHealth'"
