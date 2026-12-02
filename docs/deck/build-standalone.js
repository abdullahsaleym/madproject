// Builds docs/FindBack_Presentation.html: a single offline file from the
// deck sources (project/deck.css + project/slides/*.html) with images
// embedded, 3D scenes as iframes, and keyboard navigation.
// Usage: node docs/deck/build-standalone.js
const fs = require('fs');
const path = require('path');

const deckDir = path.join(__dirname, 'project');
const docs = path.join(__dirname, '..');
const deck = JSON.parse(fs.readFileSync(path.join(deckDir, 'deck.json'), 'utf8'));
const css = fs.readFileSync(path.join(deckDir, 'deck.css'), 'utf8');

// Uploaded asset ids → local source images.
const blobs = {
  '3fe1f6fc480e6dc0d9b39e9a31c43c90': 'showcase/screens/07-home.jpg',
  'f4c614c4bd8f3185cd94e9d95d939a22': 'showcase/screens/09-browse.jpg',
  '31df98e2ad8c22163af2eb300fffb70f': 'showcase/screens/11-form-lost.jpg',
  'ae3d0f87ebf1fa2cdf9d519c2be25dd0': 'showcase/screens/14-analysis-done.jpg',
  '84a9b598cde2c3bcc29be0b32e92908b': 'showcase/screens/15-matches.jpg',
  '0f4e3bba3559867f845b9faae0d5e4c2': 'showcase/screens/16-match.jpg',
  '66c0424109cf8b8091118d39a4c271e1': 'showcase/screens/18-verify.jpg',
  '680db299d78bc8ef59f699fe949624ef': 'showcase/screens/21-chat.jpg',
  'c142c3594517e6b697886fc18e91a646': 'showcase/screens/04-login.jpg',
  'e8ffa0bace8a378bc9af00e9b2a2bb3f': 'showcase/screens/13-analysis.jpg',
  '1be652dabf5557df7986f2662a4d6f82': 'showcase/screens/22-reports.jpg',
  '411df8a8a553ac49cf682c6f8b3959f5': 'showcase/logo.png',
};
const dataUri = (rel) => {
  const buf = fs.readFileSync(path.join(docs, rel));
  const mime = rel.endsWith('.png') ? 'image/png' : 'image/jpeg';
  return `data:${mime};base64,${buf.toString('base64')}`;
};

const icons = { Lightbulb: '💡', Key: '🔑', Database: '🗄️', Lock: '🔒', Lightning: '⚡' };
const escAttr = (s) => s.replace(/&/g, '&amp;').replace(/"/g, '&quot;');

function convert(html) {
  return html
    // Live 3D scenes → sandboxed iframes.
    .replace(/<x-embed style="([^"]*)">([\s\S]*?)<\/x-embed>/g,
      (_, style, page) => `<iframe class="embed" style="${style} border:0;" srcdoc="${escAttr(page)}"></iframe>`)
    // Images.
    .replace(/\/_blob\/([0-9a-f]{32})/g, (_, id) => (blobs[id] ? dataUri(blobs[id]) : ''))
    // Shapes and icons.
    .replace(/<x-shape kind="([a-z-]+)"([^>]*)><\/x-shape>/g,
      (_, kind, rest) => `<div data-shape="${kind}"${rest}></div>`)
    .replace(/<x-icon name="([A-Za-z]+)" style="([^"]*)"><\/x-icon>/g,
      (_, name, style) => `<span class="icon" style="${style}">${icons[name] || '•'}</span>`)
    // Speaker notes stay in the file but hidden.
    .replace(/<aside>/g, '<aside class="notes">');
}

// Only the current slide is displayed, so CSS counters can't number them:
// write each page number in.
const slides = deck.order
  .map((id, n) => convert(fs.readFileSync(path.join(deckDir, 'slides', `${id}.html`), 'utf8'))
    .replace(/<p class="num"([^>]*)><\/p>/, `<p class="pg"$1>${n + 1}</p>`))
  .join('\n');
const fontHref = Object.values(deck.faces)[0].href;

