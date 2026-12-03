#Requires -Version 7.0
<#
.SYNOPSIS
Poste hôte Windows : -Doctor (défaut, lecture seule) ou -Install. Option : -WithMonitor.
Fermer Claude Code avant -Install : il réécrit ~/.claude.json.
#>
param(
    [switch]$Doctor,
    [switch]$Install,
    [switch]$WithMonitor
)

$ErrorActionPreference = "Stop"
$Repo = Split-Path -Parent $PSScriptRoot
$ClaudeDir = if ($env:CLAUDE_HOME) { $env:CLAUDE_HOME } else { Join-Path $HOME ".claude" }
$ClaudeJson = if ($env:CLAUDE_JSON) { $env:CLAUDE_JSON } else { Join-Path $HOME ".claude.json" }
$ConfigPath = Join-Path $Repo "config\core.json"
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
$Ts = Get-Date -Format "yyyyMMdd-HHmmss"
$script:Ok = 0
$script:Ko = 0
$script:Opt = 0

function Write-Ok($m) { Write-Host "  OK    $m"; $script:Ok++ }
function Write-Ko($m, $fix) { Write-Host "  ECHEC $m -> $fix" -ForegroundColor Red; $script:Ko++ }
function Write-Opt($m) { Write-Host "  -     $m (optionnel, absent)"; $script:Opt++ }
function Test-Cmd($n) { [bool](Get-Command $n -ErrorAction SilentlyContinue) }
function Read-Json($p) {
    if (Test-Path $p) { Get-Content $p -Raw -Encoding UTF8 | ConvertFrom-Json -AsHashtable } else { @{} }
}
function Write-Json($p, $o) {
    [System.IO.File]::WriteAllText($p, (($o | ConvertTo-Json -Depth 20) + "`n"), $Utf8NoBom)
}
function Backup-File($p) { if (Test-Path $p) { Copy-Item $p "$p.$Ts.bak" -Force } }

$Config = Read-Json $ConfigPath

function Install-Tools {
    if (-not (Test-Cmd uv)) { throw "uv absent : winget install --id astral-sh.uv -e" }
    foreach ($spec in $Config.uvTools) {
        Write-Host "uv tool install $spec"
        uv tool install @($spec -split ' ')
    }
    if (Test-Cmd npm) {
        foreach ($pkg in $Config.npmGlobal) { Write-Host "npm install -g $pkg"; npm install -g $pkg }
    } else {
        Write-Host "npm absent : installer Node.js (ccusage et gemini-cli ignorés)."
    }
    if (Test-Cmd winget) {
        foreach ($id in "JesseDuffield.lazygit", "sxyazi.yazi", "Gitleaks.Gitleaks") { winget install --id $id -e }
    } else {
        Write-Host "winget absent : installer à la main lazygit, yazi, gitleaks."
    }
    Write-Host "claude-squad, tmux et zellij : réservés à WSL, Linux et macOS (noter la commande WSL, ne pas échouer)."
}

