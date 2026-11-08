@echo off
setlocal
set "PLAYTEST_PWSH="
for /f "delims=" %%P in ('where pwsh.exe 2^>nul') do if not defined PLAYTEST_PWSH set "PLAYTEST_PWSH=%%P"
if not defined PLAYTEST_PWSH if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PLAYTEST_PWSH=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PLAYTEST_PWSH if exist "%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe" set "PLAYTEST_PWSH=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe"
if not defined PLAYTEST_PWSH (
  echo PowerShell 7.4 or newer is required for per-process E: storage settings.
  echo Install PowerShell 7 or run tools\launch_warehouse_feedback_candidate.ps1 with your installed pwsh.
  pause
  exit /b 1
)
"%PLAYTEST_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\launch_warehouse_feedback_candidate.ps1" %*
set "PLAYTEST_EXIT=%ERRORLEVEL%"
if not "%PLAYTEST_EXIT%"=="0" (
  echo Warehouse practice launch failed. No C: storage fallback was used.
  pause
)
exit /b %PLAYTEST_EXIT%
