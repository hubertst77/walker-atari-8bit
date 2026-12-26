/* Pause, the damaged walker and the man thrown up by a shot.
 * Usage: node hurt.mjs walker-test.atr LISTING   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, x, i = 0) => m.mmu.write(sym(n) + i, x, 0);
const frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const tick = () => { const t = v('FRAMECNT'); let g = 0; while (v('FRAMECNT') === t) { for (let i = 0; i < 114; i++) m.cycle(); if (++g > 312 * 500) fail('the game stands still'); } };
const press = k => { m.keyboard.pressKey(k); frames(6); m.keyboard.releaseKey(k); frames(4); };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) frames(1);
const GROUPS = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, HELIACT: 1, PLANEACT: 1, BOMBERACT: 1, CLIMBERACT: 1, TRUCKACT: 1,
  TOWERACT: 1, BOMBTIMER: 1, CRATEACT: 1, 'adr.MINEACT': 3, 'adr.ESHACT': 4, PENDINGCNT: 1 };
const calm = shield => { for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) put(n, 0, i); put('WAVETIMER', 90); put('SPECON', 0); put('SHIELD', shield); };

/* P stops everything, the next key goes on, and RETURN or the fire button has no other effect. */
const state = () => [v('FRAMECNT'), v('WX'), v('CX'), v('CY'), v('SHIELD'), v('HEAT'), ...Array.from({ length: 6 }, (_, i) => v('adr.SOLX', i))].join();
const line = () => Array.from({ length: 6 }, (_, i) => mem(0xB800 + 681 + i)).join();
calm(100); tick(); tick();
const text0 = line();
press(10);
const still = state(), paused = line();
if (paused === text0) fail('no message');
frames(120);
if (state() !== still) fail(`the game goes on: ${state()} was ${still}`);
if ([0, 1, 2, 3].some(i => mem(0x0618 + i))) fail('a sound goes on');
press(10); frames(20);
if (state() === still) fail('it does not go on');
if (line() !== text0) fail('the message stays');

/* The cab of the walker in the players: whole at 60, with holes at 59, whole again after supplies. */
const cab = shield => { for (let i = 0; i < 6; i++) { calm(shield); tick(); } return [0x9D, 0x9E, 0x9F].flatMap(p => Array.from({ length: 24 }, (_, y) => mem(p * 256 + 113 + y))); };
const whole = cab(100), edge = cab(60), holes = cab(59), again = cab(100);
if (edge.join() !== whole.join() || again.join() !== whole.join()) fail('the armour is not whole');
const lost = whole.reduce((n, b, i) => n + (b & ~holes[i]).toString(2).replaceAll('0', '').length, 0);
if (holes.some((b, i) => b & ~whole[i]) || lost < 8) fail(`holes: ${lost} pixels`);
let sparks = 0;
for (let i = 0; i < 200; i++) { calm(40); tick(); sparks += v('PCOREY') !== 0; }
if (sparks < 10 || sparks > 60) fail(`${sparks} sparks in 200 steps`);
for (let i = 0; i < 100; i++) { calm(100); tick(); if (i > 20 && v('PCOREY')) fail('sparks from a whole walker'); }

/* Every second man is thrown up: a flight of twelve steps to the left, then his body lies there. */
const kinds = [];
for (let n = 0; n < 4; n++) {
  calm(100); put('adr.SOLACT', 1); put('adr.SOLX', 50); put('adr.SOLCD', 100);
  for (const [k, x] of Object.entries({ PSHACT: 1, PSHX: 56, PSHY: 123, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, x);
  tick();
  if (v('adr.SOLACT')) fail('missed');
  const kind = v('adr.FALLV') >= 240, from = v('adr.FALLX'); let steps = 0, last = from;
  while (v('adr.FALLY')) { last = v('adr.FALLX'); calm(100); tick(); if (++steps > 20) fail('he never lands'); }
  kinds.push(kind);
  if (kind ? steps < 11 || steps > 13 || from - last < 9 : steps > 9 || last !== from) fail(`death ${n}: ${kind} ${steps} steps, ${from}..${last}`);
}
if (kinds[0] === kinds[1] || kinds[0] !== kinds[2]) fail(`deaths ${kinds}`);
console.log(`[PASS] pause, ${lost} pixels of holes, ${sparks} sparks in 200 steps, two kinds of deaths by turns`);
