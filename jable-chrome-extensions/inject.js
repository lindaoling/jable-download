(() => {
    const DOWNLOAD_IMAGE_MESSAGE_TYPE = 'JABLE_DOWNLOAD_IMAGE';
    const PROTOCOL_NAME = 'm3u8dl';
    const DOWNLOAD_BUTTON_ID = 'jable-m3u8dl-download-btn';
    const INVALID_FILE_CHARS_PATTERN = /[<>:"/\\|?*\u0000-\u001f]/g;

    let titleObserver;
    let observerTimeout;

    function sanitizeFileName(value) {
        return (value || 'video')
            .replace(INVALID_FILE_CHARS_PATTERN, '_')
            .replace(/\s+/g, ' ')
            .trim()
            .replace(/[. ]+$/g, '') || 'video';
    }

    function getVideoTitle() {
        return document.head?.querySelector('[property="og:title"]')?.content
            || document.title
            || 'Unnamed Video';
    }

    function getPreviewImageUrl() {
        return document.head?.querySelector('[property="og:image"]')?.content || '';
    }

    function getTitleElement() {
        return document.querySelector('.header-left h4');
    }

    function triggerPreviewImageDownload(title) {
        const imageUrl = getPreviewImageUrl();

        if (!imageUrl) return;

        window.postMessage(
            {
                type: DOWNLOAD_IMAGE_MESSAGE_TYPE,
                payload: {
                    url: imageUrl,
                    filename: `m3u8dl/${sanitizeFileName(title)}.jpg`
                }
            },
            window.location.origin
        );
    }

    function createProtocolUrl(hlsUrl, title) {
        const args = [
            hlsUrl,
            '--auto-select',
            '-M',
            'mp4',
            '--thread-count',
            '16',
            '--save-name',
            title,
            '--del-after-done',
            '--no-date-info'
        ];
        const query = args
            .map((argument) => `arg=${encodeURIComponent(argument)}`)
            .join('&');

        return `${PROTOCOL_NAME}://run?${query}`;
    }

    function createDownloadLink(hlsUrl, title) {
        const link = document.createElement('a');

        link.id = DOWNLOAD_BUTTON_ID;
        link.href = '#';
        link.style.marginLeft = '10px';
        link.style.cursor = 'pointer';
        link.textContent = hlsUrl ? ' [ 下载 ] ' : ' [ 视频地址未就绪 ] ';

        link.addEventListener('click', (event) => {
            event.preventDefault();

            if (!hlsUrl) {
                window.alert('视频地址尚未准备好，请稍后重试');
                return;
            }

            triggerPreviewImageDownload(title);
            window.location.href = createProtocolUrl(hlsUrl, title);
        });

        return link;
    }

    function renderDownloadButton() {
        const titleElement = getTitleElement();

        if (!titleElement) return false;

        document.getElementById(DOWNLOAD_BUTTON_ID)?.remove();

        const title = sanitizeFileName(getVideoTitle());
        const hlsUrl = typeof window.hlsUrl === 'string' ? window.hlsUrl : '';

        titleElement.textContent = title;
        titleElement.appendChild(createDownloadLink(hlsUrl, title));

        return true;
    }

    function observeTitleElement() {
        if (titleObserver || !document.documentElement) return;

        titleObserver = new MutationObserver(() => {
            if (!renderDownloadButton()) return;

            titleObserver.disconnect();
            titleObserver = null;
            window.clearTimeout(observerTimeout);
        });
        titleObserver.observe(document.documentElement, { childList: true, subtree: true });
        observerTimeout = window.setTimeout(() => {
            titleObserver?.disconnect();
            titleObserver = null;
        }, 10000);
    }

    if (!renderDownloadButton()) observeTitleElement();
})();