function Sync-Config {
    New-Item -ItemType Directory -Force -Path $ClaudeDir | Out-Null
    $settingsPath = Join-Path $ClaudeDir "settings.json"
    foreach ($f in (Join-Path $ClaudeDir "CLAUDE.md"), $ClaudeJson, $settingsPath) { Backup-File $f }
    # Sous Windows, copie (un lien symbolique demande des droits) : relancer -Install après chaque git pull.
    Copy-Item (Join-Path $Repo "CLAUDE.md") (Join-Path $ClaudeDir "CLAUDE.md") -Force
    $skillsDest = Join-Path $ClaudeDir "skills"
    if (Test-Path $skillsDest) { Copy-Item $skillsDest "$skillsDest.$Ts.bak" -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $skillsDest | Out-Null
    Copy-Item (Join-Path $Repo "skills\*") $skillsDest -Recurse -Force

    $s = Read-Json $settingsPath
    if (-not $s.ContainsKey("extraKnownMarketplaces")) { $s["extraKnownMarketplaces"] = @{} }
    if (-not $s.ContainsKey("enabledPlugins")) { $s["enabledPlugins"] = @{} }
    foreach ($m in $Config.marketplaces.GetEnumerator()) {
        if (-not $s.extraKnownMarketplaces.ContainsKey($m.Key)) {
            $s.extraKnownMarketplaces[$m.Key] = @{ source = @{ source = "github"; repo = $m.Value } }
        }
    }
    foreach ($p in $Config.enabledPlugins) {
        if (-not $s.enabledPlugins.ContainsKey($p)) { $s.enabledPlugins[$p] = $true }
    }
    foreach ($p in $Config.removePlugins) { $s.enabledPlugins.Remove($p) | Out-Null }
    foreach ($suffix in $Config.removePluginSuffixes) {
        foreach ($k in @($s.enabledPlugins.Keys | Where-Object { $_ -like "*$suffix" })) { $s.enabledPlugins.Remove($k) | Out-Null }
    }
    foreach ($m in $Config.removeMarketplaces) { $s.extraKnownMarketplaces.Remove($m) | Out-Null }
    Write-Json $settingsPath $s

    $j = Read-Json $ClaudeJson
    if (-not $j.ContainsKey("mcpServers")) { $j["mcpServers"] = @{} }
    $global = Read-Json (Join-Path $Repo "mcp\global.mcp.json")
    foreach ($srv in $global.mcpServers.GetEnumerator()) {
        if (-not $j.mcpServers.ContainsKey($srv.Key)) {
            $def = $srv.Value
            if ($def.command -eq "npx") { $def = @{ command = "cmd"; args = @("/c", "npx") + @($def.args) } }
            $j.mcpServers[$srv.Key] = $def
        }
    }
    Write-Json $ClaudeJson $j
}

function Install-Monitor {
    $dir = Join-Path $HOME "tools\Claude-Code-Agent-Monitor"
    if (Test-Path $dir) { Write-Host "Agent-Monitor déjà présent : $dir"; return }
    if (Test-Cmd node) {
        New-Item -ItemType Directory -Force -Path (Join-Path $HOME "tools") | Out-Null
        git clone https://github.com/hoangsonww/Claude-Code-Agent-Monitor.git $dir
        Push-Location $dir; npm run setup; Pop-Location
    } else {
        Write-Host "Agent-Monitor ignoré : Node 22.22 ou plus requis."
    }
}

function Invoke-Doctor {
    Write-Host "== Outils requis"
    foreach ($t in "git", "uv", "node", "npm", "claude") {
        if (Test-Cmd $t) { Write-Ok $t } else { Write-Ko $t "à installer" }
    }
    Write-Host "== Outils du socle"
    foreach ($t in "markitdown", "specify", "claude-monitor", "code-review-graph", "serena", "harlequin", "ccusage", "gemini") {
        if (Test-Cmd $t) { Write-Ok $t } else { Write-Ko $t "pwsh scripts/bootstrap-host.ps1 -Install" }
    }
    Write-Host "== Confort (optionnel)"
    foreach ($t in "gh", "lazygit", "yazi", "gitleaks") {
        if (Test-Cmd $t) { Write-Ok $t } else { Write-Opt $t }
    }
    Write-Host "== Configuration ($ClaudeDir)"
    $s = Read-Json (Join-Path $ClaudeDir "settings.json")
    $enabled = if ($s.ContainsKey("enabledPlugins")) { $s.enabledPlugins } else { @{} }
    foreach ($p in $Config.enabledPlugins) {
        if ($enabled.ContainsKey($p) -and $enabled[$p]) { Write-Ok "plugin $p" } else { Write-Ko "plugin $p non activé" "-Install" }
    }
    foreach ($p in $Config.removePlugins) { if ($enabled.ContainsKey($p)) { Write-Ko "plugin à retirer : $p" "-Install" } }
    $j = Read-Json $ClaudeJson
    if ($j.ContainsKey("mcpServers") -and $j.mcpServers.ContainsKey("context7")) { Write-Ok "MCP context7" } else { Write-Ko "MCP context7" "-Install" }
    Write-Host "== Dépôt"
    $py = if (Test-Cmd python) { "python" } elseif (Test-Cmd py) { "py" } else { $null }
    if ($py) {
        & $py (Join-Path $Repo "scripts\validate.py") *> $null
        if ($LASTEXITCODE -eq 0) { Write-Ok "validate.py" } else { Write-Ko "validate.py" "$py scripts\validate.py" }
    } else {
        Write-Ko "python" "requis pour validate.py"
    }
    if (Test-Cmd gitleaks) {
        gitleaks dir $Repo *> $null
        if ($LASTEXITCODE -eq 0) { Write-Ok "gitleaks dir" } else { Write-Ko "gitleaks dir" "fuite possible : gitleaks dir $Repo" }
        gitleaks git $Repo *> $null
        if ($LASTEXITCODE -eq 0) { Write-Ok "gitleaks git (historique)" } else { Write-Ko "gitleaks git" "fuite possible : gitleaks git $Repo" }
    } else {
        Write-Ko "gitleaks" "scan de secrets impossible : winget install --id Gitleaks.Gitleaks -e"
    }
    Write-Host ""
    Write-Host "Résultat : $($script:Ok) OK, $($script:Ko) ECHEC, $($script:Opt) optionnels absents"
    if ($script:Ko -gt 0) { exit 1 }
}

if ($Install) {
    Install-Tools
    Sync-Config
    if ($WithMonitor) { Install-Monitor }
    Write-Host "== Auto-diagnostic final"
}
Invoke-Doctor
