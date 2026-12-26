/* The bosses lose pieces of their armour and get them back for the next game; a man in flames.
 * Usage: node damage.mjs walker-test.atr LISTING   (os.rom in the working directory) */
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

const shoot = (x, y) => { for (const [k, q] of Object.entries({ PSHACT: 1, PSHX: x, PSHY: y, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, q); };
const picture = () => Array.from({ length: 768 }, (_, i) => mem(0x9800 + i));
const keep = () => { put('SHIELD', 100); put('LIVES', 3); for (let i = 0; i < 4; i++) put('adr.ESHACT', 0, i); };
const changed = (a, b) => a.filter((x, i) => x !== b[i]).length;
const report = [];
for (const [zone, key] of [[1, 30], [2, 26], [3, 24]]) {
  press(key);
  for (let g = 0; v('ZONENUM') !== zone || mem(0xD301) !== 0xFE; g++) { frames(10); if (g > 200) fail(`no zone ${zone}`); }
  frames(100);
  for (let g = 0; !v('TRAINACT') || v('BOSSCOL') < 18; g++) { keep(); tick(); if (g > 600) fail('no boss'); }
  const whole = picture(), size = 2 * v('adr.BOSSPAR') * v('adr.BOSSPAR', 1); let old = whole;
  if (v('HOLES')) fail('holes from the start');
  for (const [stage, hp] of [[1, 27], [2, 14]]) {
    put('adr.CARHP', hp);
    for (let g = 0; v('adr.CARHP') === hp; g++) { shoot((v('BOSSCOL') - 16 + v('adr.BOSSPAR')) * 4, v('BOSSROW') + v('adr.BOSSPAR', 1) - 8); keep(); tick(); if (g > 30) fail('the boss cannot be hit'); }
    put('adr.PSHACT', 0); tick();
    const now = picture();
    if (v('HOLES') !== 2 * stage) fail(`zone ${zone}, stage ${stage}: ${v('HOLES')} holes`);
    if (now.some((b, i) => b & ~whole[i]) || changed(now.slice(size), whole.slice(size)) || changed(now, old) < 6) fail(`zone ${zone}, stage ${stage}: wrong holes, ${changed(now, old)} bytes`);
    old = now;
  }
  report.push(changed(old, whole));
  /* Lost game: RETURN repeats the zone with a whole boss. */
  if (zone === 2) press(key);
  else {
    put('LIVES', 1); put('SHIELD', 1);
    for (let g = 0; v('GAMESTATE') !== 1; g++) { put('adr.ESHACT', 1); put('adr.ESHX', v('WX') + 8); put('adr.ESHY', 100); put('adr.ESHDX', 0); put('adr.ESHDY', 0); put('adr.ESHLIFE', 20); put('adr.ESHKIND', 0); tick(); if (g > 50) fail('he does not die'); }
    frames(200); press(12);
  }
  frames(20);
  if (v('GAMESTATE') || v('HOLES') || changed(picture(), whole)) fail(`zone ${zone}: the boss is not repaired, ${changed(picture(), whole)} bytes`);
}

/* About three of five tanks let out a man in flames. He runs to the left, breaks down and stays there. */
press(31); for (let g = 0; v('ZONENUM'); g++) { frames(10); if (g > 200) fail('no Berlin'); }
frames(100);
let lit = 0, way = 0;
for (let n = 0; n < 20; n++) {
  for (let i = 0; i < 4; i++) { calm(100); put('TRAINACT', 0); tick(); }
  put('adr.TANKACT', 1); put('adr.TANKX', 60); put('adr.TANKHP', 1); put('adr.TANKCD', 50); shoot(68, 122); tick(); tick();
  if (v('adr.TANKACT')) fail('the tank stands');
  if (!v('TORCHT')) continue;
  lit++;
  const from = v('TORCHX'); let g = 0, last = from;
  while (v('TORCHT')) { calm(100); put('TRAINACT', 0); last = v('TORCHX'); tick(); if (++g > 60) fail('he runs for ever'); }
  way = from - last;
  if (way < 30 || way > 42) fail(`way ${way}`);
}
if (lit < 5 || lit > 18) fail(`${lit} of 20 tanks`);
console.log(`[PASS] bosses lose ${report.join(', ')} bytes of armour in two steps and are whole again; ${lit} of 20 tanks let out a burning man, way ${way}`);
