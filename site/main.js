/* ---- The page. The art is in art.js, which loads first. ---- */
const WORDS = {
  en: { title: 'Bitemark, a screenshot tool for macOS', note: 'the deploy went out here', copied: 'Copied', failed: 'This browser did not let the page copy the image. Save works.', paste: 'It is on your clipboard. Paste it in a chat.', canvas: 'A capture of a chart. Drag on it to draw.', label: 'Text of the label' },
  es: { title: 'Bitemark, una app de capturas para macOS', note: 'aquí salió el deploy', copied: 'Copiado', failed: 'Este navegador no dejó copiar la imagen. Guardar sí funciona.', paste: 'Ya está en tu portapapeles. Pégala en un chat.', canvas: 'Una captura de un gráfico. Arrastra para dibujar.', label: 'Texto de la etiqueta' },
};
const say = () => WORDS[root.lang];
const wait = ms => new Promise(r => setTimeout(r, ms));

const stage = $('#stage'), hero = sculpt($('#art'), bitten, { ink: 'red' }), mouth = sculpt($('#jaw'), jaw, { cell: 4, skin: gums });
const pieces = [hero, mouth, ...[...document.querySelectorAll('[data-art]')].map(c => sculpt(c, SHAPES[c.dataset.art], { cell: 2, skin: SKINS[c.dataset.art] }))];
stage.onclick = e => {
  const r = stage.getBoundingClientRect(), at = e.detail ? [e.clientX, e.clientY] : [r.left + r.width * (.25 + Math.random() * .5), r.top + r.height * (.3 + Math.random() * .5)];
  // After the last bite there is a new window.
  if (bites.length > 8) bites = [FIRST];
  else bites.push(mouthful((at[0] - r.left - r.width / 2) / (r.height / 2) / .77, (at[1] - r.top - r.height / 2) / (r.height / 2) / .77, .3));
  hero.build();
};
// The light and the warm dots follow the pointer, in steps.
let pointer = null, last = 0;
function follow() {
  const now = performance.now(); if (!pointer || now - last < 70) return; last = now;
  const [x, y] = pointer, heat = $('#heat');
  heat.style.visibility = 'visible'; heat.style.transform = `translate(${Math.round(x / 16) * 16}px,${Math.round((y + scrollY) / 16) * 16}px)`;
  for (const p of pieces) {
    const r = p.canvas.getBoundingClientRect(); if (r.bottom < 0 || r.top > innerHeight) continue;
    p.light((x - r.left - r.width / 2) / (r.height / 2), (y - r.top - r.height / 2) / (r.height / 2));
  }
}
if (!calm) addEventListener('pointermove', e => { if (e.pointerType === 'mouse') { pointer = [e.clientX, e.clientY]; requestAnimationFrame(follow); } });
document.documentElement.addEventListener('pointerleave', () => { $('#heat').style.visibility = 'hidden'; pointer = null; });
function close() {
  const r = mouth.canvas.getBoundingClientRect(), seen = Math.min(1, Math.max(0, (innerHeight - r.top) / (r.height + 60) - .25) / .75), to = calm ? 1 : Math.round(seen * 7) / 7;
  if (to !== shut) { shut = to; mouth.build(); }
}
addEventListener('scroll', close, { passive: true });
/* ---- The editor. Shapes and measures are the ones of the app. ---- */
// The four cuts of label_outline: part of the width, and 24ths of the height.
const CUTS = [
  [[0, 2, 0], [.34, .5, 0], [1, 1.5, 0], [1, 23, -2], [.61, 24, 0], [0, 22.5, 1.5]],
  [[0, .5, 2], [.58, 1.5, 0], [1, 0, -1], [1, 22, 0], [.4, 23.5, 0], [0, 24, 0]],
  [[0, 1, .5], [.72, 0, 0], [1, 1.5, -2.5], [1, 24, 0], [.28, 22.5, 0], [0, 23.5, 0]],
  [[0, 0, 1.5], [.45, 1, 0], [1, .5, 0], [1, 23.5, -1.5], [.66, 22.5, 0], [0, 23, 0]],
];
const labelOutline = (w, h, cut) => CUTS[cut % 4].map(([p, y, x]) => [p * w + x * h / 24, y * h / 24]);
const WIDTH = 7, LABEL_H = 32, PAD = 10, FONT = '700 20px "JetBrains Mono",monospace';

