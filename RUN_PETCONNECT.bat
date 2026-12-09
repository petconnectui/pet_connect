@echo off
REM PetConnect - double-click to run the app in Chrome (no Android Studio needed).
setlocal
cd /d "%~dp0"

REM ---- 1. Find Flutter (on PATH, in %USERPROFILE%\flutter, or unzip it from Downloads)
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
  echo Flutter is not installed and no Flutter zip was found in Downloads.
  echo Download it from https://docs.flutter.dev/get-started/install/windows/web
  pause
  exit /b 1
)
echo Unzipping Flutter to %USERPROFILE%\flutter  (takes a few minutes, one time only)...
tar -xf "%ZIP%" -C "%USERPROFILE%"
if errorlevel 1 (
  echo Unzip failed. Right-click the zip, Extract All, to %USERPROFILE% and run this again.
  pause
  exit /b 1
)

:add_path
set "PATH=%USERPROFILE%\flutter\bin;%PATH%"

:have_flutter
echo Using Flutter:
call flutter --version

REM ---- 2. First run: create platform folders and download packages
if not exist "web" (
  echo.
  echo First run: setting up the project...
  powershell -ExecutionPolicy Bypass -File ".\setup_android.ps1"
)

REM ---- 3. Run in Chrome
echo.
echo Starting PetConnect at http://localhost:8080 ... (first build takes 1-3 minutes)
echo It opens in your normal Chrome so password-reset email links work.
echo If the page is blank, wait a bit and press F5.
start "" cmd /c "timeout /t 45 >nul & start http://localhost:8080"
call flutter run -d web-server --web-port 8080 --web-hostname localhost
pause
