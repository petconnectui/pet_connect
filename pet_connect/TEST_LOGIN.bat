@echo off
REM PetConnect - run the automated checks (offline, safe to run any time).
REM Writes analyze_report.txt and test_report.txt.
REM For the live Supabase check (creates 2 test accounts) run LIVE_LOGIN_CHECK.bat.
setlocal
cd /d "%~dp0"
if exist test_done.txt del test_done.txt
where flutter >nul 2>nul
if not errorlevel 1 goto have_flutter
if exist "D:\flutter\bin\flutter.bat" set "PATH=D:\flutter\bin;%PATH%"
if exist "D:\flutter\flutter\bin\flutter.bat" set "PATH=D:\flutter\flutter\bin;%PATH%"
if exist "%USERPROFILE%\flutter\bin\flutter.bat" set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
:have_flutter
echo Getting packages...
call flutter pub get > pub_log.txt 2>&1
echo Checking code...
call flutter analyze > analyze_report.txt 2>&1
echo Running tests...
call flutter test > test_report.txt 2>&1
echo finished %date% %time% > test_done.txt
echo.
echo Done. See analyze_report.txt and test_report.txt
pause
