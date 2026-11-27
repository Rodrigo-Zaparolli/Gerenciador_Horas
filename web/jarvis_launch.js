// Capture before Flutter starts. No authentication data or server calls.
(() => {
  let request = '';
  if (location.hash.startsWith('#jarvis=')) {
    const encoded = location.hash.slice(8);
    history.replaceState(null, '', location.pathname + location.search);
    try {
      if (!/^[A-Za-z0-9_-]{1,12000}$/.test(encoded)) throw Error('invalid');
      const bytes = Uint8Array.from(atob(encoded.replace(/-/g, '+').replace(/_/g, '/') + '='.repeat((4 - encoded.length % 4) % 4)), c => c.charCodeAt(0));
      const text = new TextDecoder('utf-8', {fatal:true}).decode(bytes);
      const value = JSON.parse(text);
      if (value.version !== 1 || !['hours','comment','email'].includes(value.action)) throw Error('invalid');
      request = text;
    } catch (_) { request = ''; }
  }
  window.jarvisTakeRequest = () => { const current = request; request = ''; return current; };
  window.jarvisHasRequest = () => request.length > 0;
})();