const mat = $('#mat'), view = $('#view'), ctx = view.getContext('2d');
let tool = 'arrow', marks = [], draft = null, typing = null, size = {}, origin = [0, 0], first = true, saved = false;

function fill(c, points) { c.beginPath(); points.forEach(p => c.lineTo(...p)); c.closePath(); c.fill(); }

// The capture is a made up dashboard, drawn here: the page has no pictures.
function capture(c) {
  const { w, h } = size, r = (x, y, a, b, f) => { c.fillStyle = f; c.fillRect(x, y, a, b); };
  const t = (s, x, y, f, px, align = 'left') => { c.fillStyle = f; c.font = `400 ${px}px "JetBrains Mono",monospace`; c.textAlign = align; c.fillText(s, x, y); };
  const small = w < 500, days = 'tue wed thu fri sat sun mon tue wed'.split(' ').slice(small ? 2 : 0), all = [62, 74, 70, 81, 12, 66, 78, 84, 90].slice(small ? 2 : 0);
  r(0, 0, w, h, '#F4F3F0'); r(0, 0, w, 40, '#E3E1DD');
  t('shop / orders by day', 16, 25, '#3A3733', small ? 12 : 14); t(`last ${all.length} days`, w - 16, 25, '#646464', small ? 12 : 14, 'right');
  const left = 56, wide = (w - left - 16) / all.length, base = h - 40, tall = base - 68;
  for (const g of [0, 50, 100]) { const y = base - tall * g / 100; r(left - 4, y, w - left - 12, 1, '#D6D3CD'); t(g * 10, left - 12, y + 4, '#646464', 12, 'right'); }
  all.forEach((n, i) => { const q = tall * n / 100, gap = small ? 4 : 6; r(left + i * wide + gap, base - q, wide - gap * 2, q, n === 12 ? '#7F7F7F' : '#3A3733'); t(days[i], left + (i + .5) * wide, base + 20, '#646464', 12, 'center'); });
  const low = all.indexOf(12);
  return [left + (low + .5) * wide, base - tall * .12];
}
function paint(c, m, cut) {
  c.fillStyle = c.strokeStyle = RED;
  if (m.kind === 'arrow') fill(c, arrowOutline(m.a, m.b, WIDTH));
  if (m.kind === 'frame') { c.lineWidth = 4; c.lineJoin = 'miter'; c.strokeRect(Math.min(m.a[0], m.b[0]), Math.min(m.a[1], m.b[1]), Math.abs(m.a[0] - m.b[0]), Math.abs(m.a[1] - m.b[1])); }
  if (m.kind === 'text') {
    fill(c, labelOutline(textWidth(m.text), LABEL_H, cut).map(([x, y]) => [m.a[0] + x, m.a[1] + y]));
    c.fillStyle = INK; c.font = FONT; c.textAlign = 'left'; c.fillText(m.text, m.a[0] + PAD, m.a[1] + 23);
  }
}
function paintAll(c) { let cut = 0; for (const m of draft ? [...marks, draft] : marks) paint(c, m, m.kind === 'text' ? cut++ : 0); }
function textWidth(s) { ctx.font = FONT; return ctx.measureText(s).width + PAD * 2; }

