@echo off
chcp 936 >nul
setlocal EnableDelayedExpansion

:: ============ 配置区 ============
set "PROTOCOL=m3u8dl"
:: ================================

:: 取脚本所在目录（%~dp0 末尾带反斜杠且不带引号）
set "BASE=%~dp0"
if "%BASE:~-1%"=="\" set "BASE=%BASE:~0,-1%"

set "PS1=%BASE%\protocol.ps1"
set "EXE=%BASE%\N_m3u8DL-RE.exe"
set "COMMAND_KEY=HKCU\Software\Classes\%PROTOCOL%\shell\open\command"

call :verify

:menu
cls
echo ==============================================
echo    N_m3u8DL-RE 协议管理
echo    协议名: %PROTOCOL%://
echo    当前状态: %STATUS_TEXT%
echo ==============================================
echo    [1] 安装协议
echo    [2] 卸载协议
echo ==============================================
set "CHOICE="
set /p "CHOICE=请选择: "

if /i "%CHOICE%"=="1" goto install
if /i "%CHOICE%"=="2" goto uninstall

echo.
echo [提示] 无效输入，已退出
goto end

:: ==================== 安装 ====================
:install
cls
echo === 安装协议 %PROTOCOL%:// ===
echo.

if not exist "%PS1%" (
    echo [错误] 缺少 protocol.ps1: "%PS1%"
    goto end
)
if not exist "%EXE%" (
    echo [错误] 缺少 N_m3u8DL-RE.exe: "%EXE%"
    goto end
)

:: 使用 PowerShell 写入注册表，避免 cmd 对嵌套引号的错误解析。
set "M3U8DL_PS1=%PS1%"
set "M3U8DL_EXE=%EXE%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference='Stop'; $q=[char]34; $root='HKCU:\Software\Classes\%PROTOCOL%'; $command=Join-Path $root 'shell\open\command'; New-Item -Path $root -Force | Out-Null; New-Item -Path (Join-Path $root 'DefaultIcon') -Force | Out-Null; New-Item -Path $command -Force | Out-Null; Set-ItemProperty -Path $root -Name '(default)' -Value 'URL:%PROTOCOL% Protocol'; Set-ItemProperty -Path $root -Name 'URL Protocol' -Value ''; Set-ItemProperty -Path (Join-Path $root 'DefaultIcon') -Name '(default)' -Value ('{0}{1}{0},0' -f $q,$env:M3U8DL_EXE); $urlPlaceholder=([char]37 + '1'); Set-ItemProperty -Path $command -Name '(default)' -Value ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File {0}{1}{0} {0}{2}{0}' -f $q,$env:M3U8DL_PS1,$urlPlaceholder)" >nul

if %errorlevel%==0 (
    echo [成功] 已注册 %PROTOCOL%://
    echo.
    echo 注册表实际写入:
    reg query "%COMMAND_KEY%" /ve
) else (
    echo [失败] 注册失败
)
goto end

:: ==================== 卸载 ====================
:uninstall
cls
echo === 卸载协议 %PROTOCOL%:// ===
echo.

reg query "HKCU\Software\Classes\%PROTOCOL%" >nul 2>&1
if not %errorlevel%==0 (
    echo [提示] 协议未注册，无需卸载
    goto end
)

reg delete "HKCU\Software\Classes\%PROTOCOL%" /f >nul 2>&1
if %errorlevel%==0 (
    echo [成功] 已卸载 %PROTOCOL%://
) else (
    echo [失败] 卸载失败
)
goto end

:: ==================== 注册状态验证 ====================
:verify
set "STATUS_TEXT=未注册"
reg query "%COMMAND_KEY%" /ve >nul 2>&1
if not %errorlevel%==0 goto :eof

for /f "tokens=2,*" %%A in ('reg query "%COMMAND_KEY%" /ve 2^>nul ^| findstr /i "REG_"') do set "COMMAND_VALUE=%%B"
if defined COMMAND_VALUE (
    set "STATUS_TEXT=已注册"
) else (
    set "STATUS_TEXT=注册不完整"
)
goto :eof

:end
@echo.
set /p "DUMMY=按回车退出"
endlocal
exit /b 0
