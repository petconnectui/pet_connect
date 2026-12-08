@echo off
REM PetConnect - download your teammates' latest changes from GitHub.
REM Double-click this BEFORE you start working.
cd /d "%~dp0"

where git >nul 2>nul
if errorlevel 1 (
  echo Git is not installed. Install it from https://git-scm.com/download/win
  pause
  exit /b 1
)

if not exist ".git" (
  echo This folder is not connected to GitHub yet.
  echo Run push_to_github.bat once first, or clone the repo:
  echo   git clone https://github.com/petconnectui/pet_connect.git
  pause
  exit /b 1
)

echo Getting the latest code from GitHub...
git pull --rebase --autostash origin main
if errorlevel 1 (
  echo.
  echo Could not update automatically: you and a teammate changed the same lines.
  echo Ask in your team group which version to keep, or ask Claude to help merge.
  pause
  exit /b 1
)
echo.
echo Up to date. If the app is running, stop it (q) and start it again.
pause
