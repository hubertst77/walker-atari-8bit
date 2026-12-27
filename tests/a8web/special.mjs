/* One enemy behaviour of each zone, alone on the screen: the grenade of Berlin, the launcher of
 * L.A., the car bomb of the Middle East and the drones of War 2420. Each has to hurt a walker
 * who does nothing, and each has to be avoidable.
 * Usage: node special.mjs walker-test.atr LISTING   (os.rom in the working directory) */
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
const others = keep => { for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) if (!(n === keep && (i === 0 || k === 1))) m.mmu.write(sym(n) + i, 0, 0); };

/* Start a wave of the zone in which only one enemy is left. step(t) runs before each tick. */
function scene(leg, wave, keep, wx, ticks, step) {
  others(null); put('adr.ESHACT', 0, 0, 0, 0); put('ZONELEG', leg); put('WAVENUM', wave); put('PANDUE', 1); put('WAVETIMER', 0); put('SHIELD', 100, 0); put('LIVES', 3);
  let g = 0;
  while (v('PANDUE')) { tick(); if (++g > 400) fail('the wave does not start'); }
  others(keep); put('WX', wx); put('adr.ESHACT', 0, 0, 0, 0);
  if (!v(keep)) put(keep, 1);
  const seen = { kinds: new Set(), top: 200, drones: 0, damage: [] };
  let shield = 100, last = 0;
  for (let t = 0; t < ticks; t++) {
    others(keep);
    if (step) step(t, seen);
    tick();
    for (let i = 0; i < 4; i++) if (v('adr.ESHACT', i)) { seen.kinds.add(v('adr.ESHKIND', i)); if (v('adr.ESHKIND', i) === 3) seen.top = Math.min(seen.top, v('adr.ESHY', i)); }
    if (v('PLANEACT') && v('PLANEX') < 6 && !last) seen.drones++;
    last = v('PLANEACT') && v('PLANEX') < 6;
    const now = v('SHIELD');
    if (now < shield) seen.damage.push([t, shield - now]);
    if (now !== 100) put('SHIELD', 100, 0);
    put('FLASHTIMER', 0);
    shield = 100;
    if (!v(keep) && !v('PLANEACT') && t > 5 && ![0, 1, 2, 3].some(i => v('adr.ESHACT', i))) { seen.end = t; break; }
  }
  return seen;
}
const most = s => Math.max(0, ...s.damage.map(d => d[1])), result = [];
const zone = z => { put('GAMESTATE', 2); press(12); let g = 0; while (v('ZONENUM') !== z || mem(0xD301) !== 0xFE) { frames(1); if (++g > 2000) fail('no zone ' + z); } frames(30); };

let s = scene(0, 2, 'adr.SOLACT', 124, 260);
if (!s.kinds.has(3) || s.top > 104 || most(s) !== 16) fail(`grenade: kinds ${[...s.kinds]}, highest ${s.top}, damage ${JSON.stringify(s.damage)}`);
let flying = false;
s = scene(0, 2, 'adr.SOLACT', 100, 260, () => { flying = [0, 1, 2, 3].some(i => v('adr.ESHACT', i) && v('adr.ESHKIND', i) === 3); if (flying && v('WX') < 134) put('WX', v('WX') + 2); if (!flying) put('WX', 100); });
if (!s.kinds.has(3) || s.damage.length) fail(`grenade: walking away does not help, ${JSON.stringify(s.damage)}`);
/* Meet every missile of a kind with a shot. */
function shootDown(kind, wave) {
  let down = 0;
  const seen = scene(0, wave, 'adr.SOLACT', 124, 200, () => { for (let i = 0; i < 4; i++) if (v('adr.ESHACT', i) && v('adr.ESHKIND', i) === kind && v('adr.ESHLIFE', i) < 50) {
    put('SCORE', 0, 0); put('adr.PSHACT', 1); put('adr.PSHX', v('adr.ESHX', i)); put('adr.PSHY', v('adr.ESHY', i)); put('adr.PSHDX', 0); put('adr.PSHDY', 0); put('adr.PSHLIFE', 5); tick();
    if (!v('adr.ESHACT', i) && v('SCORE') === 50) down++; } });
  if (!down || seen.damage.length) fail(`missile ${kind}: ${down} shot down, damage ${JSON.stringify(seen.damage)}`);
  return down;
}
let shotDown = shootDown(3, 2);
result.push(`grenade 16 (${shotDown} shot down)`);

zone(1);
s = scene(0, 1, 'adr.SOLACT', 124, 260);
if (!s.kinds.has(2) || most(s) !== 16) fail(`launcher: kinds ${[...s.kinds]}, damage ${JSON.stringify(s.damage)}`);
result.push(`rocket 16 (${shootDown(2, 1)} shot down)`);

zone(2);
s = scene(0, 4, 'TRUCKACT', 124, 300);
if (most(s) !== 30 || s.end === undefined) fail(`car bomb: damage ${JSON.stringify(s.damage)}`);
result.push(`car bomb 30 after ${(s.end / 25).toFixed(1)} s`);
s = scene(0, 4, 'TRUCKACT', 124, 300, t => { if (t === 60) { put('TRUCKHP', 1); } if (t >= 60 && v('TRUCKACT')) { put('adr.PSHACT', 1); put('adr.PSHX', v('TRUCKX') + 12); put('adr.PSHY', 122); put('adr.PSHDX', 0); put('adr.PSHDY', 0); put('adr.PSHLIFE', 5); } });
if (s.damage.length || s.end === undefined) fail(`car bomb: shot, but damage ${JSON.stringify(s.damage)}`);

zone(3);
s = scene(0, 3, 'PLANEACT', 112, 700);
if (s.drones !== 3 || s.end === undefined || !s.damage.length || most(s) !== 18) fail(`drones: ${s.drones}, damage ${JSON.stringify(s.damage)}, end ${s.end}`);
result.push(`${s.drones} drones, ${s.damage.length} hits of 18`);
s = scene(0, 3, 'PLANEACT', 90, 700, () => { if (v('PLANEDROP') < (v('DRONELEFT') === 1 ? 14 : 1)) put('WX', Math.min(134, v('WX') + 4)); else put('WX', 90); });
if (s.damage.length > 1) fail(`drones: moving away does not help, ${JSON.stringify(s.damage)}`);
console.log('[PASS] ' + result.join(', ') + '; all can be avoided');
