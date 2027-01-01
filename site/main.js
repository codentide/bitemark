const $ = s => document.querySelector(s), root = document.documentElement;
const RED = '#DC223C', INK = '#0D0D0D';
const WORDS = {
  en: { title: 'Bitemark, a screenshot tool for macOS', note: 'the deploy went out here', copied: 'Copied', failed: 'This browser did not let the page copy the image. Save works.', paste: 'It is on your clipboard. Paste it in a chat.', canvas: 'A capture of a chart. Drag on it to draw.', label: 'Text of the label' },
  es: { title: 'Bitemark, una app de capturas para macOS', note: 'aquí salió el deploy', copied: 'Copiado', failed: 'Este navegador no dejó copiar la imagen. Guardar sí funciona.', paste: 'Ya está en tu portapapeles. Pégala en un chat.', canvas: 'Una captura de un gráfico. Arrastra para dibujar.', label: 'Texto de la etiqueta' },
};
const say = () => WORDS[root.lang];
const wait = ms => new Promise(r => setTimeout(r, ms));

/* ---- The art: heights with a light on them, in ordered dithering. ---- */
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + .5) / 16);
const hash = (x, y) => { const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); };
const step = (a, b, v) => { v = Math.min(1, Math.max(0, (v - a) / (b - a))); return v * v * (3 - 2 * v); };
const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
const INKS = { red: [[220, 34, 60], [244, 122, 138]], grey: [[163, 163, 163], [255, 255, 255]] };
// Where the light is until the mouse moves, in the units of the shapes.
const SUN = [-2.2, -2.4];

// `shape` gives the height at a point, or null outside. Both axes count half heights of the canvas from its center.
// `skin` gives how much light the surface returns, negative where it is red.
function sculpt(canvas, shape, { ink = 'grey', cell = 3, skin = () => 1 } = {}) {
  const c = canvas.getContext('2d'); let w = 0, h = 0, map = null;
  const self = {
    canvas,
    build() {
      const box = canvas.getBoundingClientRect(); w = Math.round(box.width / cell); h = Math.round(box.height / cell);
      if (!w || !h) return;
      canvas.width = w; canvas.height = h; map = new Float32Array(w * h * 4).fill(NaN);
      const e = .017, at = (u, v, z) => shape(u, v) ?? z - .012;
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
        const u = (x - w / 2) / (h / 2), v = (y - h / 2) / (h / 2), z = shape(u, v);
        if (z === null) continue;
        const nx = (z - at(u + e, v, z)) / e, ny = (z - at(u, v + e, z)) / e, i = (y * w + x) * 4;
        map[i] = nx; map[i + 1] = ny; map[i + 2] = Math.hypot(nx, ny, 1); map[i + 3] = skin(u, v);
      }
      self.light(...SUN);
    },
    light(lx, ly) {
      if (!map) return;
      // It lights what is under it, and far away it comes from that side.
      const img = c.createImageData(w, h), wide = w / h, away = Math.hypot(lx, ly), up = Math.max(1.15, away * .75), all = Math.hypot(away, up);
      for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
        const i = (y * w + x) * 4, l = map[i + 2]; if (l !== l) continue;
        const u = (x - w / 2) / (w / 2), v = (y - h / 2) / (h / 2), back = Math.abs(map[i + 3]), t = BAYER[y % 4 * 4 + x % 4];
        const px = lx - u * wide, py = ly - v, far = Math.hypot(px, py, up), d = (map[i] * px + map[i + 1] * py + up) / far / l;
        const lum = back * Math.max(.04, d * .62 - .04 + (u * lx + v * ly) / all * .26 + Math.pow(Math.max(0, d), 10) * .5);
        const tone = lum - .62 > t * .5 ? 1 : lum > t * .8 ? 0 : -1; if (tone < 0) continue;
        img.data.set([...INKS[map[i + 3] < 0 ? 'red' : ink][tone], 255], (y * w + x) * 4);
      }
      c.putImageData(img, 0, 0);
    },
  };
  return self;
}

