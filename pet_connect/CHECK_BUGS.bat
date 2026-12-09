@echo off
REM PetConnect - find all code problems and save them for Claude to fix.
REM Writes: bug_report.txt (flutter analyze) and build_log.txt (web compile).
setlocal
cd /d "%~dp0"
if exist check_done.txt del check_done.txt

where flutter >nul 2>nul
if not errorlevel 1 goto have_flutter
if exist "D:\flutter\bin\flutter.bat" (
  set "PATH=D:\flutter\bin;%PATH%"
  goto have_flutter
)
if exist "D:\flutter\flutter\bin\flutter.bat" (
  set "PATH=D:\flutter\flutter\bin;%PATH%"
  goto have_flutter
)
if exist "%USERPROFILE%\flutter\bin\flutter.bat" goto add_path
set "ZIP="
for %%F in ("%USERPROFILE%\Downloads\flutter_windows_*-stable.zip") do set "ZIP=%%~fF"
if not defined ZIP (
  echo Flutter zip not found in Downloads yet. Finish the download first.
  pause
  exit /b 1
)
echo Unzipping Flutter (one time, a few minutes)...
tar -xf "%ZIP%" -C "%USERPROFILE%"
:add_path
set "PATH=%USERPROFILE%\flutter\bin;%PATH%"
:have_flutter

if not exist "web" (
  echo First run: setting up the project...
  powershell -ExecutionPolicy Bypass -File ".\setup_android.ps1"
) else (
  call flutter pub get > pub_log.txt 2>&1
)

call flutter --version > flutter_version.txt 2>&1
echo Checking code (flutter analyze)...
call flutter analyze --no-fatal-infos > bug_report.txt 2>&1
echo Compiling for web...
call flutter build web > build_log.txt 2>&1

echo finished %date% %time% > check_done.txt
echo.
echo Done. Results saved in bug_report.txt and build_log.txt.
echo Tell Claude "check done" and it will fix the problems.
pause
