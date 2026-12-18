// Isolated world: mirrors extension settings onto <html data-b48-*> for the page script and CSS.
(() => {
  const DEFAULTS = { theme: true, render: true, send: true, quiet: false };
  const root = document.documentElement;
  const apply = (s) => {
    root.dataset.b48Theme = s.theme ? '1' : '0';
    root.dataset.b48Render = s.render ? '1' : '0';
    root.dataset.b48Send = s.send ? '1' : '0';
    root.dataset.b48Quiet = s.quiet ? '1' : '0';
  };
  // Where the page script can fetch the extension's own icons from
  root.dataset.b48Base = chrome.runtime.getURL('');
  apply(DEFAULTS);
  chrome.storage.sync.get(DEFAULTS, apply);
  chrome.storage.onChanged.addListener(() => chrome.storage.sync.get(DEFAULTS, apply));
})();

// Dev helper: window.postMessage({ type: 'b48:dev-reload' }) reloads the extension from disk.
window.addEventListener('message', (e) => {
  if (e.source === window && e.data && e.data.type === 'b48:dev-reload') {
    chrome.runtime.sendMessage({ type: 'b48:dev-reload' });
  }
});

// Links from the installed app window ("Install page as app") open in the system default browser
// through the native helper; in a normal Chrome tab nothing changes. See native/install.sh.
(() => {
  // Any non-browser display mode counts (standalone, minimal-ui, window-controls-overlay, tabbed).
  // <html data-b48-force-app="1"> makes a normal tab behave like the app window (for testing).
  const standalone = () => {
    if (document.documentElement.dataset.b48ForceApp === '1') return true;
    try { return !window.top.matchMedia('(display-mode: browser)').matches; } catch (e) {
      return !matchMedia('(display-mode: browser)').matches;
    }
  };
  const isExternal = (href) => {
    try {
      const u = new URL(href, location.href);
      return (u.protocol === 'http:' || u.protocol === 'https:') && u.hostname !== location.hostname;
    } catch (e) { return false; }
  };
  // Result goes to <html data-b48-last-open> ("helper" | "tab: <reason>") for troubleshooting
  const openOutside = (href) => chrome.runtime.sendMessage({ type: 'b48:open-external', url: new URL(href, location.href).href }, (res) => {
    document.documentElement.dataset.b48LastOpen = res ? (res.via === 'helper' ? 'helper' : 'tab: ' + res.error) : 'no response';
  });

  const onClick = (e) => {
    if (e.defaultPrevented || (e.type === 'click' && e.button !== 0) || (e.type === 'auxclick' && e.button !== 1)) return;
    const a = e.target.closest && e.target.closest('a[href]');
    if (!a || a.hasAttribute('download') || !standalone() || !isExternal(a.href)) return;
    e.preventDefault();
    e.stopImmediatePropagation();
    openOutside(a.href);
  };
  document.addEventListener('click', onClick, true);
  document.addEventListener('auxclick', onClick, true);

  // window.open() from page scripts (relayed by main.js)
  window.addEventListener('message', (e) => {
    if (e.source === window && e.data && e.data.type === 'b48:open-external' && standalone() && isExternal(e.data.url)) {
      openOutside(e.data.url);
    }
  });
})();