// A window with a bite. Each bite is a circle with the marks of the teeth on its edge.
const mouthful = (x, y, r, from = 0, to = 360) => { const out = [[x, y, r]]; for (let a = from; a < to; a += 19 * .68 / r) out.push([x + r * Math.cos(a * Math.PI / 180), y + r * Math.sin(a * Math.PI / 180), r * .257]); return out; };
const FIRST = mouthful(.96, -.94, .68, 92, 186);
let bites = [FIRST];
function bitten(u, v) {
  u /= .77; v /= .77;
  let d = Math.min(.93 - Math.abs(u + .012 * v), .93 - Math.abs(v - .025 * u));
  if (d < 0) return null;
  for (const bite of bites) for (const [x, y, r] of bite) { d = Math.min(d, Math.hypot(u - x, v - y) - r); if (d < 0) return null; }
  let z = .3 * step(0, .13, d);
  z -= .06 * (step(-.6, -.575, v) - step(-.545, -.52, v)) * step(.1, .16, d);
  for (const x of [-.7, -.54, -.38]) z -= .09 * (1 - step(.03, .06, Math.hypot(u - x, v + .74)));
  return z * .77;
}
const box = (u, v, x, y, w, h) => Math.min(w - Math.abs(u - x), h - Math.abs(v - y));
// The hand of the watch, at 3, and its hours.
const hand = (u, v) => Math.max(box(u, v, .2, 0, .24, .045), .1 - Math.hypot(u, v));
const ticks = (u, v) => { const a = Math.round(Math.atan2(v, u) / (Math.PI / 6)) * Math.PI / 6, x = u * Math.cos(a) + v * Math.sin(a), y = v * Math.cos(a) - u * Math.sin(a); return box(x, y, .47, 0, .055, .022); };
// How far inside of an outline a point is, negative outside.
function inside(points, x, y) {
  let d = Infinity, within = false;
  points.forEach(([x1, y1], i) => {
    const [x2, y2] = points[(i + 1) % points.length], ex = x2 - x1, ey = y2 - y1, t = Math.min(1, Math.max(0, ((x - x1) * ex + (y - y1) * ey) / (ex * ex + ey * ey)));
    d = Math.min(d, Math.hypot(x - x1 - ex * t, y - y1 - ey * t));
    if (y1 > y !== y2 > y && x < ex * (y - y1) / ey + x1) within = !within;
  });
  return within ? d : -d;
}
// A chart with an arrow that leaves it.
const PAST = arrowOutline([-.3, .32], [.95, -.63], .27);
const chart = (u, v) => box(u, v, -.35, .18, .72, .5);
const bars = (u, v) => Math.max(...[.3, .44, .22, .52, .36, .46].map((h, i) => box(u, v, -.9 + i * .22, .6 - h / 2, .07, h / 2)));
const SKINS = {
  // A ball turns away from the light fast, so it returns more of it.
  moon: () => 1.45,
  grow: (u, v) => inside(PAST, u, v) > 0 ? -2.9 : v < -.17 ? 1 : bars(u, v) > 0 ? .3 : 2,
  watch(u, v) { v -= .1; return Math.hypot(u, v) > .56 ? 1.25 : hand(u, v) > 0 ? -2.2 : ticks(u, v) > 0 ? 2.4 : .42; },
  board(u, v) {
    if (Math.max(box(u, v, 0, -.68, .24, .11), .12 - Math.hypot(u, v + .8)) > 0) return -1.6;
    if (box(u, v, 0, .14, .48, .54) < .03) return .62;
    return v > .5 - Math.max(0, .5 - Math.abs(u + .16) * 1.25, .3 - Math.abs(u - .26) * 1.1) ? .3 : Math.hypot(u - .24, v + .14) < .1 ? -2.4 : 1.9;
  },
  lock: (u, v) => Math.max(.11 - Math.hypot(u, v - .32), box(u, v, 0, .48, .045, .16)) > 0 ? .05 : 1.1,
  hills: (u, v) => (u - .18) ** 2 + (v + .34) ** 2 < .05 ? -1.5 : 1,
};
const SHAPES = {
  grow(u, v) {
    const a = inside(PAST, u, v), d = chart(u, v); if (a > 0) return .34 + .13 * step(0, .08, a);
    if (d < 0) return null;
    return .24 * step(0, .08, d) - .05 * step(0, .02, .018 - Math.abs(v + .17)) + .05 * step(0, .025, bars(u, v));
  },
  moon(u, v) {
    const p = Math.hypot(u, v), r = .74; if (p > r) return null;
    let z = Math.sqrt(r * r - p * p);
    for (const [x, y, s] of [[-.22, -.2, .17], [.2, .12, .22], [-.3, .28, .12], [.12, -.42, .1], [.42, -.16, .09], [-.02, .5, .1], [-.52, 0, .08]]) { const q = Math.hypot(u - x, v - y) / s; z -= .24 * s * (1 - step(.55, 1, q)) - .09 * s * (step(.7, 1, q) - step(1, 1.35, q)); }
    return z;
  },
  watch(u, v) {
    v -= .1; const p = Math.hypot(u, v), d = Math.max(.7 - p, box(u, v, 0, -.84, .15, .08), box(u, v, 0, -.74, .06, .08), box((u - v) * .707, (u + v) * .707, .78, 0, .05, .09));
    if (d < 0) return null;
    let z = .34 * step(0, .11, d); if (p > .7) return z;
    z -= .2 * step(.11, .15, .7 - p) + .06 * p;
    return z + .1 * step(0, .035, hand(u, v)) + .05 * step(0, .02, ticks(u, v));
  },
  board(u, v) {
    const grip = Math.max(box(u, v, 0, -.68, .24, .11), .12 - Math.hypot(u, v + .8)), d = Math.max(box(u, v, 0, .06, .62, .78), grip); if (d < 0) return null;
    return .26 * step(0, .09, d) + .22 * step(0, .07, grip) - .08 * step(0, .03, box(u, v, 0, .14, .48, .54));
  },
  lock(u, v) {
    const ring = v < .05 ? .12 - Math.abs(Math.hypot(u, Math.min(0, v + .32)) - .38) : -1, body = box(u, v, 0, .4, .62, .46), d = Math.max(ring, body); if (d < 0) return null;
    return body > 0 ? .2 + .34 * Math.sqrt(Math.max(0, 1 - (u / .66) ** 2)) + .1 * step(0, .08, body) : .9 * Math.sqrt(Math.max(0, .0144 - (.12 - ring) ** 2)) * 1.4;
  },
  hills(u, v) {
    const s = .05 - (u - .18) ** 2 - (v + .34) ** 2; if (s > 0) return Math.sqrt(s) * 1.3;
    const near = .42 + .16 * Math.sin(u * 2.1 + 2.2) + .03 * Math.sin(u * 7), far = .04 + .3 * Math.sin(u * 2.7 + .2) + .05 * Math.sin(u * 9 + 1);
    if (v > near) return .5 * Math.sqrt(v - near) + .1 * Math.sin(u * 3 + 1) + .012 * Math.sin(u * 17 + v * 12);
    if (v > far) return .6 * Math.sqrt(v - far) + .16 * Math.sin(u * 5.4 + .6) + .02 * Math.sin(u * 15 - v * 9);
    return null;
  },
};
// A mouth as wide as the page. `shut` goes from 0 to 1. The fangs stand at both sides of the title.
let shut = 0, upper = [], lower = [];
const gumAt = () => .98 - .3 * shut;
// How wide a tooth is from its gum, at 0, to its tip, at 1.
const FANG = k => Math.pow(1 - k, .78), FLAT = k => Math.sqrt(1 - k ** 5), MOLAR = k => Math.pow(1 - k * k, .62);
function grow() {
  const title = $('.end h2').getBoundingClientRect().width, tall = $('#jaw').getBoundingClientRect().height, small = innerWidth < 860;
  const half = small ? .11 : .15, at = title / tall + (small ? .03 : .1) + half;
  // Half of a jaw, from the middle out. The other half is its mirror.
  const row = (eye, wide, len, front, back) => {
    const teeth = [], inner = (eye - wide) / front.length;
    front.forEach((l, i) => teeth.push({ x: (i + .5) * inner, half: inner * .47, len: l, form: FLAT, lean: 0 }));
    teeth.push({ x: eye, half: wide, len, form: FANG, lean: wide * .45 });
    for (let i = 0, x = eye + wide; x < 6; i++, x += .3) teeth.push({ x: x + .15, half: .14, len: Math.max(back[2], back[0] - i * back[1]), form: MOLAR, lean: 0 });
    return teeth;
  };
  upper = row(at, half, small ? .62 : .8, [.2, .17], [.27, .03, .15]);
  lower = row(at - half * 1.55, half * .74, .33, [.15, .17], [.24, .025, .13]);
}
// The height at a point of the mouth, and whether it is gum.
function mouthAt(u, v) {
  const y = Math.abs(v), x = Math.abs(u), gum = gumAt(); let z = null;
  for (const t of v < 0 ? upper : lower) {
    if (x < t.x - t.half * 1.6 || x > t.x + t.half * 1.6) continue;
    const k = (gum - y) / t.len; if (k >= 1) continue;
    const d = x - t.x + t.lean * Math.max(0, k) ** 2, across = d / t.half;
    // The gum goes up over each tooth, and comes down between two.
    if (y > gum - .03 + .055 * Math.max(0, 1 - across * across)) continue;
    const w = t.half * (k > 0 ? t.form(k) : 1);
    if (Math.abs(d) < w) z = Math.max(z ?? 0, .8 * Math.sqrt(w * w - d * d) + .02);
  }
  if (z !== null) return [z, false];
  return y > gum - .03 ? [.16 + .5 * Math.sqrt(y - gum + .03), true] : null;
}
const jaw = (u, v) => { const p = mouthAt(u, v); return p && p[0]; };
// White teeth in red gums, which dissolve at the edges.
const gums = (u, v) => mouthAt(u, v)[1] ? (v < 0 ? -2.5 : -1.25) * step(0, .26, 1.02 - Math.abs(v)) : v < 0 ? 1.9 : 1.3;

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
function sky() {
  const canvas = $('#sky'), r = canvas.getBoundingClientRect(), w = Math.round(r.width / 3), h = Math.round(r.height / 3), c = canvas.getContext('2d');
  canvas.width = w; canvas.height = h;
  // No star behind something to read, nor behind the window.
  const busy = [...document.querySelectorAll('.top > *, .lead h1, .lead p, .cmd, .under, .sel .ink, .sel .tri')].map(e => e.getBoundingClientRect()).filter(b => b.width), art = $('#art').getBoundingClientRect();
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    if (hash(x, y) < .9965) continue;
    const X = r.left + x * 3, Y = r.top + y * 3; if (hash(y, x) > 1.1 - y / h) continue;
    if (busy.some(b => X > b.left - 14 && X < b.right + 14 && Y > b.top - 10 && Y < b.bottom + 10)) continue;
    if (bitten((X - art.left - art.width / 2) / (art.height / 2), (Y - art.top - art.height / 2) / (art.height / 2)) !== null) continue;
    c.fillStyle = hash(x + 7, y) > .75 ? RED : hash(x, y + 3) > .5 ? '#E3E1DD' : '#7F7F7F'; c.fillRect(x, y, 1, 1);
  }
}

