@echo off
setlocal EnableExtensions
chcp 65001 >nul 2>&1
cd /d "%~dp0"
call "%~dp0一键伪回锁.bat" --restore-action
exit /b %ERRORLEVEL%
