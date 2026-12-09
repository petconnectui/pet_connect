@echo off
REM PetConnect - check the login rules against the real Supabase database.
REM Creates 2 throw-away accounts (petconnect82+e2e...@gmail.com) each run.
REM Writes e2e_report.txt.
setlocal
cd /d "%~dp0"
if exist e2e_done.txt del e2e_done.txt
where flutter >nul 2>nul
if not errorlevel 1 goto have_flutter
if exist "D:\flutter\bin\flutter.bat" set "PATH=D:\flutter\bin;%PATH%"
if exist "D:\flutter\flutter\bin\flutter.bat" set "PATH=D:\flutter\flutter\bin;%PATH%"
if exist "%USERPROFILE%\flutter\bin\flutter.bat" set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
:have_flutter
call dart run tool/auth_e2e.dart > e2e_report.txt 2>&1
echo finished %date% %time% > e2e_done.txt
type e2e_report.txt
pause
