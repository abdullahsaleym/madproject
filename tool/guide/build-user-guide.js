// Builds docs/FindBack_User_Guide.pdf: an illustrated, step-by-step guide to
// every screen of the app, with the download / live links.
// Usage (from the project root): node tool/guide/build-user-guide.js
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const ROOT = path.join(__dirname, '..', '..');
const OUT_HTML = path.join(ROOT, 'docs', 'guide', 'FindBack_User_Guide.html');
const OUT_PDF = path.join(ROOT, 'docs', 'FindBack_User_Guide.pdf');

const LINKS = {
  web: 'https://findback-710c3.web.app',
  apk: 'https://drive.google.com/file/d/1kL7YoB8d2pvcoDMHKrfV31Dp9p4if4A-/view?usp=drive_link',
  repo: 'https://github.com/abdullahsaleym/madproject',
};

const shot = (f) => `../showcase/screens/${f}`;

/** One screen: phone screenshot + explanation + numbered steps (+ optional notes). */
function screen({ n, title, file, what, steps, tips, note, wide }) {
  return `
  <div class="screen">
    <div class="phone"><img src="${shot(file)}" alt="${title}"></div>
    <div class="body">
      <div class="num">${n}</div>
      <h3>${title}</h3>
      <p class="what">${what}</p>
      ${steps ? `<div class="label">How to use it</div><ol>${steps.map((s) => `<li>${s}</li>`).join('')}</ol>` : ''}
      ${tips ? `<div class="label">Good to know</div><ul>${tips.map((s) => `<li>${s}</li>`).join('')}</ul>` : ''}
      ${note ? `<div class="note"><b>In the current version:</b> ${note}</div>` : ''}
    </div>
  </div>`;
}

function chapter(n, title, intro, color) {
  return `<div class="chapter" style="background:${color}"><div class="cn">Chapter ${n}</div><h2>${title}</h2><p>${intro}</p></div>`;
}

const linkCard = (icon, label, url, desc) =>
  `<a class="link" href="${url}"><span class="li">${icon}</span><span><b>${label}</b><br><span class="url">${url}</span><br><small>${desc}</small></span></a>`;

const C1 = 'linear-gradient(135deg,#5b4cf5,#9b4dff 60%,#ec4899)';
const C2 = 'linear-gradient(135deg,#0284c7,#0ea5e9 60%,#22d3ee)';
const C3 = 'linear-gradient(135deg,#ea580c,#f97316 60%,#fbbf24)';
const C4 = 'linear-gradient(135deg,#059669,#10b981 60%,#34d399)';
const C5 = 'linear-gradient(135deg,#6d28d9,#8b5cf6 60%,#ec4899)';

