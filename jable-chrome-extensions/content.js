const DOWNLOAD_IMAGE_MESSAGE_TYPE = 'JABLE_DOWNLOAD_IMAGE';

function injectPageScript() {
    const script = document.createElement('script');

    script.src = chrome.runtime.getURL('inject.js');
    script.onload = () => script.remove();
    script.onerror = () => {
        script.remove();
        console.error('加载页面脚本失败。');
    };

    (document.head || document.documentElement).appendChild(script);
}

window.addEventListener('message', (event) => {
    if (event.source !== window || event.origin !== window.location.origin) return;
    if (event.data?.type !== DOWNLOAD_IMAGE_MESSAGE_TYPE) return;

    void chrome.runtime.sendMessage({
        type: DOWNLOAD_IMAGE_MESSAGE_TYPE,
        payload: event.data.payload
    }).catch((error) => console.error('下载封面失败:', error));
});

injectPageScript();
