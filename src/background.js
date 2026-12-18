const isUnpacked = !('update_url' in chrome.runtime.getManifest());
const HOST = 'com.b48.open_url';

chrome.runtime.onMessage.addListener((msg, sender, respond) => {
  if (!msg) return;

  // Dev helper: window.postMessage({ type: 'b48:dev-reload' }) on a Bitrix24 page reloads the
  // unpacked extension from disk. Store installs have an update_url; there this does nothing.
  if (msg.type === 'b48:dev-reload' && isUnpacked) chrome.runtime.reload();

  // Open a link in the system default browser via the native helper (native/install.sh).
  // Without the helper, fall back to a normal Chrome tab, as before.
  if (msg.type === 'b48:open-external') {
    let url;
    try { url = new URL(msg.url); } catch (e) { return; }
    if (url.protocol !== 'http:' && url.protocol !== 'https:') return;
    chrome.runtime.sendNativeMessage(HOST, { url: url.href }, (res) => {
      const err = chrome.runtime.lastError && chrome.runtime.lastError.message;
      if (err || !res || !res.ok) {
        chrome.tabs.create({ url: url.href });
        respond({ via: 'tab', error: err || 'helper refused' });
      } else respond({ via: 'helper' });
    });
    return true;
  }

  // Popup asks whether the helper is installed
  if (msg.type === 'b48:helper-status') {
    chrome.runtime.sendNativeMessage(HOST, { ping: true }, (res) => {
      respond({ installed: !chrome.runtime.lastError && !!(res && res.pong) });
    });
    return true;
  }
});