const page = `<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${deck.title}</title>
<link rel="stylesheet" href="${fontHref}">
<style>
* { margin: 0; box-sizing: border-box; }
html, body { height: 100%; background: #07060F; overflow: hidden; }
body { font: 32px/1.2 'Inter', Arial, sans-serif; }
#stage { position: absolute; left: 50%; top: 50%; width: 1920px; height: 1080px; transform-origin: 0 0; }
#stage > section { position: absolute; inset: 0; width: 1920px; height: 1080px; display: none; isolation: isolate; }
#stage > section.on { display: block; }
#stage > section > :not(.foot):not(iframe):not([data-shape]):not(aside) { position: relative; }
aside.notes { display: none !important; }
[data-shape] { display: block; }
[data-shape="ellipse"] { border-radius: 50%; }
[data-shape="arrow-right"] { clip-path: polygon(0 30%, 60% 30%, 60% 0, 100% 50%, 60% 100%, 60% 70%, 0 70%); flex: none; }
.icon { display: flex; align-items: center; justify-content: center; font-size: 44px; line-height: 1; flex: none; }
.embed { position: absolute; background: transparent; }
${css}
section { position: absolute; }
#hud { position: fixed; right: 18px; bottom: 14px; color: #8F8AB8; font: 14px Arial, sans-serif; opacity: .6; }
#help { position: fixed; left: 18px; bottom: 14px; color: #8F8AB8; font: 14px Arial, sans-serif; opacity: .6; }
@page { size: 1920px 1080px; margin: 0; }
@media print {
  html, body { overflow: visible; height: auto; background: none; }
  #stage { position: static; transform: none !important; width: 1920px; height: auto; }
  #stage > section { display: block !important; position: relative; break-after: page; }
  #stage > section * { animation: none !important; transition: none !important; }
  .fragment { opacity: 1 !important; transform: none !important; }
  #hud, #help { display: none; }
}
</style></head>
<body>
<div id="stage">
${slides}
</div>
<div id="help">← → or click to move · F for full screen</div>
<div id="hud"></div>
<script>
const stage = document.getElementById('stage');
const slides = [...stage.querySelectorAll(':scope > section')];
let i = 0, step = 0;
function fit() {
  const s = Math.min(innerWidth / 1920, innerHeight / 1080);
  stage.style.transform = 'scale(' + s + ') translate(-50%, -50%)';
}
function frags(n) { return [...slides[n].querySelectorAll('.fragment')]; }
function show(n, fromEnd) {
  slides.forEach((s, k) => s.classList.toggle('on', k === n));
  // Replay the arrival animations.
  const s = slides[n]; const clone = s.cloneNode(true); s.replaceWith(clone); slides[n] = clone;
  i = n; step = 0;
  frags(n).forEach((f) => f.classList.toggle('visible', !!fromEnd));
  if (fromEnd) step = frags(n).length;
  document.getElementById('hud').textContent = (n + 1) + ' / ' + slides.length;
}
function next() {
  const f = frags(i);
  if (step < f.length) { f[step++].classList.add('visible'); return; }
  if (i < slides.length - 1) show(i + 1);
}
function prev() {
  const f = frags(i);
  if (step > 0) { f[--step].classList.remove('visible'); return; }
  if (i > 0) show(i - 1, true);
}
addEventListener('keydown', (e) => {
  if (['ArrowRight', 'PageDown', ' ', 'Enter'].includes(e.key)) { e.preventDefault(); next(); }
  if (['ArrowLeft', 'PageUp', 'Backspace'].includes(e.key)) { e.preventDefault(); prev(); }
  if (e.key === 'Home') show(0);
  if (e.key === 'End') show(slides.length - 1);
  if (e.key === 'f' || e.key === 'F') document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen();
});
addEventListener('click', next);
addEventListener('resize', fit);
fit();
const start = parseInt(location.hash.slice(1), 10);
show(start >= 1 && start <= slides.length ? start - 1 : 0);
</script>
</body></html>
`;

const out = path.join(docs, 'FindBack_Presentation.html');
fs.writeFileSync(out, page);
console.log('wrote', out, Math.round(page.length / 1024), 'KB');