// What goes in the image: the capture, and the marks that fall outside of it.
function area() {
  let [l, t, r, b] = [0, 0, size.w, size.h];
  for (const m of draft ? [...marks, draft] : marks) {
    const pts = m.kind === 'arrow' ? arrowOutline(m.a, m.b, WIDTH) : m.kind === 'text' ? [m.a, [m.a[0] + textWidth(m.text), m.a[1] + LABEL_H]]
      : [[Math.min(m.a[0], m.b[0]) - 2, Math.min(m.a[1], m.b[1]) - 2], [Math.max(m.a[0], m.b[0]) + 2, Math.max(m.a[1], m.b[1]) + 2]];
    for (const [x, y] of pts) { l = Math.min(l, x); t = Math.min(t, y); r = Math.max(r, x); b = Math.max(b, y); }
  }
  [l, t, r, b] = [Math.floor(l), Math.floor(t), Math.ceil(r), Math.ceil(b)];
  return { x: l, y: t, w: r - l, h: b - t };
}
function ground(c, x0, y0, w, h) {
  c.fillStyle = INK; c.fillRect(x0, y0, w, h); c.fillStyle = '#23211E';
  const from = (v, o) => Math.floor((v + o) / 16) * 16 - o + 7;
  for (let y = from(y0, origin[1]); y < y0 + h; y += 16) for (let x = from(x0, origin[0]); x < x0 + w; x += 16) c.fillRect(x, y, 2, 2);
}
function draw() {
  const k = Math.min(3, devicePixelRatio || 1), W = mat.clientWidth, H = mat.clientHeight;
  if (view.width !== Math.round(W * k) || view.height !== Math.round(H * k)) { view.width = Math.round(W * k); view.height = Math.round(H * k); }
  ctx.setTransform(k, 0, 0, k, origin[0] * k, origin[1] * k);
  ground(ctx, -origin[0], -origin[1], W, H); capture(ctx); paintAll(ctx);
  const a = area(), [l, t, r, b] = [a.x - 5, a.y - 5, a.x + a.w + 5, a.y + a.h + 5], mx = Math.round((l + r) / 2 - 6), my = Math.round((t + b) / 2 - 6);
  ctx.fillStyle = '#646464';
  for (const y of [t, b - 1]) for (const x of [l, mx, r - 12]) ctx.fillRect(x, y, 12, 1);
  for (const x of [l, r - 1]) for (const y of [t, my, b - 12]) ctx.fillRect(x, y, 1, 12);
  $('#size').textContent = `${a.w} × ${a.h}`;
  $('#undo').disabled = !marks.length && !typing;
  document.querySelectorAll('[data-tool]').forEach(e => e.setAttribute('aria-pressed', e.dataset.tool === tool));
  document.querySelectorAll('[data-state]').forEach(e => e.hidden = (e.dataset.state === 'saved') !== saved);
}
function example() {
  const [x, y] = capture(ctx), text = say().note, w = textWidth(text), at = Math.min(Math.max(12, x - w / 2), size.w - w + (size.w < 500 ? 8 : -12)), top = size.h * (size.w < 500 ? .3 : .34);
  marks = [{ kind: 'arrow', a: [x, top + 48], b: [x, y - 8] }, { kind: 'text', a: [at, top], text }];
}
function layout() {
  const W = mat.clientWidth, H = mat.clientHeight, air = W < 600 ? 16 : 32, w = Math.min(880, W - air * 2), h = H - air * 2;
  if (w === size.w && h === size.h) return draw();
  // The marks keep pointing at the same place of the capture, which is drawn again with the new size.
  const move = ([x, y]) => [x * w / size.w, y * h / size.h];
  if (!first) for (const m of marks) { m.a = move(m.a); if (m.b) m.b = move(m.b); }
  if (typing) typing.a = move(typing.a);
  size = { w, h }; origin = [Math.round((W - w) / 2), air];
  if (first) example();
  if (typing) { typing.box.style.left = `${typing.a[0] + origin[0]}px`; typing.box.style.top = `${typing.a[1] + origin[1]}px`; }
  draw();
}
function touched() { first = false; saved = false; $('#said').textContent = ''; }

