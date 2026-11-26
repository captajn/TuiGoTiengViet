@echo off
rem Dong bo repo local len ban GitHub moi nhat. Chay: scripts\sync-github.cmd [-Discard] [-NoFetch]
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sync-github.ps1" %*
exit /b %ERRORLEVEL%
