@echo off
setlocal
set "REPO=C:\ppd\serkal\serkal-pages"
set "BACKUP=%USERPROFILE%\serkal-dl-umstellung"
cd /d "%REPO%" || goto failed
git switch main || goto failed
if exist "up\dl\serkal-desktop.sha256" goto restore
if exist "%BACKUP%\" goto resume
mkdir "%BACKUP%" || goto failed
for %%F in (serkal-desktop.exe serkal-desktop.sha256 serkal-android.apk serkal-android.sha256) do (
    if exist "up\download\%%F" (
        copy /b "up\download\%%F" "%BACKUP%\%%F" >nul || goto failed
    )
)
type nul > "%BACKUP%\bereit"
:resume
if not exist "%BACKUP%\bereit" goto failed
rem Nur diese vier Release-Dateien beiseitelegen. Die Sicherung bleibt erhalten.
git stash push --include-untracked -m "SerKal: lokale Downloads vor dl-Umstellung" -- up/download/serkal-desktop.exe up/download/serkal-desktop.sha256 up/download/serkal-android.apk up/download/serkal-android.sha256 || goto failed
git pull --ff-only origin main || goto failed
:restore
if not exist "up\dl\serkal-desktop.sha256" goto failed
if exist "%BACKUP%\bereit" (
    for %%F in (serkal-desktop.exe serkal-desktop.sha256 serkal-android.apk serkal-android.sha256) do (
        if exist "%BACKUP%\%%F" copy /y /b "%BACKUP%\%%F" "up\dl\%%F" >nul || goto failed
    )
    ren "%BACKUP%\bereit" abgeschlossen || goto failed
)
call "%REPO%\PULL-PD.BAT"
exit /b %errorlevel%
:failed
echo Die Umstellung konnte nicht abgeschlossen werden.
echo Vorhandene Sicherungen: "%BACKUP%"
pause
exit /b 1
