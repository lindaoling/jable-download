# Jable 视频下载扩展

这是一个适用于 Windows 上 Chrome 的浏览器扩展。点击 Jable 播放页上的「下载」后，扩展通过 Windows 自定义协议 `m3u8dl://` 启动本地的 `N_m3u8DL-RE.exe`，下载 HLS（m3u8）视频并合并为 MP4。

## 安装

1. 将本分支的完整文件下载或解压到固定目录。将 `init.cmd`、`init.ps1`、`protocol.ps1`、`N_m3u8DL-RE.exe` 和 `ffmpeg.exe` 保留在项目根目录。
2. 双击 `init.cmd`，输入 `1` 并回车，选择「安装协议」。看到「已注册 m3u8dl://」后按回车退出。协议注册在当前 Windows 用户下，通常无需管理员权限。
3. 在 Chrome 地址栏打开 `chrome://extensions/`，开启右上角的「开发者模式」。
4. 点击「加载已解压的扩展程序」，选择项目里的 [`jable-chrome-extensions`](jable-chrome-extensions/) 文件夹（里面有 `manifest.json`）。这是未打包的扩展，直接加载该目录即可。可参考 [Chrome 官方加载说明](https://developer.chrome.com/docs/extensions/get-started/tutorial/hello-world#load-unpacked)。

如果移动了项目目录，请在新位置重新运行 `init.cmd` 注册协议，并在 Chrome 中从新位置加载扩展。卸载时，在 Chrome 扩展管理页移除扩展，再运行 `init.cmd`，输入 `2` 卸载协议。

## 使用

1. 打开 Jable 的视频播放页（`https://jable.tv/videos/.../`）。如果安装前已经打开该页面，先刷新。
2. 点击视频标题旁的「下载」。如果 Chrome 弹出打开外部应用的确认框，确认后会启动下载工具。
3. 下载完成后，在当前 Windows 用户的「下载」文件夹下打开 `m3u8dl` 子目录。系统默认位置是 `%USERPROFILE%\Downloads\m3u8dl`。如果修改过 Windows 的「下载」文件夹位置，脚本会优先使用该位置。

页面提供受支持的封面时，扩展也会尝试将 JPG 封面保存到 **Chrome 下载目录**下的 `m3u8dl` 子目录。如果 Chrome 的下载目录与 Windows 的「下载」文件夹不同，封面和视频会分别保存。

如果页面显示「视频地址未就绪」，等播放器加载后刷新页面再试。如果点击后没有启动下载工具，可打开项目中的 [协议测试页](index.html)，点击「打开 m3u8dl://run」测试协议注册。如果测试页也无法启动工具，重新运行 `init.cmd` 安装协议。

## 实现过程

1. **注册协议。** `init.cmd` 运行 `init.ps1`，在 `HKCU\Software\Classes\m3u8dl` 写入协议处理程序，将 `m3u8dl://` 链接交给项目中的 `protocol.ps1`。
2. **生成下载链接。** `content.js` 在播放页注入 `inject.js`。页面脚本读取播放器的 HLS 地址（`window.hlsUrl`）和视频标题，生成 `m3u8dl://run?arg=...` 链接，在用户点击「下载」时打开。
3. **启动本地工具。** Windows 根据注册信息启动 `protocol.ps1`。脚本按顺序解码每个 `arg`，在未指定 `--save-dir` 时补上默认目录，然后以参数数组调用同目录的 `N_m3u8DL-RE.exe`。扩展传入 `--auto-select -M mp4`，让下载工具自动选流并输出 MP4。

## 手动调用协议

第一个 `arg` 必须是 HTTP 或 HTTPS 媒体地址，后续每个命令行参数分别进行 URL 编码，再按原始顺序放进重复的 `arg` 查询项。手动调用时，可传入 `--save-dir` 和目录两个参数，或传入单个 `--save-dir=目录` 参数，更改视频输出位置。

```text
m3u8dl://run?arg=<URL 编码后的参数>&arg=<URL 编码后的参数>...
```

可以在 PowerShell 中生成并打开协议 URL。下面使用 [协议测试页](index.html) 中相同的 HLS 示例地址。

```powershell
$cliArgs = @(
    'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8'
    '--auto-select'
    '-M'
    'mp4'
)

$query = ($cliArgs | ForEach-Object {
    'arg=' + [Uri]::EscapeDataString([string]$_)
}) -join '&'

Start-Process "m3u8dl://run?$query"
```

更多工具参数可参考 [N_m3u8DL-RE 命令生成器](https://rikacelery.github.io/N_m3u8DL-RE_Command_Generator/)。
