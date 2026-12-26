/* A shot flies to the crosshair, strikes exactly there and is gone. The crosshair may move on meanwhile.
 * Usage: node aim.mjs walker-test.atr LISTING [frame.raw]   (os.rom in the working directory) */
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
const others = () => { put('WAVETIMER', 20); for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) m.mmu.write(sym(n) + i, 0, 0); };

let n = 0, longest = 0;
put('ZONELEG', 0); put('WAVENUM', 1);
for (const wx of [90, 112, 134]) for (const cx of [6, 33, 61, 99, 140, 152]) for (const cy of [12, 40, 77, 101, 124]) {
  others(); put('WX', wx); put('LIVES', 3); put('SHIELD', 100, 0); put('HEAT', 0); put('OVERHEATED', 0); put('FIRECOOL', 1); /* 0 could land between the check and the decrement */ put('adr.PSHACT', 0, 0, 0); put('adr.ESHACT', 0, 0, 0, 0); put('CX', cx); put('CY', cy);
  m.keyboard.pressKey(33); for (let g = 0; g < 5 && !v('adr.PSHACT'); g++) tick(); m.keyboard.releaseKey(33);
  if (!v('adr.PSHACT')) fail(`no shot at ${cx},${cy}`);
  const kept = [cx, cy];
  put('CX', 80); put('CY', 60);
  let t = 0, last = null;
  while (v('adr.PSHACT')) { last = [v('adr.PSHX'), v('adr.PSHY'), v('adr.PSHLIFE')]; others(); put('FIRECOOL', 9); tick(); if (++t > 12) fail('the shot flies on'); }
  if (last[0] !== kept[0] || last[1] !== kept[1] || last[2] !== 0) fail(`aimed at ${kept}, struck ${last}`);
  longest = Math.max(longest, t); n++;
}
if (process.argv[4]) { others(); put('WX', 134); put('HEAT', 0); put('FIRECOOL', 0); put('CX', 60); put('CY', 60); m.keyboard.pressKey(33); tick(); while (!(v('adr.PSHACT') && v('adr.PSHLIFE') === 0)) tick(); frames(3); fs.writeFileSync(process.argv[4], m.frame); }
console.log(`[PASS] aim: ${n} shots struck exactly the crosshair, at most ${longest} steps later`);