const place = e => { const r = mat.getBoundingClientRect(); return [e.clientX - r.left - origin[0], e.clientY - r.top - origin[1]]; };
function write(a) {
  const box = document.createElement('span');
  box.className = 'typing'; box.contentEditable = 'plaintext-only'; if (box.contentEditable !== 'plaintext-only') box.contentEditable = 'true';
  box.setAttribute('role', 'textbox'); box.setAttribute('aria-label', say().label); box.spellcheck = false;
  a = [Math.round(a[0] - PAD), Math.round(a[1] - LABEL_H / 2)];
  box.style.left = `${a[0] + origin[0]}px`; box.style.top = `${a[1] + origin[1]}px`;
  const cut = () => { box.style.clipPath = `polygon(${labelOutline(box.offsetWidth, LABEL_H, marks.filter(m => m.kind === 'text').length).map(p => p.map(v => `${v}px`).join(' ')).join(',')})`; };
  box.oninput = cut; box.onblur = () => done(true);
  box.onkeydown = e => { e.stopPropagation(); if (e.key === 'Enter' && !e.isComposing) { e.preventDefault(); done(true); } if (e.key === 'Escape') done(false); };
  typing = { a, box }; mat.append(box); cut(); box.focus(); draw();
}
function done(keep) {
  if (!typing) return;
  const { a, box } = typing, text = box.textContent.replace(/\s+/g, ' ').trim(), focused = document.activeElement === box;
  typing = null; box.remove(); if (focused) hold();
  if (keep && text) { touched(); marks.push({ kind: 'text', a, text }); }
  draw();
}
view.onpointerdown = e => {
  if (e.button) return;
  e.preventDefault(); const a = place(e);
  if (tool === 'text') return typing ? done(true) : write(a);
  done(true); hold(); view.setPointerCapture(e.pointerId); draft = { kind: tool, a, b: a };
};
view.onpointermove = e => { if (draft) { draft.b = place(e); draw(); } };
// Below 8 points a drag is mostly jitter.
view.onpointerup = () => { if (draft && Math.hypot(draft.b[0] - draft.a[0], draft.b[1] - draft.a[1]) >= 8) { touched(); marks.push(draft); } draft = null; draw(); };
view.onpointercancel = () => { draft = null; draw(); };
function undo() { if (typing) done(false); else { touched(); marks.pop(); draw(); } }
document.querySelectorAll('[data-tool]').forEach(e => e.onclick = () => { done(true); tool = e.dataset.tool; draw(); });
$('#undo').onclick = undo;

