@echo off
REM PetConnect - send your changes to GitHub so the team gets them.
REM Double-click this AFTER you finish working. The first time, sign in as petconnectui.
cd /d "%~dp0"

where git >nul 2>nul
if errorlevel 1 (
  echo Git is not installed. Install it from https://git-scm.com/download/win
  pause
  exit /b 1
)

if not exist ".git" (
  git init
  git branch -M main
  git remote add origin https://github.com/petconnectui/pet_connect.git
)

if "%USERNAME%"=="" (set "WHO=PetConnect Team") else (set "WHO=%USERNAME%")
git config user.name >nul 2>nul || git config user.name "%WHO%"
git config user.email >nul 2>nul || git config user.email "petconnectui@users.noreply.github.com"

set /p MSG="What did you change? (one line, then Enter): "
if "%MSG%"=="" set "MSG=PetConnect update"

git add .
git commit -m "%MSG%"

echo Getting teammates' changes first...
git pull --rebase --autostash origin main 2>nul

echo Uploading...
git push -u origin main
if errorlevel 1 (
  echo.
  echo Upload failed. Read the message above, or send a screenshot to Claude.
  pause
  exit /b 1
)
echo.
echo Done. Your teammates get it with get_latest_from_github.bat
pause