const html = `<!doctype html><html lang="en"><head><meta charset="utf-8"><title>FindBack – User Guide</title>
<style>
  @page { size: A4; margin: 14mm 14mm 14mm 14mm; }
  * { box-sizing: border-box; }
  body { font-family: "Segoe UI", system-ui, Arial, sans-serif; color: #1b1d29; font-size: 10.3pt; line-height: 1.5; margin: 0; }
  h1, h2, h3 { margin: 0; line-height: 1.2; } p { margin: 0 0 6pt; } a { color: #4f46e5; }
  .page-break { break-before: page; }
  .cover { height: 268mm; display: flex; flex-direction: column; justify-content: space-between; color: #fff; border-radius: 14pt;
    padding: 22mm 16mm 16mm; background: ${C1}; position: relative; overflow: hidden; }
  .cover .kicker { font-size: 10pt; letter-spacing: 2pt; text-transform: uppercase; opacity: .85; }
  .cover h1 { font-size: 48pt; font-weight: 900; letter-spacing: -1.5pt; margin: 8pt 0 2pt; } .cover h1 span { color: #ffe27a; }
  .cover .sub { font-size: 16pt; opacity: .95; }
  .cover .phones { display: flex; gap: 10pt; justify-content: center; margin: 8mm 0; }
  .cover .phones img { width: 34mm; border-radius: 10pt; box-shadow: 0 12pt 28pt rgba(20,0,60,.45); border: 3pt solid rgba(255,255,255,.35); }
  .cover .phones img:nth-child(2) { width: 40mm; margin-top: -6mm; }
  .cover .links { display: grid; gap: 6pt; }
  .cover .link { background: rgba(255,255,255,.16); color: #fff; border-radius: 10pt; padding: 8pt 10pt; display: flex; gap: 10pt; align-items: center; text-decoration: none; }
  .cover .link .url { color: #ffe9a8; font-size: 9pt; word-break: break-all; }
  .li { font-size: 20pt; }
  .chapter { color: #fff; border-radius: 12pt; padding: 13pt 16pt; margin: 0 0 10pt; break-after: avoid; }
  .chapter .cn { font-size: 9pt; letter-spacing: 1.5pt; text-transform: uppercase; opacity: .9; }
  .chapter h2 { font-size: 21pt; font-weight: 900; margin: 3pt 0; } .chapter p { margin: 0; opacity: .95; }
  h3.sec { font-size: 13pt; margin: 12pt 0 6pt; padding-bottom: 3pt; border-bottom: 2px solid #e3e5ee; }
  .screen { display: grid; grid-template-columns: 50mm 1fr; gap: 12pt; padding: 9pt; margin: 0 0 9pt; border: 1px solid #e3e5ee;
    border-radius: 12pt; background: #fbfbfe; break-inside: avoid; }
  .screen .phone img { width: 50mm; border-radius: 9pt; border: 3pt solid #1f1b45; box-shadow: 0 6pt 16pt rgba(30,20,90,.25); display: block; }
  .screen .num { display: inline-block; background: #5b4cf5; color: #fff; font-weight: 800; font-size: 9pt; border-radius: 10pt; padding: 1pt 8pt; margin-bottom: 4pt; }
  .screen h3 { font-size: 14pt; margin-bottom: 4pt; color: #221f63; }
  .screen .what { color: #2d3142; }
  .label { font-size: 8.5pt; font-weight: 800; letter-spacing: 1pt; text-transform: uppercase; color: #7c74ff; margin: 6pt 0 2pt; }
  ol, ul { margin: 0 0 4pt; padding-left: 16pt; } li { margin: 1.5pt 0; }
  .note { margin-top: 6pt; background: #fff7e6; border: 1px solid #fde7a8; border-radius: 8pt; padding: 5pt 8pt; font-size: 9.3pt; }
  .box { background: #f4f3ff; border: 1px solid #dcd8ff; border-radius: 10pt; padding: 9pt 12pt; margin: 6pt 0 10pt; break-inside: avoid; }
  .box.warn { background: #fff7e6; border-color: #fde7a8; }
  table { width: 100%; border-collapse: collapse; margin: 4pt 0 10pt; font-size: 9.6pt; }
  th, td { text-align: left; vertical-align: top; padding: 4pt 6pt; border-bottom: 1px solid #e3e5ee; } th { background: #eef0f7; }
  .steps { counter-reset: s; display: grid; gap: 6pt; }
  .step { display: grid; grid-template-columns: 26pt 1fr; gap: 8pt; align-items: start; break-inside: avoid; }
  .step .b { width: 24pt; height: 24pt; border-radius: 8pt; background: #5b4cf5; color: #fff; display: flex; align-items: center; justify-content: center; font-weight: 800; }
  .who { display: inline-block; font-size: 8.5pt; font-weight: 800; border-radius: 8pt; padding: 0 6pt; margin-right: 4pt; }
  .who.o { background: #ffe1ec; color: #be185d; } .who.f { background: #d1fae5; color: #047857; }
  .toc { columns: 2; column-gap: 18pt; } .toc div { break-inside: avoid; padding: 2pt 0; border-bottom: 1px dotted #d8dbe8; }
  .links-plain .link { display: flex; gap: 10pt; align-items: center; border: 1px solid #e3e5ee; border-radius: 10pt; padding: 8pt 10pt; margin: 0 0 6pt; text-decoration: none; color: #1b1d29; }
  .links-plain .url { color: #4f46e5; font-size: 9pt; word-break: break-all; }
</style></head><body>

<!-- ═════════ COVER -->
<section class="cover">
  <div>
    <div class="kicker">Bahria University Islamabad · Mobile Application Development · BS-IT 6 (A)</div>
    <h1>Find<span>Back</span></h1>
    <div class="sub">User Guide – every screen, step by step</div>
  </div>
  <div class="phones">
    <img src="${shot('04-login.jpg')}" alt="Sign-in screen"><img src="${shot('07-home.jpg')}" alt="Home screen"><img src="${shot('15-matches.jpg')}" alt="Matches screen">
  </div>
  <div class="links">
    ${linkCard('🌐', 'Use it in your browser (live web app)', LINKS.web, 'Works on any computer or phone – no install needed')}
    ${linkCard('🤖', 'Download the Android app (APK)', LINKS.apk, 'Install on any Android phone – see Chapter 1')}
    ${linkCard('💻', 'Source code on GitHub', LINKS.repo, 'Full Flutter + Firebase project')}
    <p style="font-size:9pt; opacity:.9; margin-top:4pt">Team: Abdullah Saleem (01-135241-003) · Abdul Wahab (01-135241-001) · Manzer Bibi (01-135241-026) · Instructor: Muhammad Saqlain</p>
  </div>
</section>

<!-- ═════════ CONTENTS + OVERVIEW -->
<section class="page-break">
  <div class="chapter" style="background:${C1}"><div class="cn">Start here</div><h2>What FindBack does</h2>
    <p>An AI-powered lost &amp; found app for our campus.</p></div>
  <div class="box"><b>In one sentence:</b> you report a lost or found item with a photo, Google's Gemini AI reads the photo, FindBack
  automatically matches lost and found reports, and the owner proves the item is theirs – by answering the finder's secret
  question and getting the finder's approval – before a chat opens to arrange the hand-back.</div>

  <h3 class="sec">The journey of a lost item</h3>
  <div class="steps">
    <div class="step"><div class="b">1</div><div><b>Someone finds an item</b> and reports it as <i>Found</i> with a photo and a secret question only the owner can answer.</div></div>
    <div class="step"><div class="b">2</div><div><b>The owner reports it as <i>Lost</i></b> (or already has). Gemini reads both photos.</div></div>
    <div class="step"><div class="b">3</div><div><b>FindBack matches them</b> using 7 factors – category, colour, brand, features, description, place and time – and notifies the owner.</div></div>
    <div class="step"><div class="b">4</div><div><b>The owner answers the secret question</b> (3 tries). The answer is checked on the server.</div></div>
    <div class="step"><div class="b">5</div><div><b>The finder reviews and approves</b> the claim. Only now can they chat.</div></div>
    <div class="step"><div class="b">6</div><div><b>They meet on campus</b>, hand the item back and tap <i>Returned</i>. Both reports close and a success story appears.</div></div>
  </div>

  <h3 class="sec">Contents</h3>
  <div class="toc">
    <div>1 · Getting the app (web, Android)</div><div>2 · Welcome &amp; your account</div>
    <div>3 · Home, browsing &amp; notifications</div><div>4 · Reporting an item</div>
    <div>5 · Matches &amp; claiming your item</div><div>6 · Chat &amp; hand-back</div>
    <div>7 · Your reports</div><div>8 · Profile, settings &amp; help</div>
    <div>9 · Full walkthrough (owner + finder)</div><div>10 · Privacy, safety &amp; troubleshooting</div>
  </div>
  <div class="box warn" style="margin-top:10pt"><b>About the screenshots:</b> they show the app with sample data. A few screens
  were improved after these pictures were taken – each of those has an orange “In the current version” note describing what you will see now.</div>
</section>

<!-- ═════════ 1 · GETTING THE APP -->
<section class="page-break">
  ${chapter(1, 'Getting the app', 'Use it in the browser instantly, or install it on an Android phone.', C2)}
  <h3 class="sec">Option A – Live web app (fastest)</h3>
  <ol>
    <li>Open <a href="${LINKS.web}">${LINKS.web}</a> in Chrome, Edge or Safari – on a computer or a phone.</li>
    <li>Wait a few seconds for the first load, then follow the welcome screens.</li>
    <li>Create an account (Chapter 2). Everything you do is shared live with the Android app – it's the same database.</li>
  </ol>
  <h3 class="sec">Option B – Android app (APK)</h3>
  <ol>
    <li>On your Android phone, open the download link: <a href="${LINKS.apk}">Google Drive – FindBack.apk</a>.</li>
    <li>Tap <b>Download</b>. Google Drive may warn that it can't scan the file for viruses because it's large – tap <b>Download anyway</b>.</li>
    <li>Open the downloaded <b>FindBack.apk</b> (from the notification or the Files / Downloads app).</li>
    <li>If Android says installs from this source are blocked, tap <b>Settings</b>, turn on <b>Allow from this source</b>, then go back.</li>
    <li>Tap <b>Install</b>, then <b>Open</b>. If Play Protect asks, choose <b>Install anyway</b> – the app isn't from the Play Store yet.</li>
    <li>When the app asks to <b>send notifications</b>, tap <b>Allow</b> so you hear about matches and messages.</li>
  </ol>
  <table>
    <tr><th>You need</th><th>Details</th></tr>
    <tr><td>Internet</td><td>Wi-Fi or mobile data – everything is stored online in Firebase</td></tr>
    <tr><td>Android phone</td><td>A recent Android version; about 60 MB free space</td></tr>
    <tr><td>Camera / photos</td><td>To photograph items (or pick a photo from the gallery)</td></tr>
    <tr><td>An email address</td><td>Any email works – university email recommended</td></tr>
  </table>
  <h3 class="sec">Source code</h3>
  <p>The complete project – Flutter app, Firebase security rules, tests, presentation and viva guides – is on GitHub:
  <a href="${LINKS.repo}">${LINKS.repo}</a>.</p>
</section>

<!-- ═════════ 2 · WELCOME & ACCOUNT -->
<section class="page-break">
  ${chapter(2, 'Welcome &amp; your account', 'First launch, creating an account, signing in and resetting your password.', C1)}
  ${screen({ n: '2.1', title: 'Splash screen', file: '01-splash.jpg',
    what: 'The first thing you see when the app opens, while it connects to the server.',
    steps: ['Just wait about two seconds.', 'If you are already signed in, you go straight to Home; otherwise to the welcome screens.'],
    tips: ['If you see “Firebase isn’t set up”, the device has no internet connection or the app could not reach the server – check your connection and reopen.'] })}
  ${screen({ n: '2.2', title: 'Welcome screens (onboarding)', file: '02-onboarding-1.jpg',
    what: 'Three short pages that explain what FindBack does: report in seconds, AI finds the match, verified hand-back.',
    steps: ['Read each page and tap <b>Next</b>.', 'Tap <b>Skip</b> (top right) to jump straight to sign-in.', 'On the last page, tap <b>Get Started</b>.'] })}
  ${screen({ n: '2.3', title: 'Create an account', file: '05-register.jpg',
    what: 'Register once with your name, email and a password.',
    steps: ['Enter your <b>full name</b> – it is shown to the person you chat with.', 'Enter your <b>email</b> (university email recommended).',
      'Choose a <b>password</b> (at least 6 characters). The bar shows its strength.', 'Type it again in <b>Confirm password</b>.',
      'Tick <b>I agree to the community guidelines</b>.', 'Tap <b>Create Account</b> – you go straight to Home.'],
    tips: ['“An account already exists for that email” – use <b>Sign in</b> instead.'] })}
  ${screen({ n: '2.4', title: 'Sign in', file: '04-login.jpg',
    what: 'Sign in with the email and password you registered with. You stay signed in until you log out.',
    steps: ['Enter your <b>email</b> and <b>password</b>.', 'Tap <b>Sign In</b>.', 'New here? Tap <b>Create account</b> at the bottom.'],
    tips: ['The eye icon shows or hides your password.', '“Incorrect email or password” means one of them is wrong – check for typos.'],
    note: 'the “Explore as demo user” button shown in this picture has been removed – everyone signs in with a real account.' })}
  ${screen({ n: '2.5', title: 'Forgot password', file: '06-forgot.jpg',
    what: 'Reset your password by email if you can’t remember it.',
    steps: ['On the sign-in screen tap <b>Forgot password?</b>', 'Enter your email and tap <b>Send reset link</b>.',
      'Open the email from FindBack (check spam), tap the link and choose a new password.', 'Come back and sign in with the new password.'] })}
</section>

<!-- ═════════ 3 · HOME / BROWSE / NOTIFICATIONS -->
<section class="page-break">
  ${chapter(3, 'Home, browsing &amp; notifications', 'Your dashboard, the public board of items and your alerts.', C2)}
  ${screen({ n: '3.1', title: 'Home', file: '07-home.jpg',
    what: 'Your dashboard: a greeting, a search bar, your stats (reports, matches, items reunited) and – when the AI finds something – a purple “AI found a likely match” banner.',
    steps: ['Tap the <b>purple match banner</b> to review your best match.', 'Tap <b>Lost Item</b> or <b>Found Item</b> to report something.',
      'Tap the <b>search bar</b> to search all items.', 'Tap the <b>bell</b> (top right) for notifications; the badge shows how many are unread.'],
    tips: ['The bottom bar switches between <b>Home</b>, <b>Reports</b>, <b>Chats</b> and <b>Profile</b>. The round <b>+</b> button in the middle reports an item from anywhere.'] })}
  ${screen({ n: '3.2', title: 'Home – categories & recent finds', file: '08-home-2.jpg',
    what: 'Scroll down for quick category buttons, the most recently found items on campus, and “Recently reunited” success stories.',
    steps: ['Tap a <b>category</b> (Backpack, Phone, Keys…) to browse only that kind of item.', 'Tap a <b>recent item</b> to open its details.', 'Tap <b>See all</b> to open the full board.'],
    note: 'found items appear with a category picture and a 🔒 lock instead of the real photo – their photos stay private to protect owners (see Chapter 10).' })}
  ${screen({ n: '3.3', title: 'Browse & search', file: '09-browse.jpg',
    what: 'The public board of every open lost and found report, newest first.',
    steps: ['Type in the search box – e.g. “black backpack” or “library”.', 'Use <b>All / Found / Lost</b> to filter by type.',
      'Tap a <b>category chip</b> to narrow it down.', 'Use the top-right buttons to switch grid/list view or change the sort order.', 'Tap any item to see its details.'],
    tips: ['Search looks in titles, descriptions and places. Found items’ private details are never searchable.'] })}
  ${screen({ n: '3.4', title: 'Notifications', file: '27-notifications.jpg',
    what: 'Every alert in one place: new matches, claims to review, approved claims, new messages and returned items.',
    steps: ['Tap a notification to jump straight to the match, claim review or chat it is about.', 'Tap <b>Read all</b> to clear the unread dots.', 'Swipe a notification left to delete it.'],
    tips: ['While the app is open or in the background, these also appear in your phone’s notification tray.'] })}
</section>

<!-- ═════════ 4 · REPORTING -->
<section class="page-break">
  ${chapter(4, 'Reporting an item', 'Lost something, or found something? Report it in under a minute.', C3)}
  ${screen({ n: '4.1', title: 'Choose: lost or found', file: '10-sheet.jpg',
    what: 'Tapping the round <b>+</b> button (or a Lost/Found tile) opens this choice.',
    steps: ['Tap <b>Lost Item</b> if you lost something.', 'Tap <b>Found Item</b> if you found something that isn’t yours.'] })}
  ${screen({ n: '4.2', title: 'Report a lost item', file: '11-form-lost.jpg',
    what: 'One form with five short sections. The progress bar at the top fills as you go.',
    steps: ['<b>Photos</b> – tap a slot, choose <b>Take a photo</b> or <b>Choose from gallery</b>. Add 1–3 clear photos; tap a photo to remove it.',
      '<b>What is it?</b> – a short name (e.g. “Black JanSport backpack”) and tap a <b>category</b>.',
      '<b>Details</b> – colour, brand, stickers, damage, contents. More detail = better matches.',
      '<b>Where &amp; when</b> – type the place or tap a quick-pick place, then set the date and time.',
      'Optional: <b>Post anonymously</b> hides your name; <b>Hide my photos</b> keeps your photos off the public board.',
      'Tap <b>Submit &amp; analyse with AI</b>.'],
    tips: ['Choose a real category (Phone, Clothing…) rather than “Other” – matches score higher. If you pick “Other”, the AI may pick a better one for you.'] })}
  ${screen({ n: '4.3', title: 'Report a found item', file: '12-form-found.jpg',
    what: 'Same form, plus a <b>secret question</b> that only the real owner can answer. Nobody else ever sees the answer.',
    steps: ['Add photos, category, place and time as for a lost item.',
      'Write a <b>public title</b> that is vague – e.g. “Black backpack” – without brands, stickers or sizes.',
      'Write the full description in <b>Private details</b>.',
      'In <b>Verification question</b>, ask something only the owner knows – e.g. “What is attached to the zip?”',
      'In <b>Expected answer</b>, type a short answer (one or two words, e.g. “keychain”).', 'Tap <b>Submit &amp; analyse with AI</b>.'],
    tips: ['A claim passes if it <b>contains</b> your answer, so keep it short.', 'Don’t ask about anything visible in your photos.'],
    note: 'the title field is labelled <b>Public title</b> and the description <b>Private details</b>: only you and the owner you approve can see the details and photos.' })}
  ${screen({ n: '4.4', title: 'AI analysis', file: '13-analysis.jpg',
    what: 'After you submit, FindBack shows its work live: preparing your photos, Gemini AI reading them, comparing with other reports and ranking matches.',
    steps: ['Wait a few seconds while each step gets a tick.', 'Don’t close the app until it finishes.'],
    tips: ['If something fails (e.g. no internet), you will see the error and a <b>Try again</b> button.'] })}
  ${screen({ n: '4.5', title: 'Report submitted', file: '14-analysis-done.jpg',
    what: 'Your report is saved. The purple card shows what the AI read from your photo: category, colour, brand and distinguishing features.',
    steps: ['For a <b>lost</b> item, tap <b>View Potential Matches</b> to see likely found items.', 'Or tap <b>Back to Home</b>.'],
    tips: ['No match yet? FindBack keeps checking – you are notified the moment a matching item is reported.', 'Reports stay active for 30 days.'] })}
</section>

<!-- ═════════ 5 · MATCHES & CLAIMING -->
<section class="page-break">
  ${chapter(5, 'Matches &amp; claiming your item', 'See what the AI found, check why it matched, and prove the item is yours.', C5)}
  ${screen({ n: '5.1', title: 'Potential matches', file: '15-matches.jpg',
    what: 'Found items that may be yours, ranked by match score. Green ≥ 80 % = strong, amber ≥ 60 % = possible, lower = weak.',
    steps: ['Use <b>All / Strong / Possible+</b> to filter.', 'Look at the mini bars – category, colour, brand, features.', 'Tap a match to see the full comparison.'] })}
  ${screen({ n: '5.2', title: 'Match details – why this match?', file: '16-match.jpg',
    what: 'Your report beside the found item, with the overall score and a bar for each of the 7 factors (category, colour, brand, features, description, location, time).',
    steps: ['Check the score and the “Why this match?” bars.', 'If it might be yours, tap <b>Claim &amp; Verify Ownership</b>.', 'If it clearly isn’t, tap <b>Not my item</b> to hide it.', 'The 🚩 flag reports a suspicious listing.'],
    note: 'the found item’s photo and features stay <b>hidden</b> (lock icon) until the finder approves your claim – so nobody can copy them to make a fake claim.' })}
  ${screen({ n: '5.3', title: 'Match details – scores', file: '17-match-2.jpg',
    what: 'Scrolling down shows each factor with its weight. Phones and electronics count place and time more; keys and wallets count your description, place and time most.',
    steps: ['Use this to judge how confident the match is before you claim.'] })}
  ${screen({ n: '5.4', title: 'Verify ownership', file: '18-verify.jpg',
    what: 'Answer the finder’s secret question to prove the item is yours. The correct answer is never shown to you – it is checked on the server.',
    steps: ['Read the <b>Finder’s question</b>.', 'Type your answer and tap <b>Submit Answer</b>.', 'Wrong? You have <b>3 attempts</b> in total – the bars show how many are left.',
      'Correct: you see <b>“Answer accepted!”</b> – the finder now reviews your claim and you are notified when they approve.'],
    tips: ['Answer simply – one or two key words, e.g. “red keychain”.', 'After 3 wrong answers the claim is locked for you.'],
    note: 'a correct answer no longer opens the chat straight away: the screen says “Answer accepted!” and the finder approves first (5.5).' })}
  <div class="box"><b>5.5 · Claim review (finder’s screen).</b> When someone answers your question correctly, you (the finder) get a
  <b>“Someone claims your found item”</b> notification. Tap it to open <b>Review Claim</b>, which shows the claimant’s own lost report –
  their photos, description, where and when they lost it – plus your question and their answer.
  <ol style="margin-top:4pt"><li>Compare their report with the item in your hands.</li>
  <li>Tap <b>Approve &amp; open chat</b> if it matches – the chat opens and the owner can now see your item’s details.</li>
  <li>Tap <b>Decline claim</b> if it doesn’t – the claimant is told you didn’t confirm it.</li></ol>
  You can also see every claim on your found item under <b>Reports → your item → Claims</b>.</div>
</section>

<!-- ═════════ 6 · CHAT -->
<section class="page-break">
  ${chapter(6, 'Chat &amp; hand-back', 'Arrange a safe meeting and mark the item as returned.', C4)}
  ${screen({ n: '6.1', title: 'Chats', file: '20-chats.jpg',
    what: 'All your conversations. A chat exists only after a finder approves a claim – so you only ever talk to verified owners and finders.',
    steps: ['Tap a conversation to open it.', 'Green badges show unread messages.', 'Use the search box to find a chat by name or item.'] })}
  ${screen({ n: '6.2', title: 'Conversation', file: '21-chat.jpg',
    what: 'Messages appear instantly on both phones. The top card shows the item and its status.',
    steps: ['Type a message and tap the send arrow, or tap a <b>quick reply</b> (“Where can we meet?”, “I’m on my way”…).',
      'Tap <b>+</b> → <b>Meet-up spot</b> to suggest a campus location.', 'Meet in a busy public place on campus.',
      'After the hand-back, tap <b>Returned</b> (or ⋮ → <b>Mark item as returned</b>).'],
    tips: ['Marking it returned closes both reports and posts a “Recently reunited” story on Home.', '⋮ → <b>Report user</b> flags abusive behaviour.'] })}
</section>

<!-- ═════════ 7 · YOUR REPORTS -->
<section class="page-break">
  ${chapter(7, 'Your reports', 'Track every item you reported, from open to resolved.', C3)}
  ${screen({ n: '7.1', title: 'My Reports', file: '22-reports.jpg',
    what: 'Everything you have reported, with counts of active, lost and found items.',
    steps: ['Use the tabs <b>All / Open / Matched / Verified / Resolved</b>.', 'The progress line on each card shows Reported → Matched → Verified → Resolved.',
      'Tap <b>+ New</b> to report another item.', 'Tap a report to open it.'] })}
  ${screen({ n: '7.2', title: 'Your report – details', file: '23-detail-mine.jpg',
    what: 'Your own report with photos, description, progress and status.',
    steps: ['Swipe the photos at the top.', 'Check the <b>Progress</b> tracker.', 'For a lost item, tap <b>View Potential Matches</b>.',
      'For a found item, see the <b>Claims</b> list and tap a claim to review it.'] })}
  ${screen({ n: '7.3', title: 'Your report – actions', file: '24-detail-mine-2.jpg',
    what: 'Further down: category, place, date, auto-expiry date and what the AI extracted, plus the action buttons.',
    steps: ['<b>Edit</b> – change details or photos; matching runs again.', '<b>Resolved</b> – close the report when you have your item.', '<b>Delete report</b> – remove it completely (asks to confirm).'],
    tips: ['Reports expire automatically after 30 days.'] })}
  ${screen({ n: '7.4', title: 'Someone else’s report', file: '25-detail.jpg',
    what: 'Opening an item from the board shows its public details.',
    steps: ['On a <b>found</b> item that may be yours, tap <b>This is mine – Claim it</b>: if FindBack already matched it with your lost report you go to the match; otherwise you are asked to describe your lost item first.',
      'On a <b>lost</b> item you have found, tap <b>I found this item</b> to report it as found.', 'Top-right buttons: save, share, flag.'],
    note: 'a found item’s photo, description and AI details are hidden with a lock until you are approved as its owner.' })}
  ${screen({ n: '7.5', title: 'Flag a listing', file: '26-flag.jpg',
    what: 'Report spam, fake or inappropriate posts and suspicious claims.',
    steps: ['Tap the 🚩 flag on a report, match or chat.', 'Choose a reason. Moderators review every flag.'] })}
</section>

<!-- ═════════ 8 · PROFILE / SETTINGS / HELP -->
<section class="page-break">
  ${chapter(8, 'Profile, settings &amp; help', 'Your profile and karma, account settings, safety tips and answers.', C1)}
  ${screen({ n: '8.1', title: 'Profile', file: '28-profile.jpg',
    what: 'Your name, email and stats – items lost, found and reunited – plus karma, your level and badges for helping others.',
    steps: ['Tap <b>Edit profile</b>, <b>Notifications</b> or <b>Settings</b>.', 'Open <b>Safety tips</b> or <b>Help &amp; FAQ</b>.', 'Tap <b>Log out</b> at the bottom to sign out.'],
    tips: ['Finding and returning items earns the most karma.'] })}
  ${screen({ n: '8.2', title: 'Edit profile', file: '29-edit-profile.jpg',
    what: 'Update your name, phone number, program and semester.',
    steps: ['Change any field.', 'Tap <b>Save Changes</b>.'] })}
  ${screen({ n: '8.3', title: 'Settings', file: '30-settings.jpg',
    what: 'Notification and privacy preferences, language, change password and delete account.',
    steps: ['<b>Change password</b> – enter your current password, then the new one twice.', '<b>Delete account</b> – permanently removes your reports and account (asks to confirm).'] })}
  ${screen({ n: '8.4', title: 'Safety tips', file: '31-safety.jpg',
    what: 'How to hand items back safely: meet in public, in daylight, never share passwords or PINs, and only trust people who passed verification.' })}
  ${screen({ n: '8.5', title: 'Help & FAQ', file: '32-faq.jpg',
    what: 'Answers to common questions: how matching works, why there is a question, how long reports last and what happens if you answer wrongly.',
    steps: ['Tap a question to expand it.'] })}
</section>

<!-- ═════════ 9 · FULL WALKTHROUGH -->
<section class="page-break">
  ${chapter(9, 'Full walkthrough', 'Two people, one lost backpack – everything from report to reunion.', C5)}
  <p><span class="who o">OWNER</span> Ahmad lost his backpack. <span class="who f">FINDER</span> Sara found it in the cafeteria.</p>
  <div class="steps">
    <div class="step"><div class="b">1</div><div><span class="who f">FINDER</span> Taps <b>+ → Found Item</b>, photographs the backpack, writes the public title “Black backpack”, the private details, the place (University Cafeteria) and time, and the secret question <i>“What is attached to the zip?”</i> with answer <i>“keychain”</i>. Taps <b>Submit</b> (4.3).</div></div>
    <div class="step"><div class="b">2</div><div><span class="who o">OWNER</span> Taps <b>+ → Lost Item</b>, adds a photo, “Black JanSport backpack, red keychain on the zip”, the place and time, and submits (4.2). Gemini reads both photos.</div></div>
    <div class="step"><div class="b">3</div><div><span class="who o">OWNER</span> Gets a notification <i>“Someone may have found your item”</i> with the match score and opens <b>Potential matches</b> (5.1) → the match (5.2).</div></div>
    <div class="step"><div class="b">4</div><div><span class="who o">OWNER</span> Taps <b>Claim &amp; Verify Ownership</b>, answers <i>“red keychain”</i> → <b>Answer accepted!</b> (5.4).</div></div>
    <div class="step"><div class="b">5</div><div><span class="who f">FINDER</span> Gets <i>“Someone claims your found item”</i>, opens <b>Review Claim</b>, compares Ahmad’s report with the backpack and taps <b>Approve &amp; open chat</b> (5.5).</div></div>
    <div class="step"><div class="b">6</div><div><span class="who o">OWNER</span> Gets <i>“Claim approved – chat is open”</i>. They agree to meet at the cafeteria entrance at 2 pm (6.2).</div></div>
    <div class="step"><div class="b">7</div><div><span class="who f">FINDER</span><span class="who o">OWNER</span> Meet, check the backpack together, and either taps <b>Returned</b>.</div></div>
    <div class="step"><div class="b">8</div><div>Both reports become <b>Resolved</b>, both earn karma, and a “Recently reunited” story appears on everyone’s Home screen.</div></div>
  </div>
  <div class="box" style="margin-top:10pt"><b>Lost something generic, like an iPhone 13?</b> Thousands look identical, so FindBack gives more weight to
  <b>where and when</b> it was lost. Always enter the place and time accurately. Finders: ask something only the owner knows (wallpaper, case
  sticker, a crack) – and at the hand-back, ask the owner to unlock the phone in front of you.</div>
</section>

<!-- ═════════ 10 · PRIVACY / TROUBLESHOOTING -->
<section class="page-break">
  ${chapter(10, 'Privacy, safety &amp; troubleshooting', 'What others can see, how you are protected, and fixes for common problems.', C2)}
  <h3 class="sec">Who can see what</h3>
  <table>
    <tr><th>Information</th><th>Who can see it</th></tr>
    <tr><td>Lost item: title, description, photos</td><td>Everyone signed in (helps finders recognise it) – unless you turn on <b>Hide my photos</b></td></tr>
    <tr><td>Found item: title, category, place, time</td><td>Everyone signed in</td></tr>
    <tr><td>Found item: photos and private details</td><td>Only the finder – and the owner after the finder approves</td></tr>
    <tr><td>Secret answer</td><td>Only the finder. Claims are checked on the server; the answer is never sent to anyone</td></tr>
    <tr><td>Your name</td><td>Shown on your reports unless you post anonymously; shown in chats</td></tr>
    <tr><td>Chats</td><td>Only the two people in the chat</td></tr>
  </table>
  <h3 class="sec">Troubleshooting</h3>
  <table>
    <tr><th>Problem</th><th>What to do</th></tr>
    <tr><td>“Incorrect email or password”</td><td>Check for typos, or use <b>Forgot password?</b></td></tr>
    <tr><td>No matches appear</td><td>Matching is automatic and keeps running – you will be notified. Make sure the category, place and time are right; edit the report to improve them.</td></tr>
    <tr><td>AI details look basic</td><td>The AI service may have been busy; FindBack used your text instead and retries the AI automatically the next time you open the app.</td></tr>
    <tr><td>Can’t see a found item’s photo</td><td>That’s intentional – found items stay private until the finder approves your claim.</td></tr>
    <tr><td>“That doesn’t match” when claiming</td><td>Try a simpler answer (key word only). You have 3 attempts per item.</td></tr>
    <tr><td>No phone notifications</td><td>Allow notifications for FindBack in Android settings. Alerts arrive while the app is open or in the background; when it’s fully closed you’ll see them in the app next time.</td></tr>
    <tr><td>Can’t install the APK</td><td>Allow installs from your browser / Files app (Chapter 1) and choose <b>Install anyway</b> if Play Protect asks.</td></tr>
    <tr><td>Web app loads slowly the first time</td><td>The first visit downloads the app (a few seconds); later visits are faster.</td></tr>
  </table>
  <h3 class="sec">Links</h3>
  <div class="links-plain">
    ${linkCard('🌐', 'Live web app', LINKS.web, 'Open in any browser')}
    ${linkCard('🤖', 'Android APK (Google Drive)', LINKS.apk, 'Download and install on Android')}
    ${linkCard('💻', 'GitHub repository', LINKS.repo, 'Source code and documentation')}
  </div>
</section>
</body></html>`;

fs.mkdirSync(path.dirname(OUT_HTML), { recursive: true });
fs.writeFileSync(OUT_HTML, html);
execFileSync('C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe', [
  '--headless=new', '--disable-gpu', '--no-pdf-header-footer',
  `--user-data-dir=${path.join(process.env.TEMP, 'fb-chrome-pdf')}`,
  `--print-to-pdf=${OUT_PDF}`, 'file:///' + OUT_HTML.replace(/\\/g, '/'),
], { stdio: 'ignore' });
console.log('wrote', OUT_PDF);
