# N_m3u8DL-RE 协议调用

## 参数

https://rikacelery.github.io/N_m3u8DL-RE_Command_Generator/?#

## 协议格式

协议参数使用重复的 `arg` 查询参数，不使用 JSON 或 Base64：

```text
m3u8dl://run?arg=<URL 编码后的参数>&arg=<URL 编码后的参数>...
```

示例：

```text
m3u8dl://run?arg=https%3A%2F%2Ftest-streams.mux.dev%2Fx36xhzz%2Fx36xhzz.m3u8&arg=--auto-select&arg=-M&arg=mp4
```

脚本会按原顺序还原参数，并以参数数组调用程序：

```text
N_m3u8DL-RE.exe https://example.com/a.m3u8 --auto-select -M mp4 --save-dir <下载目录>\m3u8
```

第一个 `arg` 必须是 HTTP/HTTPS 媒体地址。没有传 `--save-dir` 时，默认保存到当前用户下载目录下的 `m3u8` 文件夹；也可以传入 `--save-dir` 或 `--save-dir=...` 自定义目录。

## 生成协议 URL

每个 CLI 参数都要单独进行 URL 编码：

```powershell
$cliArgs = @(
    'https://example.com/a.m3u8'
    '--auto-select'
    '-M'
    'mp4'
    '--thread-count'
    '16'
)

$query = ($cliArgs | ForEach-Object {
    'arg=' + [Uri]::EscapeDataString([string]$_)
}) -join '&'

$protocolUrl = "m3u8dl://run?$query"
$protocolUrl
```

直接打开：

```powershell
Start-Process $protocolUrl
```

中文、空格、引号、`&`、`=` 等字符都交给 `[Uri]::EscapeDataString()` 编码，不要手工拼接未编码的参数。

## 固定示例

```text
m3u8dl://run?arg=https%3A%2F%2Ftest-streams.mux.dev%2Fx36xhzz%2Fx36xhzz.m3u8&arg=--auto-select&arg=-M&arg=mp4
```

PowerShell 打开命令：

```powershell
Start-Process 'm3u8dl://run?arg=https%3A%2F%2Ftest-streams.mux.dev%2Fx36xhzz%2Fx36xhzz.m3u8&arg=--auto-select&arg=-M&arg=mp4'
```

## 安装与运行

1. 双击 `init.bat`，选择 `[1] 安装协议`。
2. 使用 `Start-Process` 命令，或将完整协议 URL 粘贴到浏览器地址栏。
3. 默认下载到当前用户下载目录下的 `m3u8` 文件夹。
