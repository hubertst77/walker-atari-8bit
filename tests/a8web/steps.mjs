/* Enemies between two bytes of the screen: the picture is computed here from the plain shape and
 * mask for each position and compared with the buffer the game has just drawn.
 * Usage: node steps.mjs walker-test.atr LISTING   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, x, i = 0) => m.mmu.write(sym(n) + i, x, 0);
const line = () => { for (let i = 0; i < 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) line();
const GROUPS = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, HELIACT: 1, PLANEACT: 1, BOMBERACT: 1, CLIMBERACT: 1, TRUCKACT: 1,
  TOWERACT: 1, BOMBTIMER: 1, CRATEACT: 1, 'adr.MINEACT': 3, 'adr.ESHACT': 4, 'adr.EXPACT': 3, PENDINGCNT: 1, FIRECOOL: 1 };
const clear = () => { for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) put(n, 0, i); put('WAVETIMER', 90); put('SHIELD', 100); };
// readyBuf names a buffer from the moment it is finished
function picture(set) {
  clear(); set?.();
  let g = 0; while (v('READYBUF') !== 0xFF) { line(); if (++g > 90000) fail('stands still'); }
  while (v('READYBUF') === 0xFF) { line(); if (++g > 90000) fail('stands still'); }
  const b = v('READYBUF'), out = [];
  if (b > 2) fail('no buffer');
  for (let y = 0; y < 144; y++) { const r = sym('adr.ROW_ADDR') + 2 * (144 * b + y), a = mem(r) + 256 * mem(r + 1); for (let x = 0; x < 40; x++) for (let k = 6; k >= 0; k -= 2) out.push(mem(a + x) >> k & 3); }
  return out;
}
for (let i = 0; i < 12; i++) picture();
const empty = picture();
// Every other picture of the run is used while the game starts and then lost.
const STEPS = rd(new URL('../../assets_bin/men_steps.bin', import.meta.url));
const bits = (a, w, h) => Array.from({ length: h }, (_, y) => Array.from({ length: 4 * w }, (_, x) => (a >= 0x10000 ? STEPS[a - 0x10000 + y * w + (x >> 2)] : mem(a + y * w + (x >> 2))) >> (6 - 2 * (x & 3)) & 3));
// Men have no mask: whatever is not colour 0 covers the background.
const shape = ink => ink.map(r => r.map(c => c ? 0 : 3));
const KINDS = {
  soldier: { act: 'adr.SOLACT', x: 'adr.SOLX', w: 2, h: 10, step: 1, man: 1, shape: x => (x & 2 ? 0x10000 : sym('adr.MEN_ART')) + (x >> 2 & 3) * 20, others: () => { put('SPECON', 0); put('adr.SOLCD', 50); } },
  tank: { act: 'adr.TANKACT', x: 'adr.TANKX', w: 4, h: 12, step: 1, shape: () => sym('adr.SPR_TANK_D'), others: () => put('adr.TANKCD', 50) },
  truck: { act: 'TRUCKACT', x: 'TRUCKX', w: 6, h: 12, step: 2, shape: () => sym('adr.SPR_TRUCK_D'), others: () => { put('TRUCKPARKED', 1); put('TRUCKCARGO', 0); } },
};
// Wheels: both pictures have to be seen on the way, two pixels each, and never while it stands.
const WHEELS = { tank: ['adr.SPR_TANK_D', 36, 12], truck: ['adr.SPR_TRUCK_D', 54, 18] };
const wheels = n => { const [s, o, k] = WHEELS[n]; return Array.from({ length: k }, (_, i) => mem(sym(s) + o + i)).join(); };
const report = [];
for (const [name, k] of Object.entries(KINDS)) {
  let seen = new Set(); const turns = [];
  for (let at = 4; at < (name === 'soldier' ? 76 : 50); at++) {
    let drawn;
    const got = picture(() => { put(k.act, 1); put(k.x, at); k.others(); });
    // The update moves him before or after the drawing: accept the position held at the end.
    const wrong = x => {
      const px = x - x % k.step, a = k.shape(px), ink = bits(a, k.w, k.h), hole = k.man ? shape(ink) : bits(a + k.w * k.h, k.w, k.h);
      let n = 0;
      for (let y = 0; y < k.h; y++) for (let c = -8; c < 4 * k.w + 8; c++) {
        const q = (129 - k.h + y) * 160 + px + c, inside = c >= 0 && c < 4 * k.w;
        if (px + c < 0) continue;
        const want = inside ? empty[q] & hole[y][c] | ink[y][c] : empty[q];
        if (got[q] !== want) n++;
      }
      return n;
    };
    drawn = [at, at + 1].find(x => wrong(x) === 0);
    if (WHEELS[name] && drawn !== undefined) (turns[drawn >> 1 & 1] ??= new Set()).add(wheels(name));
    if (drawn === undefined) fail(`${name} at ${at}: ${wrong(at)} or ${wrong(at + 1)} pixels wrong`);
    seen.add(drawn % 16);
  }
  if (WHEELS[name] && (turns[0]?.size !== 1 || turns[1]?.size !== 1 || [...turns[0]][0] === [...turns[1]][0])) fail(`${name}: wheels do not follow the way`);
  if (seen.size < (k.man ? 16 : 8)) fail(`${name}: only positions ${[...seen]}`);
  report.push(`${name} by ${k.step} px`);
}
// Close to the walker they stand or kneel and aim; the second picture has the flash of the rifle.
for (const man of [0, 1]) for (const cd of [40, 56]) {
  const h = man ? 7 : 10, at = v('WX') - 24 + 3 & 0xFC, a = sym('adr.MEN_ART') + 80 + (cd > 50 ? 34 : 0) + man * 20, ink = bits(a, 2, h), hole = shape(ink);
  const got = picture(() => { put('SPECON', 0); put('adr.SOLACT', 1, man); put('adr.SOLX', at, man); put('adr.SOLCD', cd, man); });
  for (let y = 0; y < h; y++) for (let c = 0; c < 8; c++) {
    const q = (129 - h + y) * 160 + at + c;
    if (got[q] !== (empty[q] & hole[y][c] | ink[y][c])) fail(`man ${man} at rest, countdown ${cd}: pixel ${c},${y}`);
  }
}
// Flat on the street: three bytes wide, never moved inside a byte, nothing beside him.
for (let at = 40; at < 44; at++) {
  const px = at & 0xFC, ink = bits(sym('adr.MEN_ART') + 80 + 68, 3, 5), hole = shape(ink);
  const got = picture(() => { put('SPECON', 0); put('adr.SOLACT', 1, 1); put('adr.SOLX', at, 1); put('adr.SOLCD', 150, 1); });
  for (let y = 0; y < 5; y++) for (let c = -8; c < 24; c++) {
    const q = (124 + y) * 160 + px + c, want = c < 0 || c > 11 ? empty[q] : empty[q] & hole[y][c] | ink[y][c];
    if (got[q] !== want) fail(`man lying at ${at}: pixel ${c},${y}`);
  }
}
console.log(`[PASS] every position drawn as computed: ${report.join(', ')}, men standing and kneeling with and without the flash`);
