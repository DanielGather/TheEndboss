# Prueft den gesamten Code: gdformat, gdlint, danach die Tests.
# Bricht beim ersten Fehler mit Exit-Code != 0 ab.
$projectRoot = Split-Path $PSScriptRoot -Parent
Set-Location $projectRoot

foreach ($tool in "gdformat", "gdlint") {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        Write-Host "FEHLER: $tool nicht gefunden (pip install gdtoolkit)." -ForegroundColor Red
        exit 3
    }
}

Write-Host "== gdformat --check src tests tools =="
gdformat --check src tests tools
if ($LASTEXITCODE -ne 0) {
    Write-Host "`nFEHLER: gdformat meldet Abweichungen (Abhilfe: powershell -File tools/format.ps1)." -ForegroundColor Red
    exit 1
}

Write-Host "`n== gdlint src tests tools =="
gdlint src tests tools
if ($LASTEXITCODE -ne 0) {
    Write-Host "`nFEHLER: gdlint meldet Verstoesse." -ForegroundColor Red
    exit 1
}

Write-Host "`n== run_tests.ps1 =="
& (Join-Path $PSScriptRoot "run_tests.ps1")
$testExitCode = $LASTEXITCODE
if ($testExitCode -ne 0) {
    Write-Host "`nFEHLER: Tests fehlgeschlagen (Exit-Code $testExitCode)." -ForegroundColor Red
    exit $testExitCode
}

Write-Host "`nOK: gdformat, gdlint und Tests sind gruen." -ForegroundColor Green
exit 0
