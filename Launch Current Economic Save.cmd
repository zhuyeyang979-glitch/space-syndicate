@echo off
setlocal
if not defined SPACE_SYNDICATE_STORAGE_ROOT set "SPACE_SYNDICATE_STORAGE_ROOT=E:\SpaceSyndicateData"
call "%~dp0Launch Local Playtest.cmd" -Route economic_save_dev %*
exit /b %ERRORLEVEL%
