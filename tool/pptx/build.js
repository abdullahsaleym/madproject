// Builds docs/FindBack_Presentation.pptx – the group presentation (11 slides:
// cover, 3 slides per member, closing) with real PowerPoint 3D: 3D-rotated
// phones, bevelled icons, 3D transitions and staggered entrance animations.
// Usage (from tool/pptx): node build.js
const path = require('path');
const fs = require('fs');
const pptxgen = require('pptxgenjs');
const JSZip = require('jszip');

const ROOT = path.join(__dirname, '..', '..');
const SCREENS = path.join(ROOT, 'docs', 'showcase', 'screens');
const OUT = path.join(ROOT, 'docs', 'FindBack_Presentation_3D.pptx');

// ───────────────────────── palette & type
const K = {
  bg: '0E0B22', bg2: '17123A', card: '1F1A48', card2: '272157', line: '3A3370',
  ink: 'F3F1FF', soft: 'C9C5E6', mute: '9C97C4',
  vio: '8C7CFF', pink: 'FF6FA8', gold: 'FFC857', green: '34D399', sky: '38BDF8', orange: 'FB923C',
};
const HEAD = 'Segoe UI Semibold';
const BODY = 'Segoe UI';
const EMOJI = 'Segoe UI Emoji';

const pres = new pptxgen();
pres.layout = 'LAYOUT_WIDE'; // 13.333 x 7.5 in
pres.title = 'FindBack – AI-powered campus lost and found';
pres.author = 'Abdullah Saleem, Abdul Wahab, Manzer Bibi';
pres.company = 'Bahria University Islamabad';
pres.theme = { headFontFace: HEAD, bodyFontFace: BODY };

