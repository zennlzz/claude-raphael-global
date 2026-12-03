param(
    [Parameter(Mandatory = $true)][ValidatePattern('^[a-z0-9][a-z0-9._-]*$')][string]$Nom,
    [ValidateSet("python-app", "web-fullstack", "data-ml", "blank")][string]$Archetype = "python-app"
)

$ErrorActionPreference = "Stop"
$Repo = Split-Path -Parent $PSScriptRoot
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

$Preset = switch ($Archetype) {
    "python-app"    { "project-base" }
    "web-fullstack" { "project-web" }
    "data-ml"       { "project-data" }
    "blank"         { "project-base" }
}

if (Test-Path $Nom) { throw "Le dossier $Nom existe déjà : abandon pour ne rien écraser." }
New-Item -ItemType Directory -Path $Nom | Out-Null
Set-Location $Nom
$ProjectDir = (Get-Location).Path.Replace('\', '/')

Copy-Item -Path "$Repo\templates\common\*" -Destination . -Recurse -Force
Copy-Item -Path "$Repo\templates\$Archetype\*" -Destination . -Recurse -Force

Get-ChildItem -Recurse -File -Force | ForEach-Object {
    $text = [System.IO.File]::ReadAllText($_.FullName)
    if ($text.Contains("__PROJECT_NAME__") -or $text.Contains("__PROJECT_DIR__")) {
        $text = $text.Replace("__PROJECT_NAME__", $Nom).Replace("__PROJECT_DIR__", $ProjectDir)
        [System.IO.File]::WriteAllText($_.FullName, $text, $Utf8NoBom)
    }
}

# .mcp.json : sous Windows, npx devient « cmd /c npx » (les presets génériques restent intacts)
$mcp = [System.IO.File]::ReadAllText("$Repo\mcp\$Preset.mcp.json").Replace("__PROJECT_DIR__", $ProjectDir)
if ($env:OS -eq "Windows_NT") {
    $obj = $mcp | ConvertFrom-Json
    foreach ($server in $obj.mcpServers.PSObject.Properties) {
        if ($server.Value.command -eq "npx") {
            $server.Value.command = "cmd"
            $server.Value.args = @("/c", "npx") + @($server.Value.args)
        }
    }
    $mcp = $obj | ConvertTo-Json -Depth 10
}
[System.IO.File]::WriteAllText((Join-Path (Get-Location) ".mcp.json"), $mcp, $Utf8NoBom)

git init -q

switch ($Archetype) {
    { $_ -in "python-app", "data-ml" } {
        uv sync
        uv run pre-commit --version *> $null
        if ($LASTEXITCODE -eq 0) { uv run pre-commit install }
    }
    "web-fullstack" {
        if (Get-Command pnpm -ErrorAction SilentlyContinue) { pnpm install } else { npm install }
        if (Get-Command pre-commit -ErrorAction SilentlyContinue) { pre-commit install }
        else { Write-Host "pre-commit absent : le hook gitleaks n'est pas installé." }
    }
    "blank" {
        if (Get-Command pre-commit -ErrorAction SilentlyContinue) { pre-commit install }
        else { Write-Host "pre-commit absent : le hook gitleaks n'est pas installé." }
    }
}

Write-Host "Projet '$Nom' prêt (archétype : $Archetype, preset MCP : $Preset)." -ForegroundColor Green
