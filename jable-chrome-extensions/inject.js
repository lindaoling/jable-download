// 通过postMessage获取扩展配置参数
(function() {
    let config = null;
    // 监听来自content的配置消息
    globalThis.addEventListener('message', event => {
        // 验证消息来源，确保安全
        if (event.origin !== location.origin) return;
        if (event.data?.type === 'JABLE_SETTINGS') {
            config = event.data.settings || {};
            renderDownloadButton();
        }
    });

    // 编码字符串为 Base64
    function encodeBase64(str) {
        const bytes = new TextEncoder().encode(str); // UTF-8 编码
        const binary = Array.from(bytes).map(b => String.fromCodePoint(b)).join('');
        return btoa(binary);
    }

    function renderDownloadButton() {
        // hlsUrl 是 m3u8地址（假设外部有定义或后续补充）
        const hlsUrl = globalThis.hlsUrl ?? '';
        let title = '';
        const PROTOCOL_NAME = 'm3u8dl';
        const DEFAULT_WORK_DIR = String.raw`%USERPROFILE%\Downloads`;
        let downloadLinkTag = `<a id='jable-m3u8dl-download-btn' href='javascript:alert("未配置下载目录")' style='margin-left:10px;cursor:pointer;'> [ 未配置下载目录 ] </a>`;

        const ogTitleElement = document.head?.querySelector('[property="og:title"]');
        if (ogTitleElement?.content) {
            title = ogTitleElement.content;
        } else {
            title = document.title || '未命名';
        }

        if (hlsUrl && config?.workDir) {
            const workDir = config.workDir || DEFAULT_WORK_DIR;
            const m3u8dlProtocolParam = `${hlsUrl} --saveName "${title}" --workDir "${workDir}" --enableDelAfterDone --disableDateInfo`;
            const b64Param = encodeBase64(m3u8dlProtocolParam);
            downloadLinkTag = `<a id='jable-m3u8dl-download-btn' href='${PROTOCOL_NAME}://${b64Param}' style='margin-left:10px;cursor:pointer;'> [ 下载 ] </a>`;
        }

        const titleContainer = document.getElementsByClassName('header-left')[0];
        const h4Element = titleContainer?.getElementsByTagName('h4')[0];
        if (h4Element) {
            h4Element.innerHTML = title + downloadLinkTag;
        }
    }

})();
