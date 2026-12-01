param(
    [Parameter(Mandatory=$true)][string]$Nom,
    [ValidateSet("data-excel", "forecast", "app-streamlit")][string]$Escouade = "data-excel"
)

$ErrorActionPreference = "Stop"
$GlobalRepo = Split-Path -Parent $PSScriptRoot
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false

New-Item -ItemType Directory -Path $Nom -Force | Out-Null
Set-Location $Nom

$Pyproject = (Get-Content "$GlobalRepo\templates\$Escouade\pyproject.toml" -Raw) -replace 'projet-[a-z-]+', $Nom
[System.IO.File]::WriteAllText((Join-Path (Get-Location) "pyproject.toml"), $Pyproject, $Utf8NoBom)

$McpSource = if ($Escouade -eq "data-excel") { "$GlobalRepo\mcp\project-excel.mcp.json" } else { "$GlobalRepo\mcp\project-github.mcp.json" }
Copy-Item $McpSource ".\.mcp.json"

New-Item -ItemType Directory -Path "src", "tests", "data" -Force | Out-Null
[System.IO.File]::WriteAllText((Join-Path (Get-Location) "src\__init__.py"), "", $Utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path (Get-Location) "README.md"), "# $Nom`n", $Utf8NoBom)
[System.IO.File]::WriteAllText((Join-Path (Get-Location) ".gitignore"), "data/`n.venv/`n__pycache__/`n*.xlsx`n!templates/*.xlsx`n.code-review-graph/`n", $Utf8NoBom)

git init -q
uv sync
if (Get-Command code-review-graph -ErrorAction SilentlyContinue) {
    code-review-graph install
}
Write-Host "Projet '$Nom' prêt (escouade : $Escouade)." -ForegroundColor Green
