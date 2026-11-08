@echo off
setlocal
if not defined SPACE_SYNDICATE_STORAGE_ROOT set "SPACE_SYNDICATE_STORAGE_ROOT=C:\SSDev"
set "PLAYTEST_PWSH="
for /f "delims=" %%P in ('where pwsh.exe 2^>nul') do if not defined PLAYTEST_PWSH set "PLAYTEST_PWSH=%%P"
if not defined PLAYTEST_PWSH if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PLAYTEST_PWSH=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PLAYTEST_PWSH if exist "%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe" set "PLAYTEST_PWSH=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe"
if not defined PLAYTEST_PWSH (
  echo PowerShell 7.4 or newer is required for guarded local player storage.
  echo Install PowerShell 7 or run tools\launch_unified_playtest.ps1 with your installed pwsh.
  pause
  exit /b 1
)
"%PLAYTEST_PWSH%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\launch_unified_playtest.ps1" %*
set "PLAYTEST_EXIT=%ERRORLEVEL%"
if not "%PLAYTEST_EXIT%"=="0" (
  echo Local playtest launch failed. The guarded storage root was not changed.
  pause
)
exit /b %PLAYTEST_EXIT%
