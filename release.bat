@echo off
REM Exportiert TheEndboss (Release) und laedt den Build per butler zu itch.io hoch.
REM Die Version kommt aus neues-spiel\project.godot (Projekteinstellungen, Application, Config, Version).
REM Alle Ausgaben landen zusaetzlich in release.log.
setlocal
cd /d "%~dp0"
set "CHECK_VERSION="
for /f "tokens=2 delims==" %%A in ('findstr /b "config/version=" "neues-spiel\project.godot"') do set "CHECK_VERSION=%%~A"
findstr /b /l /c:"## %CHECK_VERSION% " "neues-spiel\CHANGELOG.md" >nul 2>&1
if errorlevel 1 (
	echo WARNUNG: In neues-spiel\CHANGELOG.md fehlt ein Eintrag fuer Version %CHECK_VERSION%.
	choice /m "Trotzdem hochladen"
	if errorlevel 2 exit /b 1
)
call :main > release.log 2>&1
set "RESULT=%errorlevel%"
type release.log
echo.
if "%RESULT%"=="0" (echo FERTIG.) else (echo FEHLER - Details siehe release.log)
pause
exit /b %RESULT%

:main
set "GODOT=%GODOT_BIN%"
if "%GODOT%"=="" if exist "C:\Godot\Godot_v4.7.2-stable_win64_console.exe" set "GODOT=C:\Godot\Godot_v4.7.2-stable_win64_console.exe"
if "%GODOT%"=="" if exist "C:\Godot\Godot_v4.7.2-stable_win64.exe" set "GODOT=C:\Godot\Godot_v4.7.2-stable_win64.exe"
if "%GODOT%"=="" set "GODOT=godot"
echo Godot:  %GODOT%

set "VERSION="
for /f "tokens=2 delims==" %%A in ('findstr /b "config/version=" "neues-spiel\project.godot"') do set "VERSION=%%~A"
if "%VERSION%"=="" (
	echo Keine Version in project.godot gefunden.
	exit /b 1
)
echo Version: %VERSION%

where butler
if errorlevel 1 (
	echo butler wurde nicht gefunden. PATH pruefen oder Explorer/PC neu starten.
	exit /b 1
)

if not exist "build\windows" mkdir "build\windows"
echo Exportiere ...
call "%GODOT%" --headless --path "neues-spiel" --export-release "Windows Desktop" "%~dp0build\windows\TheEndboss.exe"
if errorlevel 1 (
	echo Export fehlgeschlagen.
	exit /b 1
)

echo Lade hoch ...
call butler push "build\windows" liroga/theendboss:windows --userversion "%VERSION%"
if errorlevel 1 (
	echo Upload fehlgeschlagen.
	exit /b 1
)
echo Version %VERSION% hochgeladen.
exit /b 0
