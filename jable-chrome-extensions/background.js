const DOWNLOAD_IMAGE_MESSAGE_TYPE = 'JABLE_DOWNLOAD_IMAGE';
const IMAGE_HOSTNAME = 'assets-cdn.jable.tv';
const DOWNLOAD_DIRECTORY = 'm3u8dl';

function getImageDownloadOptions(payload) {
    const { url, filename } = payload || {};

    if (typeof url !== 'string' || typeof filename !== 'string') {
        return null;
    }

    try {
        const imageUrl = new URL(url);
        const isSupportedImage = imageUrl.origin === `https://${IMAGE_HOSTNAME}`;
        const pathParts = filename.split('/');
        const [directory, file] = pathParts;
        const isSafeFilename = directory === DOWNLOAD_DIRECTORY
            && pathParts.length === 2
            && Boolean(file)
            && !file.includes('\\')
            && !/[<>:"|?*\u0000-\u001f]/.test(file)
            && !['.', '..'].includes(file);

        return isSupportedImage
            && isSafeFilename
            ? { url: imageUrl.href, filename }
            : null;
    } catch {
        return null;
    }
}

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
    if (message?.type !== DOWNLOAD_IMAGE_MESSAGE_TYPE) return false;

    const downloadOptions = getImageDownloadOptions(message.payload);

    if (!downloadOptions) {
        sendResponse({ ok: false, error: 'Invalid image download request.' });
        return false;
    }

    chrome.downloads.download(
        {
            ...downloadOptions,
            conflictAction: 'overwrite',
            saveAs: false
        },
        (downloadId) => {
            if (chrome.runtime.lastError) {
                sendResponse({ ok: false, error: chrome.runtime.lastError.message });
                return;
            }

            sendResponse({ ok: true, downloadId });
        }
    );

    return true;
});
