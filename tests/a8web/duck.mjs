/* Soldiers throw themselves down when a shot strikes near them.
 * Usage: node duck.mjs walker-test.atr LISTING [frame.raw]   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, ...b) => b.forEach((x, i) => m.mmu.write(sym(n) + i, x, 0));
const frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const tick = () => { const t = v('FRAMECNT'); let g = 0; while (v('FRAMECNT') === t) { for (let i = 0; i < 114; i++) m.cycle(); if (++g > 312 * 500) fail('the game stands still'); } };
const press = k => { m.keyboard.pressKey(k); frames(8); m.keyboard.releaseKey(k); };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) frames(1);
const GROUPS = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, HELIACT: 1, PLANEACT: 1, BOMBERACT: 1, CLIMBERACT: 1, TRUCKACT: 1,
  TOWERACT: 1, BOMBTIMER: 1, CRATEACT: 1, 'adr.MINEACT': 3, PENDINGCNT: 1 };
const others = () => { for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) if (n !== 'adr.SOLACT') m.mmu.write(sym(n) + i, 0, 0); };

/* Six men in a row, the walker far to the right. */
const men = [8, 24, 40, 56, 72, 88], bytes = (n, k) => men.map((_, i) => v(n, i)).slice(0, k ?? 6);
const line = () => { others(); put('ZONELEG', 0); put('SPECON', 0); put('WX', 134); put('SHIELD', 100, 0); put('LIVES', 3);
  put('adr.ESHACT', 0, 0, 0, 0); put('adr.PSHACT', 0, 0, 0); put('adr.SOLACT', 1, 1, 1, 1, 1, 1); put('adr.SOLX', ...men); put('adr.SOLCD', ...men.map((_, i) => 60 + i)); };
/* last = the step which ends in the crosshair */
const shot = (x, y, last) => { put('adr.PSHACT', 1); put('adr.PSHX', x); put('adr.PSHY', y); put('adr.PSHDX', 0); put('adr.PSHDY', 0); put('adr.PSHTX', x); put('adr.PSHTY', y); put('adr.PSHLIFE', last ? 1 : 9); };
const lying = () => bytes('adr.SOLCD').map(c => +(c > 127));

/* A miss: men within 32 pixels may lie down, no others. */
const total = Array(6).fill(0), ROUNDS = 40;
for (let n = 0; n < ROUNDS; n++) { line(); shot(50, 140, 1); tick(); lying().forEach((l, i) => total[i] += l); }
if (total[0] || total[1] !== 0 && men[1] < 50 - 32 || total[5]) fail(`a miss at 50 reached men too far away: ${total}`);
for (const i of [2, 3]) if (total[i] < ROUNDS / 5 || total[i] > ROUNDS * 4 / 5) fail(`about half of the men nearby should lie down: ${total}`);

/* One who lies neither walks nor shoots, then he goes on. */
line(); put('adr.SOLCD', 60, 60, 60, 60 + 0, 128 + 45, 60);
put('adr.SOLACT', 0, 0, 0, 0, 1, 0);
let down = 0;
while (v('adr.SOLCD', 4) > 127) { if (v('adr.SOLX', 4) !== men[4]) fail('he walks lying down'); tick(); if (v('adr.ESHACT') || v('adr.ESHACT', 1)) fail('he shoots lying down'); if (++down > 60) fail('he does not get up'); }
let wait = 0;
while (![0, 1, 2, 3].some(i => v('adr.ESHACT', i))) { tick(); if (++wait > 40) fail('he does not shoot again'); }
if (v('adr.SOLX', 4) <= men[4]) fail('he does not walk on');

/* A shot over his head misses, a low one hits. */
for (const [y, alive] of [[118, 1], [125, 0]]) {
  line(); put('adr.SOLACT', 0, 0, 0, 0, 1, 0); put('adr.SOLCD', 60, 60, 60, 60, 128 + 45, 60); shot(men[4] + 4, y, 0); tick();
  if (v('adr.SOLACT', 4) !== alive) fail(`a shot at height ${y}: alive ${v('adr.SOLACT', 4)}`);
  line(); put('adr.SOLACT', 0, 0, 0, 0, 1, 0); shot(men[4] + 4, y, 0); tick();
  if (v('adr.SOLACT', 4)) fail(`a shot at height ${y} misses a standing man`);
}
/* The special man never lies down. */
for (let n = 0; n < 20; n++) { line(); put('SPECON', 1); shot(8, 140, 1); tick(); if (v('adr.SOLCD') > 127) fail('the special man lies down'); }
if (process.argv[4]) { line(); put('adr.SOLCD', 60, 173, 60, 173, 60, 173); for (let i = 0; i < 4; i++) tick(); fs.writeFileSync(process.argv[4], m.frame); }
console.log(`[PASS] duck: ${total} of ${ROUNDS} per man after a miss, down for ${down} ticks, shoots ${wait} ticks later`);
