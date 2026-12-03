param(
    [string]$Projet = (Get-Location).Path,
    [switch]$Sql
)

$ErrorActionPreference = "Stop"
$ProjectDir = (Resolve-Path $Projet).Path
$MonitorDir = Join-Path $HOME "tools\Claude-Code-Agent-Monitor"
$Shell = if (Get-Command pwsh -ErrorAction SilentlyContinue) { "pwsh" } else { "powershell" }

if (-not (Get-Command wt.exe -ErrorAction SilentlyContinue)) {
    Write-Warning "Windows Terminal (wt.exe) introuvable : lancement simple de Claude Code."
    Set-Location $ProjectDir
    claude
    exit 0
}

$MonitorCmd = if (Test-Path $MonitorDir) {
    "Set-Location '$MonitorDir'; npm run dev"
} else {
    "Write-Host 'Agent-Monitor absent de $MonitorDir : repli sur ccusage' -ForegroundColor Yellow; npx ccusage@latest blocks --live"
}
$GitCmd = "if (Get-Command lazygit -ErrorAction SilentlyContinue) { lazygit } else { Write-Host 'lazygit absent : winget install --id JesseDuffield.lazygit -e' -ForegroundColor Yellow }"
$RightTool = if ($Sql) { "harlequin" } else { "yazi" }
$RightHint = if ($Sql) { "uv tool install harlequin" } else { "winget install --id sxyazi.yazi -e" }
$RightCmd = "if (Get-Command $RightTool -ErrorAction SilentlyContinue) { $RightTool } else { Write-Host '$RightTool absent : $RightHint' -ForegroundColor Yellow }"

Start-Process wt.exe -ArgumentList @(
    "-d", $ProjectDir,
    "new-tab", "--title", "Claude Cockpit",
    $Shell, "-NoExit", "-Command", "claude",
    ";", "split-pane", "-V", "-s", "0.42", "-d", $ProjectDir,
    $Shell, "-NoExit", "-Command", "claude-monitor",
    ";", "split-pane", "-H", "-s", "0.50", "-d", $ProjectDir,
    $Shell, "-NoExit", "-Command", $MonitorCmd,
    ";", "new-tab", "--title", "Dev Tools", "-d", $ProjectDir,
    $Shell, "-NoExit", "-Command", $GitCmd,
    ";", "split-pane", "-V", "-s", "0.50", "-d", $ProjectDir,
    $Shell, "-NoExit", "-Command", $RightCmd,
    ";", "focus-tab", "-t", "0"
)
