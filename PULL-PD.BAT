@echo off
setlocal EnableExtensions
title SERKAL - GitHub holen und serkal.de aktualisieren

set "ROOT=%~dp0"
if "%ROOT:~-1%"=="\" set "ROOT=%ROOT:~0,-1%"
set "UPLOAD_ROOT=%ROOT%\up"
set "INSTALLER=%UPLOAD_ROOT%\dl\serkal-desktop.exe"
set "CHECKSUM=%UPLOAD_ROOT%\dl\serkal-desktop.sha256"
set "ANDROID=%UPLOAD_ROOT%\dl\serkal-android.apk"
set "ANDROID_CHECKSUM=%UPLOAD_ROOT%\dl\serkal-android.sha256"
set "DOWNLOAD_DE=%UPLOAD_ROOT%\serkal-installieren.html"
set "DOWNLOAD_EN=%UPLOAD_ROOT%\install-serkal.html"
set "WINSCP_EXE=%ProgramFiles(x86)%\WinSCP\WinSCP.com"
set "REMOTE_DIR=/serkal.de/"
set "WINSCP_SCRIPT=%TEMP%\serkal_pull_upload.txt"
set "WINSCP_LOG=%TEMP%\serkal_pull_upload.log"

rem Diese Werte dienen nur dazu, die bereits in WinSCP gespeicherte Sitzung zu finden.
set "WINSCP_HOST=w0223f39.kasserver.com"
set "WINSCP_USER=w0223f39"
set "WINSCP_SESSION="

cls
echo.
echo ============================================================
echo   SERKAL - GitHub ^> lokal ^> serkal.de
echo ============================================================
echo.

if not exist "%ROOT%\.git" goto NO_GIT
if not exist "%UPLOAD_ROOT%" goto NO_UP
if not exist "%WINSCP_EXE%" goto NO_WINSCP

cd /d "%ROOT%"
if errorlevel 1 goto CD_ERROR

rem Die freigegebenen lokalen EXE-/APK-Artefakte duerfen bewusst neuer als GitHub sein.
rem Alle anderen lokalen, vorgemerkten oder nicht erfassten Dateien bleiben ein Abbruchgrund.
set "STATUS_FILE=%TEMP%\serkal_git_status.txt"
git status --porcelain --untracked-files=all -- . ":(exclude)up/dl/serkal-desktop.exe" ":(exclude)up/dl/serkal-desktop.sha256" ":(exclude)up/dl/serkal-android.apk" ":(exclude)up/dl/serkal-android.sha256" > "%STATUS_FILE%"
for %%F in ("%STATUS_FILE%") do if %%~zF GTR 0 goto LOCAL_CHANGES
del /q "%STATUS_FILE%" >nul 2>nul

echo [1/4] Schalte sicher auf main...
echo.
git switch main
if errorlevel 1 goto SWITCH_ERROR

echo.
echo [2/4] Hole aktuellen Stand und grosse Dateien von GitHub...
echo.
git pull --ff-only origin main
if errorlevel 1 goto PULL_ERROR

git lfs version >nul 2>nul
if errorlevel 1 goto NO_LFS

git lfs pull origin main
if errorlevel 1 goto LFS_ERROR

echo.
echo [3/4] Pruefe Windows-Installer, Android-APK und Downloadseiten...
echo.
if not exist "%INSTALLER%" goto NO_INSTALLER

for %%F in ("%INSTALLER%") do set "INSTALLER_SIZE=%%~zF"
if not defined INSTALLER_SIZE goto INSTALLER_INVALID
if %INSTALLER_SIZE% LSS 10000000 goto INSTALLER_INVALID
if not exist "%CHECKSUM%" goto NO_CHECKSUM

set "EXPECTED_SHA256="
for /f "usebackq tokens=1" %%H in ("%CHECKSUM%") do if not defined EXPECTED_SHA256 set "EXPECTED_SHA256=%%H"
if not defined EXPECTED_SHA256 goto CHECKSUM_INVALID