function picture() {
  done(true);
  const a = area(), out = document.createElement('canvas'), c = out.getContext('2d');
  out.width = a.w * 2; out.height = a.h * 2; c.setTransform(2, 0, 0, 2, -a.x * 2, -a.y * 2);
  ground(c, a.x, a.y, a.w, a.h); capture(c); paintAll(c);
  return new Promise((ok, no) => out.toBlob(b => b ? ok(b) : no(new Error('no image')), 'image/png'));
}
// The jaws of the Copy button: three steps to close and three to open.
function jaws(closed) {
  if (closed >= 1) return '<path d="M0 0H80V28H0z"/>';
  const gum = 14 - (1 - closed) * 20; let d = `M0 -28H80V${gum}H0zM0 ${28 - gum}H80V56H0z`;
  [7, 15, 7, 15, 7].forEach((l, i) => d += `M${i * 16} ${gum}h16l-8 ${l}z`);
  [9, 12, 9, 9].forEach((l, i) => d += `M${i * 16 + 8} ${28 - gum}h16l-8 ${-l}z`);
  return `<path d="${d}"/>`;
}
let biting = 0;
async function bite() {
  const me = ++biting, svg = $('#jaws'), words = $('#copyWords'), plain = words.dataset.plain ||= words.innerHTML;
  if (!matchMedia('(prefers-reduced-motion:reduce)').matches) {
    words.style.visibility = 'hidden';
    for (const s of [1, 2, 3, 3, 2, 1]) { svg.innerHTML = jaws(s / 3); await wait(60); if (me !== biting) return; }
    svg.innerHTML = ''; words.style.visibility = '';
  }
  words.textContent = say().copied; await wait(1500);
  if (me === biting) words.innerHTML = plain;
}
async function copyImage() {
  try {
    // Safari needs the promise, not its result.
    await navigator.clipboard.write([new ClipboardItem({ 'image/png': picture() })]);
    bite(); $('#said').textContent = say().paste;
  } catch { $('#said').textContent = say().failed; }
}
$('#copy').onclick = copyImage;
$('#save').onclick = async () => {
  const url = URL.createObjectURL(await picture()), a = document.createElement('a');
  a.href = url; a.download = 'bitemark.png'; a.click(); setTimeout(() => URL.revokeObjectURL(url), 1000);
  saved = true; draw();
};
// The shortcuts only work with the focus in the editor. Some browsers do not give it to a button that is clicked.
function hold() { const e = $('#editor'); if (!e.contains(document.activeElement)) e.focus({ preventScroll: true }); }
$('#editor').addEventListener('click', () => { if (!typing) hold(); });
$('#editor').onkeydown = e => {
  if (!(e.metaKey || e.ctrlKey) || typing) return;
  const act = { z: undo, c: copyImage, s: () => $('#save').click() }[e.key.toLowerCase()];
  if (act) { e.preventDefault(); act(); }
};

/* ---- The rest of the page. ---- */
document.querySelectorAll('.cmd').forEach(box => {
  const button = box.querySelector('button'), plain = button.innerHTML;
  button.onclick = async () => {
    const code = box.querySelector('code');
    try { await navigator.clipboard.writeText(code.textContent.trim()); button.textContent = say().copied; setTimeout(() => button.innerHTML = plain, 1500); }
    catch { getSelection().selectAllChildren(code); }
  };
});
function speak(lang, keep) {
  root.lang = lang; document.title = say().title; view.setAttribute('aria-label', say().canvas); $('#said').textContent = '';
  document.querySelectorAll('[data-lang]').forEach(b => b.setAttribute('aria-pressed', b.dataset.lang === lang));
  document.querySelectorAll('[data-en]').forEach(e => e.setAttribute('aria-label', e.dataset[lang]));
  if (keep) try { localStorage.setItem('lang', lang); } catch {}
  if (first && size.w) example();
  layout(); grow(); mouth.build();
}
document.querySelectorAll('[data-lang]').forEach(b => b.onclick = () => speak(b.dataset.lang, true));
// The same seven corners, next to the code that gives them.
{
  const pts = arrowOutline([26, 148], [276, 40], 42), svg = $('#points'), lines = [...document.querySelectorAll('.code [data-i]')];
  svg.innerHTML = `<polygon points="${pts.join(' ')}" fill="${RED}"/>` + pts.map(([x, y], i) => `<g data-i="${i + 1}"><rect x="${x - 9}" y="${y - 9}" width="18" height="18"/><text x="${x}" y="${y + 4}">${i + 1}</text></g>`).join('');
  const all = [...lines, ...svg.querySelectorAll('g')], show = n => all.forEach(e => e.classList.toggle('on', e.dataset.i === n));
  all.forEach(e => { e.onpointerenter = e.onclick = () => show(e.dataset.i); e.onpointerleave = () => show(); });
}
speak(root.lang);
let wide = 0;
const all = () => { layout(); if (innerWidth !== wide) { wide = innerWidth; sky(); grow(); close(); pieces.forEach(p => p.build()); } };
all(); addEventListener('resize', all); document.fonts.load(FONT).then(() => { if (first) example(); draw(); grow(); mouth.build(); });
