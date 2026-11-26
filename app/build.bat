@echo off
setlocal
cd /d %~dp0

rem --- pure-Go build: no C++ toolchain needed ---
rem     build.bat          -> tuigo.exe (GUI, single binary)
rem     build.bat test     -> run engine tests
rem     build.bat console  -> tuigo.exe with console (debug)
rem     build.bat res      -> regen app.ico + rsrc.syso (icon/manifest)

rem Local builds report the nearest desktop tag plus commits since it
rem (e.g. v0.1.6-4-g1c5ed8a) so "Kiểm tra cập nhật" compares like with like
rem instead of falling back to the old 0.0.9 default. Release workflows
rem inject the exact tag via -X main.appVersion.
set "APP_VER="
for /f "delims=" %%v in ('git describe --tags --match "v*" 2^>nul') do set "APP_VER=%%v"
if defined APP_VER set "APP_VER=%APP_VER:v=%"
set "VER_FLAG="
if defined APP_VER set "VER_FLAG=-X main.appVersion=%APP_VER%"

if "%1"=="test" (
    go test ./engine/ -v
    exit /b %errorlevel%
)
if "%1"=="console" (
    go build -ldflags "-s -w %VER_FLAG%" -o ..\tuigo.exe .
    exit /b %errorlevel%
)
if "%1"=="res" (
    go run ..\tools\genicon\main.go -o app.ico
    "%GOPATH%\bin\rsrc.exe" -manifest app.manifest -ico app.ico -o rsrc.syso
    if errorlevel 1 rsrc -manifest app.manifest -ico app.ico -o rsrc.syso
    exit /b %errorlevel%
)
go build -ldflags "-H windowsgui -s -w %VER_FLAG%" -o ..\tuigo.exe .
exit /b %errorlevel%
