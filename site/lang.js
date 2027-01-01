// Runs before the page is drawn: the language that was chosen, or the one of the browser.
(() => {
  let chosen;
  try { chosen = localStorage.getItem('lang'); } catch {}
  const asked = new URLSearchParams(location.search).get('lang');
  const lang = [asked, chosen, navigator.language.slice(0, 2)].find(l => l === 'en' || l === 'es') || 'en';
  document.documentElement.lang = lang;
})();
