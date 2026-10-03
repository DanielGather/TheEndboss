# Fuehrt alle GUT-Tests headless aus.
# Schlaegt auch fehl, wenn ein Skript nicht laedt (Parse-Error): GUT zaehlt ein
# solches Test-Skript sonst gar nicht und meldet trotzdem "All tests passed".
# Godot-Binary: Umgebungsvariable GODOT_BIN, sonst `godot` aus dem PATH.
$projectRoot = Split-Path $PSScriptRoot -Parent
Set-Location $projectRoot
$godot = if ($env:GODOT_BIN) { $env:GODOT_BIN } else { "godot" }
$log = Join-Path ([IO.Path]::GetTempPath()) "theendboss_gut_output.txt"

# Neue class_name-Dateien muessen erst im Projekt registriert werden.
cmd /c "`"$godot`" --headless --path . --import > NUL 2>&1"
cmd /c "`"$godot`" --headless --path . -s addons/gut/gut_cmdln.gd > `"$log`" 2>&1"
$gutExitCode = $LASTEXITCODE

Get-Content $log
$loadErrors = Select-String -Path $log -Pattern "SCRIPT ERROR|Parse Error|Failed to load script"
if ($loadErrors) {
    Write-Host "`nFEHLER: Skripte konnten nicht geladen werden (Tests nicht vollstaendig ausgefuehrt)." -ForegroundColor Red
    exit 2
}
exit $gutExitCode
