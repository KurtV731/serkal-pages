@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0SerKal-1.3.2-Hochladen.ps1" -NurWebseiten
set "SERKAL_UPLOAD_RESULT=%ERRORLEVEL%"
pause
exit /b %SERKAL_UPLOAD_RESULT%
