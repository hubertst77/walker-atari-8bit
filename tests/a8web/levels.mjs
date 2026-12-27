/* Hard, normal and easy: chosen on the title and with D, fewer enemies, slower and weaker bullets.
 * Usage: node levels.mjs walker-test.atr LISTING   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
let m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, x, i = 0) => m.mmu.write(sym(n) + i, x, 0);
const frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const tick = () => { const t = v('FRAMECNT'); let g = 0; while (v('FRAMECNT') === t) { for (let i = 0; i < 114; i++) m.cycle(); if (++g > 312 * 500) fail('the game stands still'); } };
const press = k => { m.keyboard.pressKey(k); frames(6); m.keyboard.releaseKey(k); frames(4); };
const GROUPS = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, HELIACT: 1, PLANEACT: 1, BOMBERACT: 1, CLIMBERACT: 1, TRUCKACT: 1,
  TOWERACT: 1, BOMBTIMER: 1, CRATEACT: 1, 'adr.MINEACT': 3, 'adr.ESHACT': 4, PENDINGCNT: 1 };
const calm = shield => { for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) put(n, 0, i); put('WAVETIMER', 90); put('SPECON', 0); put('SHIELD', shield); };

const start = f => { m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') }); m.insertDisk(new AtrImage(rd(f))); return new Joystick(m.joysticks[0]); };
const text6 = row => Array.from({ length: 6 }, (_, i) => mem(0xB800 + row * 40 + 33 + i)).join();
const UNITS = [6, 4, 3];

/* The title begins with the normal level; left, right and D choose the next one and do not start the game. */
const joy = start(file.replace('-test', ''));
for (let g = 0; v('LEVEL') !== 1 || v('UNITMAX') !== 4; g++) { frames(10); if (g > 400) fail('no title'); }
frames(30);
const seen = [];
for (const act of ['left', 'right', 'left', 'D']) {
  if (act === 'D') press(58); else { joy.direction = act === 'left' ? 4 : 8; frames(40); joy.direction = 0; frames(10); }
  seen.push(v('LEVEL')); if (v('UNITMAX') !== UNITS[v('LEVEL')]) fail('wrong number of enemies');
}
if (seen.join() !== '2,0,1,2') fail(`title: ${seen}`);
joy.trigger = true; frames(10); joy.trigger = false; frames(500);
joy.trigger = true; frames(10); joy.trigger = false;
for (let g = 0; mem(0xD301) !== 0xFE || v('LIVES') !== 5; g++) { frames(10); if (g > 200) fail(`the easy game does not start, lives ${v('LIVES')}`); }

/* The test disk has no title and is hard. D changes the level in the game. */
start(file);
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) frames(1);
const names6 = [], report = [];
for (const level of [0, 1, 2]) {
  if (v('LEVEL') !== level || v('UNITMAX') !== UNITS[level]) fail(`level ${v('LEVEL')} instead of ${level}`);
  names6.push(text6(10));
  /* One bullet each: damage and whether a shot stops it. */
  const lost = {}; let stopped = 0;
  calm(100); put('WX', 110); tick(); tick();
  const bullet = (x, dx) => { for (const [k, q] of Object.entries({ ESHACT: 1, ESHX: x, ESHY: 100, ESHDX: dx, ESHDY: 0, ESHLIFE: 40, ESHKIND: 0 })) put('adr.' + k, q); };
  bullet(112, 1); tick(); tick(); lost.shield = 100 - v('SHIELD');
  calm(100); tick(); bullet(40, 0);
  for (const [k, x] of Object.entries({ PSHACT: 1, PSHX: 41, PSHY: 102, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, x);
  tick(); tick(); stopped = !v('adr.ESHACT'); put('adr.PSHACT', 0);
  if (lost.shield !== [8, 6, 4][level]) fail(`level ${level}: a bullet takes ${lost.shield}`);
  if (stopped !== level > 0) fail(`level ${level}: bullet ${stopped ? 'shot down' : 'not shot down'}`);
  /* All eight waves, nobody shoots back: never more enemies or bullets than allowed. */
  let most = 0, shots = 0, fast = 0;
  const alive = () => ['HELIACT', 'CLIMBERACT', 'BOMBERACT', 'PLANEACT', 'TRUCKACT', 'TOWERACT'].reduce((a, n) => a + v(n), 0) + [['adr.SOLACT', 6], ['adr.TANKACT', 2], ['adr.SNACT', 2], ['adr.PARAACT', 3]].reduce((a, [n, k]) => a + Array.from({ length: k }, (_, i) => v(n, i)).reduce((x, y) => x + y), 0);
  for (let wave = 0; wave < 8; wave++) {
    calm(100); put('TRAINACT', 0); put('ZONELEG', wave >> 2); put('WAVENUM', (wave & 3) + 1); put('WAVETIMER', 0); put('PANDUE', 1); put('SCROLLX', mem(sym('adr.ZONE_INFO') + wave)); put('PENDINGCNT', 0);
    for (let i = 0; i < 120; i++) {
      put('SHIELD', 100); tick();
      most = Math.max(most, alive()); const act = [0, 1, 2, 3].filter(k => v('adr.ESHACT', k)); shots = Math.max(shots, act.length);
      for (const k of act) if (!v('adr.ESHKIND', k)) fast = Math.max(fast, v('adr.ESHDX', k) & 127);
    }
  }
  if (most !== UNITS[level] || shots > 4 - level) fail(`level ${level}: ${most} enemies, ${shots} bullets`);
  report.push(`${most}/${shots}/${fast}`);
  press(58); tick();
}
if (new Set(names6).size !== 3) fail('the panel does not show the level');

console.log(`[PASS] title and D choose the level; enemies/bullets/speed: hard ${report[0]}, normal ${report[1]}, easy ${report[2]}; a bullet takes 8, 6, 4`);
