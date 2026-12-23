@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0" || exit /b 1
set "PATH=%USERPROFILE%\Documents\Codex\DuoStudio\GitHub\git\cmd;%USERPROFILE%\Documents\Codex\DuoStudio\GitHub\bin;%ProgramFiles%\nodejs;%PATH%"
node tools\sync.cjs rollback
set "RC=%errorlevel%"
if "%RC%"=="0" (echo [OK] 완료했습니다.) else (echo [실패] 위 메시지를 확인하세요.)
if not defined TINY_NO_PAUSE pause
exit /b %RC%