set "ACTUAL_SHA256="
for /f "usebackq delims=" %%H in (`powershell -NoProfile -Command "(Get-FileHash -Algorithm SHA256 -LiteralPath '%INSTALLER%').Hash.ToLowerInvariant()"`) do set "ACTUAL_SHA256=%%H"
if not defined ACTUAL_SHA256 goto CHECKSUM_INVALID
if /i not "%ACTUAL_SHA256%"=="%EXPECTED_SHA256%" goto CHECKSUM_MISMATCH
rem Nur den fuer die Website festgelegten Windows-Installer uebertragen.
set "WEBSITE_WINDOWS_SHA256="
for /f "usebackq tokens=1" %%H in ("%ROOT%\WINDOWS-RELEASE.sha256") do if not defined WEBSITE_WINDOWS_SHA256 set "WEBSITE_WINDOWS_SHA256=%%H"
if /i not "%ACTUAL_SHA256%"=="%WEBSITE_WINDOWS_SHA256%" goto WINDOWS_RELEASE_MISMATCH

if not exist "%ANDROID%" goto NO_ANDROID
for %%F in ("%ANDROID%") do set "ANDROID_SIZE=%%~zF"
if not defined ANDROID_SIZE goto ANDROID_INVALID
if %ANDROID_SIZE% LSS 1000000 goto ANDROID_INVALID
if not exist "%ANDROID_CHECKSUM%" goto NO_ANDROID_CHECKSUM

set "ANDROID_EXPECTED_SHA256="
for /f "usebackq tokens=1" %%H in ("%ANDROID_CHECKSUM%") do if not defined ANDROID_EXPECTED_SHA256 set "ANDROID_EXPECTED_SHA256=%%H"
if not defined ANDROID_EXPECTED_SHA256 goto ANDROID_CHECKSUM_INVALID

set "ANDROID_ACTUAL_SHA256="
for /f "usebackq delims=" %%H in (`powershell -NoProfile -Command "(Get-FileHash -Algorithm SHA256 -LiteralPath '%ANDROID%').Hash.ToLowerInvariant()"`) do set "ANDROID_ACTUAL_SHA256=%%H"
if not defined ANDROID_ACTUAL_SHA256 goto ANDROID_CHECKSUM_INVALID
if /i not "%ANDROID_ACTUAL_SHA256%"=="%ANDROID_EXPECTED_SHA256%" goto ANDROID_CHECKSUM_MISMATCH

if not exist "%DOWNLOAD_DE%" goto NO_DOWNLOAD_PAGE
if not exist "%DOWNLOAD_EN%" goto NO_DOWNLOAD_PAGE

findstr /C:"/dl/serkal-desktop.exe" "%DOWNLOAD_DE%" >nul
if errorlevel 1 goto DOWNLOAD_LINK_ERROR
findstr /C:"/dl/serkal-desktop.exe" "%DOWNLOAD_EN%" >nul
if errorlevel 1 goto DOWNLOAD_LINK_ERROR
findstr /C:"/dl/serkal-android.apk" "%DOWNLOAD_DE%" >nul
if errorlevel 1 goto DOWNLOAD_LINK_ERROR
findstr /C:"/dl/serkal-android.apk" "%DOWNLOAD_EN%" >nul
if errorlevel 1 goto DOWNLOAD_LINK_ERROR

echo Installer gefunden: "%INSTALLER%"
echo Groesse: %INSTALLER_SIZE% Bytes
echo SHA-256: %ACTUAL_SHA256%
echo Pruefsumme stimmt mit serkal-desktop.sha256 ueberein.
echo Android-APK gefunden: "%ANDROID%"
echo Groesse: %ANDROID_SIZE% Bytes
echo SHA-256: %ANDROID_ACTUAL_SHA256%
echo Pruefsumme stimmt mit serkal-android.sha256 ueberein.
echo Downloadseiten verweisen auf Windows-EXE und Android-APK.
echo.

echo [4/4] Suche gespeicherte WinSCP-Sitzung und synchronisiere UP...
echo Lokaler Website-Ordner: "%UPLOAD_ROOT%"
echo Zielordner auf dem Server: "%REMOTE_DIR%"
echo.

