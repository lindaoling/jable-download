<#
  protocol.ps1
  用途：处理 m3u8dl://run?arg=... 协议 URL，解码后调用同目录的 N_m3u8DL-RE.exe

  协议 URL 格式：
      m3u8dl://run?arg=<URL 编码后的参数>&arg=<URL 编码后的参数>...

  示例：
      m3u8dl://run?arg=https%3A%2F%2Fexample.com%2Fa.m3u8&arg=--auto-select&arg=-M&arg=mp4

  保存目录固定为：<当前用户下载目录>\m3u8\
  脚本自动创建该目录；下载目录通过系统 Shell Folders 读取，兼容用户改过位置。
#>

param(
    [Parameter(Mandatory = $false)]
    [string]$Raw
)

$ErrorActionPreference = 'Stop'

# ============================================================
# 0. 小工具：暂停并退出
# ============================================================
function Exit-WithPause {
    param([int]$Code = 0, [string]$Msg = $null, [string]$Color = 'Gray')
    if ($Msg) { Write-Host $Msg -ForegroundColor $Color }
    Read-Host "按 Enter 退出" | Out-Null
    exit $Code
}

# ============================================================
# 1. 解析协议 URI 和重复的 arg 查询参数
# ============================================================
if ([string]::IsNullOrWhiteSpace($Raw)) {
    Exit-WithPause -Code 1 -Msg "[错误] 未收到协议参数" -Color Red
}

try {
    $rawUrl = ([string]$Raw).Trim().Trim('"').Trim("'").Trim()
    $uri = [Uri]$rawUrl
} catch {
    Exit-WithPause -Code 1 -Msg "[错误] 协议参数 URI 解析失败: $($_.Exception.Message)" -Color Red
}

if ($uri.Scheme -ine 'm3u8dl' -or $uri.Host -ine 'run') {
    Exit-WithPause -Code 1 -Msg "[错误] 协议格式必须是 m3u8dl://run?arg=..." -Color Red
}

$argsList = @()
$query = $uri.Query.TrimStart('?')
if (-not [string]::IsNullOrWhiteSpace($query)) {
    foreach ($part in ($query -split '&')) {
        if ([string]::IsNullOrEmpty($part)) { continue }

        $pair = $part -split '=', 2
        $name = [Uri]::UnescapeDataString($pair[0].Replace('+', '%20'))
        if ($name -ine 'arg') {
            Exit-WithPause -Code 1 -Msg "[错误] 只支持 arg 查询参数: $name" -Color Red
        }

        $value = if ($pair.Count -gt 1) { $pair[1] } else { '' }
        try {
            $argsList += [Uri]::UnescapeDataString($value.Replace('+', '%20'))
        } catch {
            Exit-WithPause -Code 1 -Msg "[错误] arg 参数 URL 解码失败: $($_.Exception.Message)" -Color Red
        }
    }
}

if ($argsList.Count -eq 0) {
    Exit-WithPause -Code 1 -Msg "[错误] 至少需要一个 arg 参数" -Color Red
}

# 第一个参数是输入媒体地址，仅允许 http/https
$mediaUrl = [string]$argsList[0]
if ($mediaUrl -notmatch '^https?://') {
    Exit-WithPause -Code 1 -Msg "[错误] 仅支持 http/https 链接: $mediaUrl" -Color Red
}

# ============================================================
# 2. 定位 N_m3u8DL-RE.exe（脚本同目录）
# ============================================================
$exe = Join-Path $PSScriptRoot 'N_m3u8DL-RE.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    Exit-WithPause -Code 1 -Msg "[错误] 找不到 N_m3u8DL-RE.exe：$exe" -Color Red
}

# ============================================================
# 3. 计算保存目录：<下载目录>\m3u8
# ============================================================
# 读系统「下载」文件夹真实路径（GUID 方式，兼容用户改过位置）
$downloads = $null
try {
    $downloads = (Get-ItemProperty `
        'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders' `
        -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
} catch { }

# 兜底
if ([string]::IsNullOrWhiteSpace($downloads) -or -not (Test-Path -LiteralPath $downloads)) {
    $downloads = Join-Path $env:USERPROFILE 'Downloads'
}

$saveDir = Join-Path $downloads 'm3u8'

# 不存在则创建
if (-not (Test-Path -LiteralPath $saveDir)) {
    try {
        New-Item -ItemType Directory -Path $saveDir -Force | Out-Null
    } catch {
        Exit-WithPause -Code 1 -Msg "[错误] 无法创建目录 ${saveDir}: $($_.Exception.Message)" -Color Red
    }
}

# ============================================================
# 4. 补充默认保存目录
# ============================================================
# 调用方可通过 --save-dir 或 --save-dir=... 自定义目录；未指定时沿用默认目录。
if (-not ($argsList | Where-Object {
    $_ -eq '--save-dir' -or $_ -like '--save-dir=*'
})) {
    $argsList += '--save-dir'
    $argsList += $saveDir
}

# ============================================================
# 5. 打印信息并执行
# ============================================================
Write-Host "==============================================" -ForegroundColor DarkGray
Write-Host "  N_m3u8DL-RE 协议调用"                        -ForegroundColor DarkGray
Write-Host "==============================================" -ForegroundColor DarkGray
Write-Host ("  程序     : {0}" -f $exe)                     -ForegroundColor Cyan
Write-Host ("  媒体 URL : {0}" -f $mediaUrl)                -ForegroundColor Cyan
Write-Host ("  保存目录 : {0}" -f $saveDir)                 -ForegroundColor Cyan
Write-Host ("  工作目录 : {0}" -f $saveDir)                 -ForegroundColor Cyan
Write-Host ("  CLI 参数 : {0}" -f ($argsList -join ' '))     -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor DarkGray
Write-Host ""

$exitCode = 0
$locationPushed = $false
try {
    # Windows 自定义协议通常从 C:\Windows\System32 启动；N_m3u8DL-RE
    # 会在当前目录写入临时分片，因此先切到脚本创建的可写目录。
    Push-Location -LiteralPath $saveDir
    $locationPushed = $true
    & $exe @argsList
    $exitCode = $LASTEXITCODE
} catch {
    Write-Host "[错误] 调用 N_m3u8DL-RE 失败: $($_.Exception.Message)" -ForegroundColor Red
    $exitCode = 1
} finally {
    if ($locationPushed) {
        Pop-Location
    }
}

Write-Host ""
if ($exitCode -eq 0) {
    Write-Host "[完成] N_m3u8DL-RE 正常退出" -ForegroundColor Green
} else {
    Write-Host ("[结束] N_m3u8DL-RE 退出码: {0}" -f $exitCode) -ForegroundColor Yellow
}

Read-Host "按 Enter 关闭" | Out-Null
exit $exitCode
