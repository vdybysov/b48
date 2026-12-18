const DEFAULTS = { theme: true, render: true, send: true, quiet: false };
chrome.storage.sync.get(DEFAULTS, (s) => {
  for (const key of Object.keys(DEFAULTS)) {
    const box = document.getElementById(key);
    box.checked = s[key];
    box.addEventListener('change', () => chrome.storage.sync.set({ [key]: box.checked }));
  }
});

// Native helper status (links from the app window -> default browser)
chrome.runtime.sendMessage({ type: 'b48:helper-status' }, (res) => {
  const el = document.getElementById('helper');
  el.textContent = res && res.installed
    ? 'Ссылки из окна приложения открываются в браузере по умолчанию.'
    : 'Чтобы ссылки из окна приложения открывались в браузере по умолчанию, установите помощник: sh native/install.sh';
});
