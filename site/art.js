const $ = s => document.querySelector(s), root = document.documentElement;
const RED = '#DC223C', INK = '#0D0D0D';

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

// The seven corners of arrow_outline, in core/document.blood.
function arrowOutline([x1, y1], [x2, y2], width) {
  const dx = x2 - x1, dy = y2 - y1, len = Math.hypot(dx, dy);
  if (!len) return [];
  const w = width * Math.min(1, len / (5 * width)), head = 2.6 * w, neck = len - .84 * head, barb = len - head;
  const at = (d, side) => [x1 + dx / len * d - dy / len * side, y1 + dy / len * d + dx / len * side];
  return [at(0, .24 * w), at(neck, .24 * w), at(barb, w), [x2, y2], at(barb, -w), at(neck, -.24 * w), at(0, -.24 * w)];
}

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