/* ---- The editor. Shapes and measures are the ones of the app. ---- */
// The seven corners of arrow_outline, in core/document.blood.
function arrowOutline([x1, y1], [x2, y2], width) {
  const dx = x2 - x1, dy = y2 - y1, len = Math.hypot(dx, dy);
  if (!len) return [];
  const w = width * Math.min(1, len / (5 * width)), head = 2.6 * w, neck = len - .84 * head, barb = len - head;
  const at = (d, side) => [x1 + dx / len * d - dy / len * side, y1 + dy / len * d + dx / len * side];
  return [at(0, .24 * w), at(neck, .24 * w), at(barb, w), [x2, y2], at(barb, -w), at(neck, -.24 * w), at(0, -.24 * w)];
}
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
  size = { w, h }; origin = [Math.round((W - w) / 2), air];
  if (first) example();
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
  const { a, box } = typing, text = box.textContent.replace(/\s+/g, ' ').trim();
  typing = null; box.remove();
  if (keep && text) { touched(); marks.push({ kind: 'text', a, text }); }
  draw();
}
view.onpointerdown = e => {
  if (e.button) return;
  e.preventDefault(); const a = place(e);
  if (tool === 'text') return typing ? done(true) : write(a);
  done(true); view.setPointerCapture(e.pointerId); draft = { kind: tool, a, b: a };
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