// ───────────────────────── backgrounds (SVG glows rendered to PNG by Chrome)
function bgSvg(glows, base1 = K.bg, base2 = K.bg2) {
  const g = glows.map((o, i) => `
    <radialGradient id="g${i}" cx="${o.x}" cy="${o.y}" r="${o.r}" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#${o.c}" stop-opacity="${o.a}"/>
      <stop offset="1" stop-color="#${o.c}" stop-opacity="0"/>
    </radialGradient>`).join('');
  const rects = glows.map((_, i) => `<rect width="1920" height="1080" fill="url(#g${i})"/>`).join('');
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="1080" viewBox="0 0 1920 1080">
  <defs><linearGradient id="base" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#${base1}"/><stop offset="1" stop-color="#${base2}"/></linearGradient>${g}</defs>
  <rect width="1920" height="1080" fill="url(#base)"/>${rects}</svg>`;
}
const BG_DIR = path.join(__dirname, 'bg');
fs.mkdirSync(BG_DIR, { recursive: true });
let bgCount = 0;
function bgPng(svg) {
  const name = `bg${++bgCount}`;
  const html = path.join(BG_DIR, `${name}.html`);
  const png = path.join(BG_DIR, `${name}.png`);
  if (fs.existsSync(png) && fs.existsSync(html) && fs.readFileSync(html, 'utf8').includes(svg)) return png;
  fs.writeFileSync(html, `<!doctype html><html><body style="margin:0;overflow:hidden">${svg}</body></html>`);
  require('child_process').execFileSync('C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe', [
    '--headless=new', '--disable-gpu', '--hide-scrollbars',
    `--user-data-dir=${path.join(process.env.TEMP, 'fb-chrome-shot')}`,
    '--window-size=1920,1080', `--screenshot=${png}`, 'file:///' + html.replace(/\\/g, '/'),
  ], { stdio: 'ignore' });
  return png;
}
const BG_HERO = bgPng(bgSvg([
  { x: 1450, y: 300, r: 700, c: '7B6BFF', a: 0.55 },
  { x: 1750, y: 950, r: 600, c: 'FF6FA8', a: 0.38 },
  { x: 150, y: 1050, r: 500, c: '38BDF8', a: 0.18 },
]));
const BG_A = bgPng(bgSvg([
  { x: 1800, y: 80, r: 650, c: '7B6BFF', a: 0.32 },
  { x: 100, y: 1080, r: 600, c: 'FF6FA8', a: 0.18 },
]));
const BG_B = bgPng(bgSvg([
  { x: 120, y: 60, r: 650, c: 'FF6FA8', a: 0.22 },
  { x: 1820, y: 1050, r: 700, c: '7B6BFF', a: 0.32 },
], '0C0A1E', '151036'));
const BG_END = bgPng(bgSvg([
  { x: 400, y: 200, r: 900, c: 'FF6FA8', a: 0.5 },
  { x: 1600, y: 900, r: 900, c: '38BDF8', a: 0.25 },
], '5B4CF5', 'A23CD6'));

// ───────────────────────── layouts
pres.defineSlideMaster({ title: 'HERO', background: { path: BG_HERO }, objects: [] });
for (const [name, bg] of [['CONTENT_A', BG_A], ['CONTENT_B', BG_B]]) {
  pres.defineSlideMaster({
    title: name,
    background: { path: bg },
    margin: [0.5, 0.6, 0.5, 0.6],
    objects: [
      { text: { text: 'FindBack · AI campus lost & found', options: { x: 0.6, y: 6.98, w: 6, h: 0.3, fontFace: BODY, fontSize: 10, color: K.mute, margin: 0 } } },
      {
        placeholder: {
          options: {
            name: 'title', type: 'title', x: 0.6, y: 0.78, w: 12.1, h: 0.85,
            fontFace: HEAD, fontSize: 34, color: K.ink, bold: false, margin: 0, valign: 'middle', align: 'left',
          },
          text: 'Title',
        },
      },
    ],
    slideNumber: { x: 12.25, y: 6.95, w: 0.5, h: 0.3, fontFace: BODY, fontSize: 10, color: K.mute, align: 'right' },
  });
}
pres.defineSlideMaster({ title: 'END', background: { path: BG_END }, objects: [] });

// ───────────────────────── animation grouping
// Every object drawn while `group(n, kind)` is active gets an objectName like
// "a3z:Card". After writing, those names become PowerPoint entrance
// animations: group 1 first, then 2, … (z = zoom in, otherwise float up).
let ANIM = null;
function group(n, kind = '') { ANIM = n == null ? null : { n, kind }; }
const nm = (base) => (ANIM ? `a${ANIM.n}${ANIM.kind}:${base}` : base);

// ───────────────────────── helpers
const img = (name) => path.join(SCREENS, name);
const shadow = (blur = 22, offset = 8, opacity = 0.5) => ({ type: 'outer', color: '05030F', blur, offset, angle: 90, opacity });

function text(slide, t, o) {
  slide.addText(t, { fontFace: BODY, color: K.soft, fontSize: 15, margin: 0, isTextBox: true, ...o, objectName: nm(o.objectName ?? 'Text') });
}
function shape(slide, type, o) {
  slide.addShape(type, { ...o, objectName: nm(o.objectName ?? 'Shape') });
}

function tag(slide, label) {
  const w = label.length * 0.1 + 0.5;
  shape(slide, pres.shapes.ROUNDED_RECTANGLE, { x: 0.6, y: 0.32, w, h: 0.36, rectRadius: 0.18, fill: { color: K.vio, transparency: 78 }, line: { color: K.vio, width: 1, transparency: 35 }, objectName: 'Presenter tag' });
  text(slide, label.toUpperCase(), { x: 0.6, y: 0.32, w, h: 0.36, align: 'center', valign: 'middle', fontFace: HEAD, fontSize: 10.5, charSpacing: 2, color: K.ink });
}

function card(slide, x, y, w, h, o = {}) {
  shape(slide, pres.shapes.ROUNDED_RECTANGLE, {
    x, y, w, h, rectRadius: o.r ?? 0.18,
    fill: { color: o.fill ?? K.card, transparency: o.t ?? 18 },
    line: { color: o.line ?? K.line, width: 1 },
    shadow: shadow(o.blur ?? 24, o.off ?? 8, o.op ?? 0.5),
    objectName: 'Card',
  });
}

/** Bevelled 3D icon button (the 3D is added after writing: name "Icon3D"). */
function icon(slide, emoji, x, y, d, color) {
  shape(slide, pres.shapes.OVAL, {
    x, y, w: d, h: d, fill: { color }, line: { color, width: 0 },
    shadow: { type: 'outer', color, blur: 18, offset: 0, angle: 90, opacity: 0.55 },
    objectName: 'Icon3D',
  });
  text(slide, emoji, { x, y, w: d, h: d, align: 'center', valign: 'middle', fontFace: EMOJI, fontSize: Math.round(d * 30), color: K.ink });
}

/** Numbered 3D badge. */
function badge(slide, n, x, y, d, color) {
  shape(slide, pres.shapes.ROUNDED_RECTANGLE, { x, y, w: d, h: d, rectRadius: d * 0.24, fill: { color }, line: { color, width: 0 }, shadow: { type: 'outer', color, blur: 16, offset: 0, angle: 90, opacity: 0.6 }, objectName: 'Icon3D' });
  text(slide, `${n}`, { x, y, w: d, h: d, align: 'center', valign: 'middle', fontFace: HEAD, fontSize: Math.round(d * 30), color: 'FFFFFF' });
}

/**
 * Phone: the real screen as a picture that becomes a 3D-rotated rounded
 * "device" after writing (bezel, bevel, perspective, shadow, optional
 * reflection). ry = turn around the vertical axis in degrees.
 */
function phone(slide, file, x, y, h, ry = 0, label = 'App screen', reflect = false) {
  const w = h * (750 / 1624);
  slide.addImage({ path: img(file), x, y, w, h, altText: label, objectName: nm(`Screen|ry=${ry}|rf=${reflect ? 1 : 0}`) });
}

function caption(slide, t, x, y, w) {
  text(slide, t, { x, y, w, h: 0.32, align: 'center', fontSize: 12.5, color: K.soft, fontFace: HEAD });
}
function arrow(slide, x, y, w, color = K.vio) {
  shape(slide, pres.shapes.RIGHT_ARROW, { x, y, w, h: 0.32, fill: { color }, line: { color, width: 0 }, objectName: 'Arrow' });
}
function bullets(slide, items, o) {
  slide.addText(items.map((t, i) => ({ text: t, options: { bullet: { indent: 14 }, breakLine: i < items.length - 1 } })),
    { fontFace: BODY, fontSize: 14, color: K.soft, paraSpaceAfter: 6, margin: 0, isTextBox: true, valign: 'top', ...o, objectName: nm('Bullets') });
}
function eyebrow(slide, t, x, y, w, color = K.vio) {
  text(slide, t, { x, y, w, h: 0.3, fontFace: HEAD, fontSize: 11, charSpacing: 2, color });
}

const SECTIONS = { intro: 'Introduction', p1: 'Part 1 · Firebase, Auth & Security', p2: 'Part 2 · Flutter Frontend', p3: 'Part 3 · AI, Matching & Logic', end: 'Wrap-up' };
const transitions = [];
function addSlide(master, section, transition) {
  transitions.push(transition);
  group(null);
  return pres.addSlide({ masterName: master, sectionTitle: section });
}

// ═════════════════════════ 1 · COVER
pres.addSection({ title: SECTIONS.intro });
{
  const s = addSlide('HERO', SECTIONS.intro, 'fade');
  group(1);
  s.addImage({ path: path.join(ROOT, 'docs', 'showcase', 'logo.png'), x: 0.75, y: 0.8, w: 0.95, h: 0.95, altText: 'FindBack logo', objectName: nm('Logo') });
  eyebrow(s, 'MOBILE APPLICATION DEVELOPMENT  ·  BS-IT 6 (A)  ·  BAHRIA UNIVERSITY ISLAMABAD', 0.75, 2.0, 6.6);
  group(2);
  s.addText([{ text: 'Find', options: { color: K.ink } }, { text: 'Back', options: { color: K.pink } }],
    { x: 0.7, y: 2.35, w: 6.5, h: 1.45, fontFace: HEAD, fontSize: 88, margin: 0, isTextBox: true, bold: true, objectName: nm('Wordmark') });
  group(3);
  text(s, 'An AI-powered lost & found app for our campus. It matches lost and found items automatically and makes owners prove an item is theirs before anyone meets.',
    { x: 0.75, y: 3.85, w: 6.0, h: 1.0, fontSize: 17 });
  group(4);
  [['Abdullah Saleem', '01-135241-003', 'Firebase, Auth & Security', K.sky],
    ['Abdul Wahab', '01-135241-001', 'Flutter Frontend', K.orange],
    ['Manzer Bibi', '01-135241-026', 'AI, Matching & Logic', K.vio]].forEach(([n, roll, role, c], i) => {
    const x = 0.75 + i * 2.05;
    card(s, x, 5.1, 1.92, 1.15, { t: 25 });
    shape(s, pres.shapes.OVAL, { x: x + 0.16, y: 5.24, w: 0.16, h: 0.16, fill: { color: c }, line: { color: c, width: 0 } });
    text(s, n, { x: x + 0.4, y: 5.18, w: 1.45, h: 0.3, fontFace: HEAD, fontSize: 12.5, color: K.ink });
    text(s, roll, { x: x + 0.16, y: 5.5, w: 1.7, h: 0.25, fontSize: 10, color: K.mute });
    text(s, role, { x: x + 0.16, y: 5.75, w: 1.7, h: 0.4, fontSize: 10.5 });
  });
  text(s, 'Instructor: Muhammad Saqlain', { x: 0.75, y: 6.75, w: 5, h: 0.3, fontSize: 11, color: K.mute });
  // 3D fan of phones.
  group(2, 'z');
  phone(s, '04-login.jpg', 7.45, 1.45, 4.3, 32, 'Sign-in screen', true);
  phone(s, '15-matches.jpg', 10.95, 1.45, 4.3, -32, 'Ranked matches screen', true);
  group(3, 'z');
  phone(s, '07-home.jpg', 9.1, 0.9, 5.1, 0, 'Home screen', true);
  s.addNotes('Any member opens (suggested: Abdullah). FindBack is an AI-powered lost and found app for our campus. Introduce the team: Abdullah built Firebase, authentication and the security rules; Abdul Wahab built the Flutter app; Manzer built the AI, matching and backend logic. Each of us presents three slides on our own part.');
}

// ═════════════════════════ PART 1 · ABDULLAH
pres.addSection({ title: SECTIONS.p1 });

// 2 · Problem → solution
{
  const s = addSlide('CONTENT_B', SECTIONS.p1, 'gallery');
  tag(s, 'Part 1 · Abdullah Saleem');
  s.addText('Lost & found on campus is broken', { placeholder: 'title' });
  [['📌', 'Scattered posts', 'Lost items end up on notice boards and in WhatsApp groups – a lost post and a found post often never meet.'],
    ['🔍', 'Manual searching', 'Owners scroll through every post hoping to spot their item, and usually give up after a day or two.'],
    ['⚠️', 'Fake claims', 'Anyone can say “that’s mine”. A public photo shows a scammer exactly what to describe.']].forEach(([e, t, d], i) => {
    group(1 + i);
    const y = 1.95 + i * 1.5;
    card(s, 0.6, y, 5.6, 1.3);
    icon(s, e, 0.85, y + 0.3, 0.7, K.pink);
    text(s, t, { x: 1.8, y: y + 0.2, w: 4.2, h: 0.35, fontFace: HEAD, fontSize: 17, color: K.ink });
    text(s, d, { x: 1.8, y: y + 0.55, w: 4.2, h: 0.65, fontSize: 12.5 });
  });
  group(4, 'z');
  card(s, 6.6, 1.95, 6.13, 4.3, { fill: '2A1F63', t: 5, line: K.vio });
  eyebrow(s, 'OUR SOLUTION', 6.95, 2.2, 5);
  text(s, 'FindBack matches lost and found reports with AI – and makes owners prove it’s theirs.', { x: 6.95, y: 2.5, w: 5.5, h: 0.95, fontFace: HEAD, fontSize: 19, color: K.ink });
  [['🤖', 'AI reads photos', 'category, colour, brand, features'], ['🎯', 'Smart matching', '7 factors incl. place & time'],
    ['🛡️', 'Verified claims', 'secret question + finder approval'], ['💬', 'Live chat', 'arrange the hand-back safely']].forEach(([e, t, d], i) => {
    group(5 + i);
    const x = 6.95 + (i % 2) * 2.85, y = 3.65 + Math.floor(i / 2) * 1.2;
    icon(s, e, x, y, 0.58, K.vio);
    text(s, t, { x: x + 0.72, y: y - 0.02, w: 2.05, h: 0.32, fontFace: HEAD, fontSize: 13.5, color: K.ink });
    text(s, d, { x: x + 0.72, y: y + 0.3, w: 2.05, h: 0.5, fontSize: 11.5 });
  });
  s.addNotes('Abdullah: Today lost and found means notice boards and WhatsApp groups. Posts are scattered, people search by hand, and anyone can claim an item – a public photo even tells a scammer what to say. FindBack fixes all three: AI reads the photos, a matching algorithm finds likely pairs, claims are verified before contact, and a live chat arranges the hand-back.');
}

// 3 · Architecture + data privacy
{
  const s = addSlide('CONTENT_A', SECTIONS.p1, 'rotate');
  tag(s, 'Part 1 · Abdullah Saleem');
  s.addText('Serverless on Firebase, private by design', { placeholder: 'title' });
  [['📱', 'Flutter app', K.orange, ['24+ screens, Material 3', 'StreamBuilder → live UI', 'Android · iOS · Web']],
    ['⚙️', 'Services layer', K.vio, ['Report pipeline & Gemini', '7-factor matching', 'Claims, chat, notifications']],
    ['🔥', 'Firebase', K.sky, ['Authentication', 'Firestore (real-time) + Rules', 'AI Logic → Gemini']]].forEach(([e, t, c, items], i) => {
    group(1 + i, 'z');
    const x = 0.6 + i * 4.2;
    card(s, x, 1.95, 3.7, 2.55);
    icon(s, e, x + 0.3, 2.2, 0.68, c);
    text(s, t, { x: x + 1.15, y: 2.32, w: 2.4, h: 0.45, fontFace: HEAD, fontSize: 18.5, color: K.ink });
    bullets(s, items, { x: x + 0.35, y: 3.1, w: 3.15, h: 1.3, fontSize: 13 });
    if (i < 2) arrow(s, x + 3.77, 3.05, 0.36, c);
  });
  group(4);
  eyebrow(s, 'WHAT EACH PART OF A REPORT REVEALS', 0.6, 4.75, 8, K.pink);
  [['🌐', 'Public card', 'title, category, place, time, status', 'any signed-in user', K.sky],
    ['🔒', 'Private details', 'description + thumbnail', 'owner + approved claimant', K.pink],
    ['🗝️', 'Secret answer', 'the finder’s expected answer', 'owner only – checked by rules', K.gold],
    ['🖼️', 'Photos', 'compressed JPEGs in Firestore', 'lost: public · found: approved only', K.green]].forEach(([e, t, what, who, c], i) => {
    group(5 + i);
    const x = 0.6 + i * 3.08;
    card(s, x, 5.1, 2.85, 1.6, { fill: K.card2, t: 15 });
    icon(s, e, x + 0.2, 5.25, 0.5, c);
    text(s, t, { x: x + 0.82, y: 5.3, w: 1.95, h: 0.35, fontFace: HEAD, fontSize: 14, color: K.ink });
    text(s, what, { x: x + 0.2, y: 5.83, w: 2.5, h: 0.32, fontSize: 11.5 });
    text(s, who, { x: x + 0.2, y: 6.15, w: 2.5, h: 0.45, fontSize: 11.5, color: c });
  });
  s.addNotes('Abdullah: Three layers – the Flutter app, our services, and Firebase, which gives us authentication, a real-time database, server-side security rules and AI Logic for Gemini. We run no server of our own and it costs nothing on the free Spark plan; Firestore pushes changes to every phone in under a second, which is how chat works. Each report is split by privacy: a public card anyone can browse, private details for the owner and the approved claimant, a secret answer only the finder can read, and photos that are public for lost items but private for found items.');
}

// 4 · Security
{
  const s = addSlide('CONTENT_B', SECTIONS.p1, 'rotate');
  tag(s, 'Part 1 · Abdullah Saleem');
  s.addText('Four locks against fake claims', { placeholder: 'title' });
  [['Hidden details', 'Found photos, description and AI details stay private, so nobody can copy them into a fake report.'],
    ['Server-checked question', 'The claim must contain the finder’s answer. Firestore rules compare them – the answer never reaches the claimant.'],
    ['3 tries per person', 'One claim per person per item (claimantId_foundId), so a second lost report can’t reset the attempts.'],
    ['Finder approves', 'The finder reviews the claimant’s own lost report and answer, then approves – only then does the chat open.']].forEach(([t, d], i) => {
    group(1 + i);
    const x = 0.6 + (i % 2) * 4.45, y = 1.95 + Math.floor(i / 2) * 2.35;
    card(s, x, y, 4.2, 2.15);
    badge(s, i + 1, x + 0.3, y + 0.3, 0.62, K.vio);
    text(s, t, { x: x + 1.1, y: y + 0.38, w: 2.95, h: 0.45, fontFace: HEAD, fontSize: 16.5, color: K.ink });
    text(s, d, { x: x + 0.3, y: y + 1.05, w: 3.65, h: 1.0, fontSize: 12.5 });
  });
  group(5);
  text(s, 'Rule:  claimAnswer.matches(".* " + expectedAnswer() + " .*")', { x: 0.6, y: 6.68, w: 8.6, h: 0.3, fontFace: 'Consolas', fontSize: 11, color: K.gold });
  group(2, 'z');
  phone(s, '18-verify.jpg', 10.25, 1.4, 4.95, -26, 'Verify ownership screen');
  s.addNotes('Abdullah: Fake claims are the biggest risk, so we use four locks. One: a found item’s details are private. Two: the claimant must answer the finder’s secret question; the security rule at the bottom compares the claim with the finder’s private answer on Google’s servers, so the answer is never sent to the claimant’s phone. Three: three attempts per person per item – the match ID is the claimant’s user ID plus the found item, so a second lost report doesn’t give new tries. Four: the finder reviews the claimant’s own report and approves before any contact. Now Abdul Wahab will show the app.');
}

// ═════════════════════════ PART 2 · ABDUL WAHAB
pres.addSection({ title: SECTIONS.p2 });

// 5 · App tour + engineering
{
  const s = addSlide('CONTENT_A', SECTIONS.p2, 'gallery');
  tag(s, 'Part 2 · Abdul Wahab');
  s.addText('One Flutter app, 24+ screens', { placeholder: 'title' });
  group(1);
  text(s, 'One Dart codebase builds Android, iOS and the web, on one Material 3 design system that updates live from Firestore.', { x: 0.6, y: 1.75, w: 3.85, h: 1.0, fontSize: 14.5 });
  [['🧭', 'Navigation', 'named routes + IndexedStack tabs'], ['🔄', 'Live state', 'setState + StreamBuilder'],
    ['🎨', 'Design system', 'AppTheme + 15 reusable widgets'], ['🖼️', 'Photos', 'picked, compressed in an isolate']].forEach(([e, t, d], i) => {
    group(2 + i);
    const y = 2.95 + i * 0.88;
    icon(s, e, 0.6, y, 0.6, K.orange);
    text(s, t, { x: 1.35, y: y - 0.02, w: 3.1, h: 0.32, fontFace: HEAD, fontSize: 14.5, color: K.ink });
    text(s, d, { x: 1.35, y: y + 0.29, w: 3.1, h: 0.3, fontSize: 12 });
  });
  [['09-browse.jpg', 'Browse & search', 24], ['07-home.jpg', 'Home', 8], ['22-reports.jpg', 'My reports', -8], ['20-chats.jpg', 'Chats', -24]].forEach(([f, c, ry], i) => {
    group(2 + i, 'z');
    const x = 5.0 + i * 1.95;
    phone(s, f, x, i === 1 || i === 2 ? 1.6 : 1.9, 4.05, ry, c);
    caption(s, c, x - 0.15, 6.4, 2.2);
  });
  s.addNotes('Abdul Wahab: The whole app is one Flutter codebase for Android, iOS and the web. These are the real screens: Home with the AI match banner and stats, Browse to search the public board, My Reports to track every item, and Chats. Navigation uses named routes and an IndexedStack bottom bar so tabs keep their state; screens update live through StreamBuilder; one theme file and reusable widgets keep the design consistent; and photos are compressed in a background isolate so the app stays smooth.');
}

// 6 · Reporting flow
{
  const s = addSlide('CONTENT_B', SECTIONS.p2, 'rotate');
  tag(s, 'Part 2 · Abdul Wahab');
  s.addText('Reporting an item in under a minute', { placeholder: 'title' });
  [['11-form-lost.jpg', '1 · Fill the form', 'Up to 3 photos, category grid, details, place and time. Finders add a secret question.', 18],
    ['13-analysis.jpg', '2 · AI pipeline runs', 'Live steps: preparing photos → Gemini → comparing → ranking matches.', 0],
    ['14-analysis-done.jpg', '3 · Result', 'What Gemini extracted, and how many potential matches were found.', -18]].forEach(([f, t, d, ry], i) => {
    const x = 0.6 + i * 4.2;
    group(1 + i * 2, 'z');
    phone(s, f, x + 0.25, 1.85, 3.55, ry, t);
    group(2 + i * 2);
    card(s, x + 1.95, 2.35, 2.05, 2.75, { t: 22 });
    text(s, t, { x: x + 2.1, y: 2.5, w: 1.8, h: 0.6, fontFace: HEAD, fontSize: 14, color: K.ink });
    text(s, d, { x: x + 2.1, y: 3.15, w: 1.8, h: 1.9, fontSize: 11.5 });
    if (i < 2) arrow(s, x + 4.02, 3.55, 0.3, i ? K.pink : K.vio);
  });
  group(7);
  card(s, 0.6, 5.85, 12.13, 0.85, { fill: K.card2, t: 15 });
  text(s, '📸  Photos are resized to ≤ 900 px (≈150 KB) plus a 220 px thumbnail in a background isolate.     ✅  Every field is validated with GlobalKey<FormState> before anything is sent.',
    { x: 0.85, y: 5.9, w: 11.7, h: 0.75, valign: 'middle', fontSize: 12.5, color: K.ink });
  s.addNotes('Abdul Wahab: One form handles lost and found. The user adds up to three photos, picks a category, writes details and sets the place and time; a finder also sets a secret question. On submit, the AI analysis screen shows the real pipeline step by step, then what Gemini found and how many matches there are. Photos are compressed on the phone in a background isolate, and every field is validated first.');
}

// 7 · Match → verify → chat
{
  const s = addSlide('CONTENT_A', SECTIONS.p2, 'rotate');
  tag(s, 'Part 2 · Abdul Wahab');
  s.addText('From match to hand-back', { placeholder: 'title' });
  [['15-matches.jpg', 'Ranked matches', 'strong ≥ 80% · possible ≥ 60%', K.vio, 18],
    ['16-match.jpg', '“Why this match?”', 'every factor shown as a bar', K.sky, 6],
    ['18-verify.jpg', 'Prove it’s yours', '3 attempts, checked on server', K.pink, -6],
    ['21-chat.jpg', 'Chat → Returned', 'opens after the finder approves', K.green, -18]].forEach(([f, t, d, c, ry], i) => {
    group(1 + i, 'z');
    const x = 0.95 + i * 3.05;
    phone(s, f, x, 1.8, 3.75, ry, t);
    badge(s, i + 1, x - 0.25, 1.55, 0.5, c);
    text(s, t, { x: x - 0.3, y: 5.85, w: 2.35, h: 0.32, align: 'center', fontFace: HEAD, fontSize: 14, color: K.ink });
    text(s, d, { x: x - 0.3, y: 6.17, w: 2.35, h: 0.3, align: 'center', fontSize: 11.5 });
    if (i < 3) arrow(s, x + 1.97, 3.55, 0.45, c);
  });
  s.addNotes('Abdul Wahab: The owner sees matches ranked by score and opens one to see why it matched – every factor is a bar. They answer the finder’s question; a correct answer goes to the finder, who reviews the claim on the Claim Review screen and approves it. Then the chat opens and updates live. When they meet, either person taps Returned: both reports are resolved and a success story appears on the home screen. Now Manzer will explain the AI and matching.');
}

// ═════════════════════════ PART 3 · MANZER
pres.addSection({ title: SECTIONS.p3 });

// 8 · Gemini
{
  const s = addSlide('CONTENT_B', SECTIONS.p3, 'gallery');
  tag(s, 'Part 3 · Manzer Bibi');
  s.addText('Gemini reads the photo', { placeholder: 'title' });
  group(1);
  card(s, 0.6, 1.95, 3.3, 2.9);
  eyebrow(s, 'INPUT', 0.88, 2.15, 2.8, K.pink);
  text(s, 'Photo + words', { x: 0.88, y: 2.45, w: 2.8, h: 0.45, fontFace: HEAD, fontSize: 18, color: K.ink });
  text(s, 'Up to 2 compressed photos, plus the title, the chosen category and the description.', { x: 0.88, y: 3.0, w: 2.8, h: 1.0, fontSize: 12.5 });
  text(s, 'Test: “shoe”, category Other', { x: 0.88, y: 4.1, w: 2.8, h: 0.5, fontSize: 12.5, color: K.ink });
  group(2, 'z');
  arrow(s, 4.05, 3.25, 0.45, K.vio);
  shape(s, pres.shapes.OVAL, { x: 4.7, y: 2.3, w: 2.2, h: 2.2, fill: { color: '9B5CF0' }, line: { color: 'C9BFFF', width: 1.5 }, shadow: { type: 'outer', color: '8C7CFF', blur: 50, offset: 0, angle: 90, opacity: 0.8 }, objectName: 'Icon3D' });
  text(s, '⚡', { x: 4.7, y: 2.75, w: 2.2, h: 0.6, align: 'center', fontFace: EMOJI, fontSize: 30 });
  text(s, 'Gemini', { x: 4.7, y: 3.35, w: 2.2, h: 0.45, align: 'center', fontFace: HEAD, fontSize: 20, color: 'FFFFFF' });
  text(s, '3.5 Flash-Lite', { x: 4.7, y: 3.75, w: 2.2, h: 0.3, align: 'center', fontSize: 11, color: 'EDE9FF' });
  group(3);
  arrow(s, 7.05, 3.25, 0.45, K.pink);
  card(s, 7.65, 1.95, 5.08, 2.9, { fill: '2A1F63', t: 5, line: K.vio });
  eyebrow(s, 'OUTPUT · JSON SCHEMA', 7.95, 2.15, 4.5, K.pink);
  const out = [['category', 'Clothing'], ['color', 'White / Black'], ['brand', 'Puma'], ['features', 'black stripe logo, lace up']];
  s.addText(out.flatMap(([k, v], i) => [{ text: `${k}: `, options: { color: K.vio } }, { text: v, options: { color: K.gold, breakLine: i < out.length - 1 } }]),
    { x: 7.95, y: 2.55, w: 4.6, h: 1.45, fontFace: 'Consolas', fontSize: 14.5, margin: 0, isTextBox: true, paraSpaceAfter: 4, objectName: nm('JSON') });
  text(s, 'Brand and features came from the photo – the user never typed them.', { x: 7.95, y: 4.1, w: 4.6, h: 0.55, fontSize: 12, color: K.ink });
  group(4);
  eyebrow(s, 'PROTECTING THE FREE QUOTA', 0.6, 5.15, 6);
  [['Flash-Lite', 'largest free quota'], ['≤ 2 photos', 'per request, compressed'], ['5 s apart', 'stays under the per-minute limit'],
    ['1 retry', 'when Google is busy'], ['40 calls', 'cap per app session'], ['Fallback', 'text extraction – never stuck']].forEach(([v, l], i) => {
    group(5 + Math.floor(i / 2));
    const x = 0.6 + i * 2.04;
    card(s, x, 5.5, 1.88, 1.2, { fill: K.card2, t: 15 });
    text(s, v, { x: x + 0.15, y: 5.6, w: 1.6, h: 0.42, fontFace: HEAD, fontSize: 15.5, color: K.ink });
    text(s, l, { x: x + 0.15, y: 6.02, w: 1.6, h: 0.6, fontSize: 10.5 });
  });
  s.addNotes('Manzer: Stage one of our AI. We send up to two compressed photos and the text to Gemini 3.5 Flash-Lite through Firebase AI Logic, with a JSON schema so it must answer with one of our ten categories, a colour, a brand and up to five features. In our live test it read the brand Puma and a black stripe logo straight from a shoe photo, and because the user chose Other, the app adopted Gemini’s category, Clothing. To protect the free quota we use the model with the largest quota, at most two photos, five seconds between calls, one retry, a cap per session, and a text-based fallback so a report never gets stuck.');
}

// 9 · Matching (chart + iPhone example)
{
  const s = addSlide('CONTENT_A', SECTIONS.p3, 'rotate');
  tag(s, 'Part 3 · Manzer Bibi');
  s.addText('Seven factors, weighted by item kind', { placeholder: 'title' });
  group(1, 'z');
  card(s, 0.6, 1.95, 4.4, 1.35, { fill: '2A1F63', t: 5, line: K.vio });
  text(s, 'score = Σ factor × weight', { x: 0.88, y: 2.08, w: 3.9, h: 0.55, fontFace: HEAD, fontSize: 21, color: K.ink });
  text(s, 'Each factor scores 0–1. Saved from 40%, strong match from 80%.', { x: 0.88, y: 2.65, w: 3.9, h: 0.55, fontSize: 12.5 });
  group(2);
  card(s, 0.6, 3.5, 4.4, 3.2);
  eyebrow(s, 'IDENTICAL IPHONE 13s', 0.88, 3.68, 3.9, K.pink);
  text(s, 'Lost: Library, 2 pm. Two found phones look exactly the same:', { x: 0.88, y: 3.98, w: 3.9, h: 0.5, fontSize: 12, color: K.ink });
  [['Library, 3 pm', 'location 1.0 · time 1.0', K.green], ['Sports Complex, 8 days earlier', 'location 0 · time 0', K.pink]].forEach(([t, d, c], i) => {
    group(3 + i);
    const y = 4.6 + i * 0.82;
    shape(s, pres.shapes.ROUNDED_RECTANGLE, { x: 0.88, y, w: 3.85, h: 0.68, rectRadius: 0.12, fill: { color: K.card2, transparency: 5 }, line: { color: c, width: 1 } });
    text(s, t, { x: 1.05, y: y + 0.06, w: 3.6, h: 0.3, fontFace: HEAD, fontSize: 12.5, color: K.ink });
    text(s, d, { x: 1.05, y: y + 0.35, w: 3.6, h: 0.28, fontSize: 11.5, color: c });
  });
  group(5);
  text(s, '→ the right phone ranks 35 points higher (place 0.20 + time 0.15)', { x: 0.88, y: 6.25, w: 3.95, h: 0.35, fontSize: 11.5, color: K.gold });
  group(null);
  const factors = ['Category', 'Colour', 'Brand', 'Features', 'Description', 'Location', 'Time'];
  s.addChart(pres.charts.BAR, [
    { name: 'Distinctive (bags, clothes)', labels: factors, values: [0.18, 0.17, 0.15, 0.20, 0.10, 0.10, 0.10] },
    { name: 'Look-alike (phones, electronics)', labels: factors, values: [0.15, 0.10, 0.10, 0.15, 0.15, 0.20, 0.15] },
    { name: 'Generic (keys, wallets, ID)', labels: factors, values: [0.15, 0.05, 0.05, 0.10, 0.25, 0.20, 0.20] },
  ], {
    x: 5.3, y: 1.85, w: 7.45, h: 4.9, barDir: 'col', barGrouping: 'clustered', barGapWidthPct: 60,
    chartColors: [K.vio, K.pink, K.gold],
    showTitle: true, title: 'Weight of each factor by item kind', titleColor: K.ink, titleFontSize: 14, titleFontFace: '+mj-lt',
    showLegend: true, legendPos: 'b', legendColor: K.soft, legendFontSize: 11, legendFontFace: '+mn-lt',
    catAxisLabelColor: K.soft, catAxisLabelFontSize: 11, catAxisLabelFontFace: '+mn-lt',
    valAxisLabelColor: K.mute, valAxisLabelFontSize: 10, valAxisLabelFontFace: '+mn-lt',
    valAxisMaxVal: 0.3, valAxisLabelFormatCode: '0.00', valAxisMajorUnit: 0.05,
    valGridLine: { color: '3A3370', size: 0.5 }, catGridLine: { style: 'none' },
    showValue: false,
  });
  s.addNotes('Manzer: Stage two is matching. For every lost and found pair we score seven factors from zero to one and add them up with weights. The chart shows how the weights change with the kind of item: appearance matters most for distinctive things like bags; for look-alikes like phones, location and time carry more weight; for generic items like keys, the description, place and time matter most. On the left is our iPhone test: two identical phones, but the one found in the Library an hour later scores 1.0 on location and time, the other zero, so the right phone ranks 35 points higher. Pairs from 40 percent are saved, and 80 percent or more is a strong match.');
}

// 10 · Results & next steps
{
  const s = addSlide('CONTENT_B', SECTIONS.p3, 'rotate');
  tag(s, 'Part 3 · Manzer Bibi');
  s.addText('Results, testing & what’s next', { placeholder: 'title' });
  [['11', 'automated tests passing', K.vio], ['82–86%', 'live match score for the same shoe', K.pink], ['4', 'claim stages: pending → answered → verified → resolved', K.gold], ['$0', 'to run on Firebase’s free plan', K.green]].forEach(([v, l, c], i) => {
    group(1 + i, 'z');
    const x = 0.6 + i * 3.08;
    card(s, x, 1.95, 2.85, 1.6);
    text(s, v, { x: x + 0.28, y: 2.08, w: 2.4, h: 0.8, fontFace: HEAD, fontSize: 36, color: c });
    text(s, l, { x: x + 0.28, y: 2.88, w: 2.45, h: 0.6, fontSize: 11.5 });
  });
  group(5);
  card(s, 0.6, 3.8, 6.0, 2.9);
  icon(s, '✅', 0.88, 4.05, 0.6, K.green);
  text(s, 'Tested live end-to-end', { x: 1.65, y: 4.15, w: 4.7, h: 0.4, fontFace: HEAD, fontSize: 16.5, color: K.ink });
  bullets(s, ['Sign-up and login on the live Firebase project', 'Gemini read “Puma” from a shoe photo', 'Two accounts matched the same shoe automatically',
    'Secret-question claim → finder approval → chat → “Returned”', 'Unit tests: weights, location & time, phones, photo size'], { x: 0.88, y: 4.75, w: 5.5, h: 1.9, fontSize: 12.5 });
  group(6);
  card(s, 6.73, 3.8, 6.0, 2.9, { fill: '2A1F63', t: 5, line: K.vio });
  icon(s, '🚀', 7.01, 4.05, 0.6, K.vio);
  text(s, 'Next steps', { x: 7.78, y: 4.15, w: 4.7, h: 0.4, fontFace: HEAD, fontSize: 16.5, color: K.ink });
  bullets(s, ['Cloud Functions: server-side matching & verification', 'Push notifications when the app is closed (FCM)', 'App Check to protect the AI endpoint',
    'Admin dashboard to review flagged posts', 'Play Store release'], { x: 7.01, y: 4.75, w: 5.5, h: 1.9, fontSize: 12.5 });
  s.addNotes('Manzer: We tested FindBack on the live Firebase project with two accounts. Gemini read the brand from the photo, matching paired the shoes at 82 to 86 percent, and the full claim flow worked from the secret question through finder approval and chat to Returned. Eleven automated tests cover the matching weights, location and time, the iPhone case and photo compression. Next we would move matching and verification to Cloud Functions, add push notifications and App Check, build an admin dashboard and publish to the Play Store.');
}

// ═════════════════════════ 11 · CLOSING (no audience-questions prompt)
pres.addSection({ title: SECTIONS.end });
{
  const s = addSlide('END', SECTIONS.end, 'flythrough');
  group(1);
  text(s, 'THANK YOU', { x: 0.8, y: 0.9, w: 6, h: 0.35, fontFace: HEAD, fontSize: 13, charSpacing: 3, color: 'FFFFFF' });
  group(2);
  text(s, 'Lost it?\nFindBack finds it.', { x: 0.75, y: 1.3, w: 7.5, h: 2.4, fontFace: HEAD, fontSize: 60, color: 'FFFFFF', bold: true });
  [['🔐', 'Secure by design', 'Firebase Auth, server rules, private found items'], ['📱', 'One Flutter app', '24+ screens, live data, Android · iOS · Web'], ['🧠', 'Explainable AI', 'Gemini extraction + 7-factor matching']].forEach(([e, t, d], i) => {
    group(3 + i);
    const x = 0.8 + i * 2.75;
    shape(s, pres.shapes.ROUNDED_RECTANGLE, { x, y: 4.1, w: 2.55, h: 1.7, rectRadius: 0.18, fill: { color: 'FFFFFF', transparency: 84 }, line: { color: 'FFFFFF', width: 1, transparency: 55 } });
    text(s, e, { x: x + 0.2, y: 4.22, w: 0.6, h: 0.5, fontFace: EMOJI, fontSize: 22 });
    text(s, t, { x: x + 0.2, y: 4.72, w: 2.2, h: 0.35, fontFace: HEAD, fontSize: 14, color: 'FFFFFF' });
    text(s, d, { x: x + 0.2, y: 5.07, w: 2.2, h: 0.6, fontSize: 11, color: 'FFFFFF' });
  });
  group(6);
  text(s, 'Abdullah Saleem  ·  Abdul Wahab  ·  Manzer Bibi', { x: 0.8, y: 6.25, w: 7, h: 0.35, fontFace: HEAD, fontSize: 15, color: 'FFFFFF' });
  text(s, 'github.com/abdullahsaleym/madproject', { x: 0.8, y: 6.65, w: 7, h: 0.3, fontSize: 11, color: 'FFFFFF' });
  group(3, 'z');
  phone(s, '21-chat.jpg', 9.75, 0.95, 5.2, -24, 'Chat screen', true);
  s.addNotes('Manzer: To wrap up: FindBack is secure by design with Firebase and server-side rules, it is one Flutter app for every platform, and its AI matching is explainable. Thank the audience on behalf of the team.');
}

// ═════════════════════════ post-processing: 3D, transitions, animations
const NS_A = 'http://schemas.openxmlformats.org/drawingml/2006/main';

/** Rounded bezel + bevel + perspective rotation for a phone screenshot. */
function phoneSpPr(xfrm, ry, reflect) {
  const lon = ((ry % 360) + 360) % 360 * 60000;
  return `<p:spPr>${xfrm}<a:prstGeom prst="roundRect"><a:avLst><a:gd name="adj" fmla="val 12000"/></a:avLst></a:prstGeom>`
    + '<a:ln w="88900"><a:solidFill><a:srgbClr val="2B2560"/></a:solidFill></a:ln>'
    + '<a:effectLst><a:outerShdw blurRad="762000" dist="381000" dir="5400000" algn="t" rotWithShape="0"><a:srgbClr val="03010C"><a:alpha val="70000"/></a:srgbClr></a:outerShdw>'
    + (reflect ? '<a:reflection blurRad="12700" stA="28000" endPos="22000" dist="50800" dir="5400000" sy="-100000" algn="bl" rotWithShape="0"/>' : '')
    + '</a:effectLst>'
    + `<a:scene3d><a:camera prst="perspectiveFront" fov="2700000"><a:rot lat="0" lon="${lon}" rev="0"/></a:camera><a:lightRig rig="threePt" dir="t"/></a:scene3d>`
    + '<a:sp3d extrusionH="63500" contourW="12700"><a:bevelT w="63500" h="25400"/><a:extrusionClr><a:srgbClr val="1A1640"/></a:extrusionClr><a:contourClr><a:srgbClr val="5A52A0"/></a:contourClr></a:sp3d>'
    + '</p:spPr>';
}
const ICON_3D = '<a:scene3d><a:camera prst="orthographicFront"/><a:lightRig rig="threePt" dir="t"><a:rot lat="0" lon="0" rev="1200000"/></a:lightRig></a:scene3d>'
  + '<a:sp3d prstMaterial="plastic"><a:bevelT w="63500" h="38100"/></a:sp3d>';

const TRANSITIONS = {
  fade: '<p:transition spd="med"><p:fade/></p:transition>',
  gallery: '<mc:AlternateContent><mc:Choice Requires="p14"><p:transition spd="slow" p14:dur="1600"><p14:gallery dir="l"/></p:transition></mc:Choice><mc:Fallback><p:transition spd="slow"><p:fade/></p:transition></mc:Fallback></mc:AlternateContent>',
  rotate: '<mc:AlternateContent><mc:Choice Requires="p14"><p:transition spd="slow" p14:dur="1250"><p14:prism isContent="1"/></p:transition></mc:Choice><mc:Fallback><p:transition spd="slow"><p:push dir="u"/></p:transition></mc:Fallback></mc:AlternateContent>',
  flythrough: '<mc:AlternateContent><mc:Choice Requires="p14"><p:transition spd="slow" p14:dur="1600"><p14:flythrough hasBounce="1"/></p:transition></mc:Choice><mc:Fallback><p:transition spd="slow"><p:fade/></p:transition></mc:Fallback></mc:AlternateContent>',
};

/** Entrance animation XML for the grouped objects on one slide. */
function timingXml(groups) {
  let id = 5;
  const effects = [];
  const order = [...groups.keys()].sort((a, b) => a - b);
  order.forEach((g, gi) => {
    for (const { spid, zoom } of groups.get(g)) {
      const delay = gi * 220;
      const t = (dur, extra = '') => `<p:cTn id="${id++}" dur="${dur}" fill="hold"${extra}/>`;
      const tgt = `<p:tgtEl><p:spTgt spid="${spid}"/></p:tgtEl>`;
      const anim = (attr, from, to, dur) =>
        `<p:anim calcmode="lin" valueType="num"><p:cBhvr>${t(dur, ' decel="100000"')}${tgt}<p:attrNameLst><p:attrName>${attr}</p:attrName></p:attrNameLst></p:cBhvr>`
        + `<p:tavLst><p:tav tm="0"><p:val><p:strVal val="${from}"/></p:val></p:tav><p:tav tm="100000"><p:val><p:strVal val="${to}"/></p:val></p:tav></p:tavLst></p:anim>`;
      const parId = id++;
      const nodeType = effects.length === 0 ? 'afterEffect' : 'withEffect';
      let inner = `<p:set><p:cBhvr><p:cTn id="${id++}" dur="1" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst></p:cTn>${tgt}`
        + '<p:attrNameLst><p:attrName>style.visibility</p:attrName></p:attrNameLst></p:cBhvr><p:to><p:strVal val="visible"/></p:to></p:set>';
      inner += `<p:animEffect transition="in" filter="fade"><p:cBhvr>${t(zoom ? 900 : 700)}${tgt}</p:cBhvr></p:animEffect>`;
      if (zoom) {
        inner += anim('ppt_w', '#ppt_w*0.55', '#ppt_w', 1000) + anim('ppt_h', '#ppt_h*0.55', '#ppt_h', 1000);
        inner += anim('ppt_y', '#ppt_y+0.04', '#ppt_y', 1000);
      } else {
        inner += anim('ppt_y', '#ppt_y+0.06', '#ppt_y', 800);
      }
      effects.push(`<p:par><p:cTn id="${parId}" presetID="${zoom ? 53 : 42}" presetClass="entr" presetSubtype="${zoom ? 16 : 0}" fill="hold" grpId="0" nodeType="${nodeType}">`
        + `<p:stCondLst><p:cond delay="${delay}"/></p:stCondLst><p:childTnLst>${inner}</p:childTnLst></p:cTn></p:par>`);
    }
  });
  if (!effects.length) return '';
  const bld = [...groups.values()].flat().filter((e) => e.isSp).map((e) => `<p:bldP spid="${e.spid}" grpId="0" animBg="1"/>`).join('');
  return '<p:timing><p:tnLst><p:par><p:cTn id="1" dur="indefinite" restart="never" nodeType="tmRoot"><p:childTnLst>'
    + '<p:seq concurrent="1" nextAc="seek"><p:cTn id="2" dur="indefinite" nodeType="mainSeq"><p:childTnLst>'
    + '<p:par><p:cTn id="3" fill="hold"><p:stCondLst><p:cond delay="indefinite"/><p:cond evt="onBegin" delay="0"><p:tn val="2"/></p:cond></p:stCondLst><p:childTnLst>'
    + `<p:par><p:cTn id="4" fill="hold"><p:stCondLst><p:cond delay="0"/></p:stCondLst><p:childTnLst>${effects.join('')}</p:childTnLst></p:cTn></p:par>`
    + '</p:childTnLst></p:cTn></p:par>'
    + '</p:childTnLst></p:cTn><p:prevCondLst><p:cond evt="onPrev" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:prevCondLst>'
    + '<p:nextCondLst><p:cond evt="onNext" delay="0"><p:tgtEl><p:sldTgt/></p:tgtEl></p:cond></p:nextCondLst></p:seq>'
    + `</p:childTnLst></p:cTn></p:par></p:tnLst>${bld ? `<p:bldLst>${bld}</p:bldLst>` : ''}</p:timing>`;
}

function postProcess(xml, transition) {
  // 3D phones.
  xml = xml.replace(/<p:pic>([\s\S]*?)<\/p:pic>/g, (pic, body) => {
    const m = body.match(/name="[^"]*Screen\|ry=(-?\d+)\|rf=(\d)"/);
    if (!m) return pic;
    return pic.replace(/<p:spPr>([\s\S]*?)<\/p:spPr>/, (_, inner) => {
      const xfrm = (inner.match(/<a:xfrm[\s\S]*?<\/a:xfrm>/) || [''])[0];
      return phoneSpPr(xfrm, Number(m[1]), m[2] === '1');
    });
  });
  // 3D bevelled icons / badges.
  xml = xml.replace(/<p:sp>([\s\S]*?)<\/p:sp>/g, (sp, body) =>
    /name="[^"]*Icon3D"/.test(body) ? sp.replace('</p:spPr>', `${ICON_3D}</p:spPr>`) : sp);
  // Animation groups.
  const groups = new Map();
  const re = /<p:(sp|pic)>\s*<p:nv(?:Sp|Pic)Pr>\s*<p:cNvPr id="(\d+)" name="a(\d+)(z?):/g;
  let m;
  while ((m = re.exec(xml))) {
    const g = Number(m[3]);
    if (!groups.has(g)) groups.set(g, []);
    groups.get(g).push({ spid: m[2], zoom: m[4] === 'z', isSp: m[1] === 'sp' });
  }
  // Namespaces for transitions/3D on the root element.
  xml = xml.replace('<p:sld ', '<p:sld xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006" xmlns:p14="http://schemas.microsoft.com/office/powerpoint/2010/main" ');
  xml = xml.replace(/<p:transition[\s\S]*?<\/p:transition>|<p:transition[^>]*\/>/, '');
  xml = xml.replace('</p:clrMapOvr>', `</p:clrMapOvr>${TRANSITIONS[transition]}${timingXml(groups)}`);
  return xml;
}

(async () => {
  await pres.writeFile({ fileName: OUT });
  const zip = await JSZip.loadAsync(fs.readFileSync(OUT));
  for (let i = 0; i < transitions.length; i++) {
    const name = `ppt/slides/slide${i + 1}.xml`;
    zip.file(name, postProcess(await zip.file(name).async('string'), transitions[i]));
  }
  fs.writeFileSync(OUT, await zip.generateAsync({ type: 'nodebuffer', compression: 'DEFLATE' }));
  console.log('wrote', OUT, transitions.length, 'slides');
})();
