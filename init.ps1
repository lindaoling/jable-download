#Requires -Version 5.1

<#
    N_m3u8DL-RE 协议管理（PowerShell 版本）

    保存编码：UTF-8 with BOM
    用法：右键“使用 PowerShell 运行”，或在 PowerShell 中执行 .\init.ps1
#>

$ErrorActionPreference = 'Stop'

# 这些设置用于修正中文控制台编码；无控制台句柄时必须继续执行并给出输出。
try {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [Console]::InputEncoding = $utf8
    [Console]::OutputEncoding = $utf8
    $OutputEncoding = $utf8
}
catch {
    # Leave the host's existing encoding in place.
}

# ============ 配置区 ============
$Protocol = 'm3u8dl'
# ================================

$BaseDir = $PSScriptRoot
$ProtocolScript = Join-Path $BaseDir 'protocol.ps1'
$DownloaderExe = Join-Path $BaseDir 'N_m3u8DL-RE.exe'
$ProtocolKey = Join-Path 'HKCU:\Software\Classes' $Protocol
$CommandKey = Join-Path $ProtocolKey 'shell\open\command'

function Get-ProtocolStatus {
    if (-not (Test-Path -LiteralPath $CommandKey)) {
        return '未注册'
    }

    $commandValue = (Get-ItemProperty -LiteralPath $CommandKey).'(default)'
    if ([string]::IsNullOrWhiteSpace([string]$commandValue)) {
        return '注册不完整'
    }

    return '已注册'
}

function Clear-Screen {
    try {
        Clear-Host
    }
    catch {
        # 某些非交互环境没有控制台句柄，保留现有输出即可。
    }
}

function Install-Protocol {
    Write-Host "=== 安装协议 ${Protocol}:// ==="
    Write-Host ''

    if (-not (Test-Path -LiteralPath $ProtocolScript -PathType Leaf)) {
        Write-Host "[错误] 缺少 protocol.ps1: `"$ProtocolScript`"" -ForegroundColor Red
        return 1
    }

    if (-not (Test-Path -LiteralPath $DownloaderExe -PathType Leaf)) {
        Write-Host "[错误] 缺少 N_m3u8DL-RE.exe: `"$DownloaderExe`"" -ForegroundColor Red
        return 1
    }

    try {
        $quote = [char]34
        $iconKey = Join-Path $ProtocolKey 'DefaultIcon'
        $iconValue = '{0}{1}{0},0' -f $quote, $DownloaderExe
        $urlPlaceholder = [char]37 + '1'
        $commandValue = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File {0}{1}{0} {0}{2}{0}' -f `
            $quote, $ProtocolScript, $urlPlaceholder

        New-Item -Path $ProtocolKey -Force | Out-Null
        New-Item -Path $iconKey -Force | Out-Null
        New-Item -Path $CommandKey -Force | Out-Null

        Set-ItemProperty -LiteralPath $ProtocolKey -Name '(default)' -Value "URL:$Protocol Protocol"
        Set-ItemProperty -LiteralPath $ProtocolKey -Name 'URL Protocol' -Value ''
        Set-ItemProperty -LiteralPath $iconKey -Name '(default)' -Value $iconValue
        Set-ItemProperty -LiteralPath $CommandKey -Name '(default)' -Value $commandValue

        $storedCommand = (Get-ItemProperty -LiteralPath $CommandKey).'(default)'
        Write-Host "[成功] 已注册 ${Protocol}://" -ForegroundColor Green
        Write-Host ''
        Write-Host '注册表实际写入:'
        Write-Host $storedCommand -ForegroundColor Cyan
        return 0
    }
    catch {
        Write-Host "[失败] 注册失败: $($_.Exception.Message)" -ForegroundColor Red
        return 1
    }
}

function Uninstall-Protocol {
    Write-Host "=== 卸载协议 ${Protocol}:// ==="
    Write-Host ''

    if (-not (Test-Path -LiteralPath $ProtocolKey)) {
        Write-Host "[提示] 协议未注册，无需卸载" -ForegroundColor Yellow
        return 0
    }

    try {
        Remove-Item -LiteralPath $ProtocolKey -Recurse -Force

        if (Test-Path -LiteralPath $ProtocolKey) {
            Write-Host "[失败] 卸载失败" -ForegroundColor Red
            return 1
        }

        Write-Host "[成功] 已卸载 ${Protocol}://" -ForegroundColor Green
        return 0
    }
    catch {
        Write-Host "[失败] 卸载失败: $($_.Exception.Message)" -ForegroundColor Red
        return 1
    }
}

function Show-Menu {
    $statusText = Get-ProtocolStatus

    Clear-Screen
    Write-Host '=============================================='
    Write-Host '   N_m3u8DL-RE 协议管理'
    Write-Host "   协议名: ${Protocol}://"
    Write-Host "   当前状态: $statusText"
    Write-Host '=============================================='
    Write-Host '   [1] 安装协议'
    Write-Host '   [2] 卸载协议'
    Write-Host '=============================================='

    $choice = Read-Host '请选择'
    switch ($choice.Trim().ToLowerInvariant()) {
        '1' {
            Clear-Screen
            return Install-Protocol
        }
        '2' {
            Clear-Screen
            return Uninstall-Protocol
        }
        default {
            Write-Host ''
            Write-Host '[提示] 无效输入，已退出' -ForegroundColor Yellow
            return 0
        }
    }
}

$exitCode = 1
try {
    $exitCode = Show-Menu
}
catch {
    Write-Host "[错误] 操作失败: $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    Write-Host ''
    Write-Host '按回车退出'
    Read-Host | Out-Null
}

exit $exitCode
