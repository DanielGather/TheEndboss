# Formatiert den Code (src, tests, tools) mit gdformat und stellt danach LF-Zeilenenden her.
# Unter Windows schreibt gdformat CRLF; das Repository ist ueberall LF (.gitattributes,
# .editorconfig). Danach sind alle .gd-Dateien LF, UTF-8 ohne BOM, ohne Inhaltsaenderung.
# Set-Content in Windows PowerShell 5.1 schreibt ein BOM, an dem gdlint scheitert; deshalb
# wird hier mit [IO.File]::WriteAllText und einer BOM-freien UTF8Encoding geschrieben.
$projectRoot = Split-Path $PSScriptRoot -Parent
Set-Location $projectRoot

if (-not (Get-Command "gdformat" -ErrorAction SilentlyContinue)) {
    Write-Host "FEHLER: gdformat nicht gefunden (pip install gdtoolkit)." -ForegroundColor Red
    exit 3
}

Write-Host "== gdformat src tests tools =="
gdformat src tests tools
if ($LASTEXITCODE -ne 0) {
    Write-Host "`nFEHLER: gdformat ist fehlgeschlagen." -ForegroundColor Red
    exit 1
}

Write-Host "`n== Zeilenenden auf LF =="
$utf8WithoutBom = New-Object Text.UTF8Encoding($false)
$convertedCount = 0
foreach ($script in Get-ChildItem -Path "src", "tests", "tools" -Recurse -Filter "*.gd") {
    $oldBytes = [IO.File]::ReadAllBytes($script.FullName)
    $hasBom = $oldBytes.Length -ge 3 -and $oldBytes[0] -eq 0xEF -and $oldBytes[1] -eq 0xBB -and $oldBytes[2] -eq 0xBF
    $oldText = $utf8WithoutBom.GetString($oldBytes, $(if ($hasBom) { 3 } else { 0 }), $oldBytes.Length - $(if ($hasBom) { 3 } else { 0 }))
    $newText = $oldText -replace "`r`n", "`n"
    if ($hasBom -or $newText -ne $oldText) {
        [IO.File]::WriteAllText($script.FullName, $newText, $utf8WithoutBom)
        $convertedCount++
    }
}
Write-Host "$convertedCount Datei(en) umgewandelt."
exit 0
