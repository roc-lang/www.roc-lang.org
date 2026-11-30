// Light/dark toggle. Loaded as a blocking script after the stylesheets, so the
// chosen theme applies before the first paint.
//
// Rather than duplicating every dark-mode rule, the prefers-color-scheme media
// queries in all stylesheets (including the docs' compiler-generated styles.css)
// are flipped when the chosen theme differs from the system's.
(function () {
  const KEY = 'roc-theme';
  const systemDark = window.matchMedia('(prefers-color-scheme: dark)');
  const original = new WeakMap();

  function stored() {
    try {
      const t = localStorage.getItem(KEY);
      return t === 'light' || t === 'dark' ? t : null;
    } catch {
      return null;
    }
  }

  function swap(text) {
    return text.replace(/prefers-color-scheme:\s*(dark|light)/g, (_, s) =>
      'prefers-color-scheme: ' + (s === 'dark' ? 'light' : 'dark'));
  }

  function rewrite(rules, flip) {
    for (const rule of rules) {
      if (rule.media && rule.cssRules) {
        let text = original.get(rule);
        if (text === undefined) {
          text = rule.media.mediaText;
          original.set(rule, text);
        }
        if (text.includes('prefers-color-scheme')) {
          const wanted = flip ? swap(text) : text;
          if (rule.media.mediaText !== wanted) rule.media.mediaText = wanted;
        }
      }
      if (rule.cssRules) rewrite(rule.cssRules, flip);
    }
  }

  function current() {
    return stored() || (systemDark.matches ? 'dark' : 'light');
  }

  function apply() {
    const theme = current();
    const flip = theme !== (systemDark.matches ? 'dark' : 'light');
    for (const sheet of document.styleSheets) {
      try {
        rewrite(sheet.cssRules, flip);
      } catch {
        // Cross-origin sheet; nothing of ours to flip.
      }
    }
    const root = document.documentElement;
    root.dataset.theme = theme;
    root.style.colorScheme = theme;
    const button = document.getElementById('theme-toggle');
    if (button) {
      const next = theme === 'dark' ? 'light' : 'dark';
      button.setAttribute('aria-label', 'Switch to ' + next + ' theme');
      button.title = 'Switch to ' + next + ' theme';
    }
    document.dispatchEvent(new CustomEvent('roc-themechange', { detail: theme }));
  }

  function toggle() {
    const next = current() === 'dark' ? 'light' : 'dark';
    try {
      // Choosing the system's theme goes back to following the system.
      if (next === (systemDark.matches ? 'dark' : 'light')) localStorage.removeItem(KEY);
      else localStorage.setItem(KEY, next);
    } catch {}
    apply();
  }

  apply();
  systemDark.addEventListener('change', apply);
  // Another tab changed the theme.
  window.addEventListener('storage', (e) => {
    if (e.key === KEY) apply();
  });
  document.addEventListener('DOMContentLoaded', () => {
    apply();
    document.getElementById('theme-toggle')?.addEventListener('click', toggle);
  });
  // Stylesheets added after parsing.
  window.addEventListener('load', apply);
})();