for /f "usebackq delims=" %%S in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$b='HKCU:\Software\Martin Prikryl\WinSCP 2\Sessions'; if(Test-Path $b){foreach($k in (Get-ChildItem $b)){try{$p=Get-ItemProperty $k.PSPath -ErrorAction Stop;if($p.HostName -eq '%WINSCP_HOST%' -and $p.UserName -eq '%WINSCP_USER%'){[Uri]::UnescapeDataString($k.PSChildName);break}}catch{}}}"`) do (
    if not defined WINSCP_SESSION set "WINSCP_SESSION=%%S"
)

if not defined WINSCP_SESSION goto NO_SAVED_SESSION

echo Gefundene WinSCP-Sitzung: "%WINSCP_SESSION%"
echo.

> "%WINSCP_SCRIPT%" echo open "%WINSCP_SESSION%"
>>"%WINSCP_SCRIPT%" echo option batch abort
>>"%WINSCP_SCRIPT%" echo option confirm off
>>"%WINSCP_SCRIPT%" echo lcd "%UPLOAD_ROOT%"
>>"%WINSCP_SCRIPT%" echo cd "%REMOTE_DIR%"
>>"%WINSCP_SCRIPT%" echo synchronize remote "." "."
rem Release-Kerndateien immer ausdruecklich ueberschreiben; Zeitstempel duerfen sie nicht auslassen.
>>"%WINSCP_SCRIPT%" echo put -transfer=binary ".htaccess" ".htaccess"
>>"%WINSCP_SCRIPT%" echo put -transfer=ascii "serkal-installieren.html" "serkal-installieren.html"
>>"%WINSCP_SCRIPT%" echo put -transfer=ascii "install-serkal.html" "install-serkal.html"
>>"%WINSCP_SCRIPT%" echo put -transfer=ascii "neu-in-1.2.html" "neu-in-1.2.html"
>>"%WINSCP_SCRIPT%" echo put -transfer=ascii "whats-new-1.2.html" "whats-new-1.2.html"
>>"%WINSCP_SCRIPT%" echo put -transfer=binary "dl\serkal-desktop.exe" "dl/serkal-desktop.exe"
>>"%WINSCP_SCRIPT%" echo put -transfer=binary "dl\serkal-desktop.sha256" "dl/serkal-desktop.sha256"
>>"%WINSCP_SCRIPT%" echo put -transfer=binary "dl\serkal-android.apk" "dl/serkal-android.apk"
>>"%WINSCP_SCRIPT%" echo put -transfer=binary "dl\serkal-android.sha256" "dl/serkal-android.sha256"
>>"%WINSCP_SCRIPT%" echo exit

"%WINSCP_EXE%" /script="%WINSCP_SCRIPT%" /log="%WINSCP_LOG%"
if errorlevel 1 goto UPLOAD_ERROR

del /q "%WINSCP_SCRIPT%" >nul 2>nul

echo.
echo ============================================================
echo   FERTIG
echo ============================================================
echo.
echo Website, Windows-Installer und Android-APK wurden auf serkal.de uebertragen.
echo.
goto SUCCESS

:NO_GIT
echo FEHLER: Git-Repository nicht gefunden:
echo "%ROOT%"
goto FAIL

:NO_UP
echo FEHLER: Website-Ordner nicht gefunden:
echo "%UPLOAD_ROOT%"
goto FAIL

:NO_WINSCP
echo FEHLER: WinSCP.com wurde nicht gefunden:
echo "%WINSCP_EXE%"
goto FAIL

:CD_ERROR
echo FEHLER: Wechsel in "%ROOT%" ist fehlgeschlagen.
goto FAIL

:LOCAL_CHANGES
echo FEHLER: Im Website-Repository liegen lokale Aenderungen ausserhalb
echo der ausdruecklich erlaubten Release-Dateien fuer Windows und Android.
echo Bitte erst klaeren, bevor etwas veroeffentlicht wird.
del /q "%STATUS_FILE%" >nul 2>nul
goto FAIL

