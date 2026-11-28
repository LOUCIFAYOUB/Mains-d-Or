@echo off
setlocal
where node.exe >nul 2>&1
if not errorlevel 1 (
  node.exe "%~dp0run-public-api.cjs"
  exit /b
)
set "CODE_RUNTIME=%LOCALAPPDATA%\Programs\Microsoft VS Code\Code.exe"
if not exist "%CODE_RUNTIME%" (
  echo A Node.js runtime or the installed VS Code Node runtime is required.
  exit /b 1
)
set "ELECTRON_RUN_AS_NODE=1"
start "" /b /wait "%CODE_RUNTIME%" "%~dp0run-public-api.cjs"
exit /b