:SWITCH_ERROR
echo FEHLER: Der Wechsel auf den Branch main ist fehlgeschlagen.
goto FAIL

:PULL_ERROR
echo FEHLER: GitHub konnte nicht sauber mit main aktualisiert werden.
goto FAIL

:NO_LFS
echo FEHLER: Git LFS ist auf diesem Rechner nicht installiert oder nicht erreichbar.
goto FAIL

:LFS_ERROR
echo FEHLER: Die grosse SerKal-EXE konnte nicht ueber Git LFS geladen werden.
goto FAIL

:NO_INSTALLER
echo FEHLER: Der freigegebene Installer fehlt:
echo "%INSTALLER%"
goto FAIL

:INSTALLER_INVALID
echo FEHLER: serkal-desktop.exe ist zu klein oder unvollstaendig.
echo Vermutlich wurde nur der Git-LFS-Zeiger statt der EXE geladen.
goto FAIL

:NO_CHECKSUM
echo FEHLER: Die festgeschriebene Pruefsumme fehlt:
echo "%CHECKSUM%"
goto FAIL

:CHECKSUM_INVALID
echo FEHLER: Die SHA-256-Pruefsumme ist ungueltig oder konnte nicht gelesen werden.
goto FAIL

:CHECKSUM_MISMATCH
echo FEHLER: serkal-desktop.exe stimmt nicht mit der festgeschriebenen Pruefsumme ueberein.
echo Erwartet: %EXPECTED_SHA256%
echo Vorhanden: %ACTUAL_SHA256%
echo Es wurde nichts auf serkal.de hochgeladen.
goto FAIL

:WINDOWS_RELEASE_MISMATCH
echo FEHLER: Die lokale Windows-EXE entspricht nicht der freigegebenen Website-Version.
echo Erwartet: %WEBSITE_WINDOWS_SHA256%
echo Vorhanden: %ACTUAL_SHA256%
goto FAIL

:NO_ANDROID
echo FEHLER: Die freigegebene Android-APK fehlt:
echo "%ANDROID%"
goto FAIL

:ANDROID_INVALID
echo FEHLER: serkal-android.apk ist zu klein oder unvollstaendig.
goto FAIL

:NO_ANDROID_CHECKSUM
echo FEHLER: Die Android-Pruefsumme fehlt:
echo "%ANDROID_CHECKSUM%"
goto FAIL

:ANDROID_CHECKSUM_INVALID
echo FEHLER: Die Android-SHA-256-Pruefsumme ist ungueltig oder konnte nicht gelesen werden.
goto FAIL

:ANDROID_CHECKSUM_MISMATCH
echo FEHLER: serkal-android.apk stimmt nicht mit der festgeschriebenen Pruefsumme ueberein.
echo Erwartet: %ANDROID_EXPECTED_SHA256%
echo Vorhanden: %ANDROID_ACTUAL_SHA256%
echo Es wurde nichts auf serkal.de hochgeladen.
goto FAIL

:NO_DOWNLOAD_PAGE
echo FEHLER: Mindestens eine Downloadseite fehlt.
goto FAIL

:DOWNLOAD_LINK_ERROR
echo FEHLER: Die Downloadseiten zeigen noch nicht beide auf:
echo /dl/serkal-desktop.exe und /dl/serkal-android.apk
goto FAIL

:NO_SAVED_SESSION
echo FEHLER: Keine passende gespeicherte WinSCP-Sitzung gefunden.
echo Gesucht wurden Host "%WINSCP_HOST%" und Benutzer "%WINSCP_USER%".
goto FAIL

:UPLOAD_ERROR
echo FEHLER: Der Upload zu serkal.de ist fehlgeschlagen.
echo Das WinSCP-Protokoll liegt hier:
echo "%WINSCP_LOG%"
del /q "%WINSCP_SCRIPT%" >nul 2>nul
goto FAIL

:FAIL
echo.
echo Es wurde nicht erfolgreich veroeffentlicht.
echo.
if not defined SERKAL_NO_PAUSE pause
exit /b 1

:SUCCESS
echo.
if not defined SERKAL_NO_PAUSE pause
exit /b 0
