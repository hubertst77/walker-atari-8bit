/* Play a zone the way a man does: joystick on the nearest enemy, fire, walk now and then. Nothing is
 * removed or set by the test except shield and lives. Every wave and the boss has to fall to aimed shots.
 * Usage: node player.mjs walker-test.atr LISTING [ticks]   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, limit = 9000] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const joy = new Joystick(m.joysticks[0]), mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, ...b) => b.forEach((x, i) => m.mmu.write(sym(n) + i, x, 0));
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const tick = () => { const t = v('FRAMECNT'); let g = 0; while (v('FRAMECNT') === t) { for (let i = 0; i < 114; i++) m.cycle(); if (++g > 312 * 500) fail('the game stands still'); } };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) for (let i = 0; i < 312 * 114; i++) m.cycle();
/* Middle of every enemy on the screen. */
function targets() {
  const out = [], add = (x, y) => { if (x > 5 && x < 153) out.push([x, y]); };
  for (let i = 0; i < 6; i++) if (v('adr.SOLACT', i)) add(v('adr.SOLX', i) + 4, 124);
  for (let i = 0; i < 3; i++) if (v('adr.PARAACT', i)) add(v('adr.PARAX', i) + 4, v('adr.PARAY', i) + 8);
  if (v('CLIMBERACT')) add(v('CLIMBERX') + 4, v('CLIMBERY') + 5);
  for (let i = 0; i < 2; i++) if (v('adr.SNACT', i)) add(v('adr.SNX', i) + 4, v('adr.SNY', i));
  for (let i = 0; i < 2; i++) if (v('adr.TANKACT', i)) add(v('adr.TANKX', i) + 8, 122);
  if (v('TRUCKACT')) add(v('TRUCKX') + 12, 122);
  if (v('TOWERACT')) add(v('TOWERX') + 8, 112);
  if (v('HELIACT')) add(v('HELIX') + 8, v('HELIY') + 6);
  if (v('PLANEACT')) add(v('PLANEX') + 10, v('PLANEY') + 4);
  if (v('BOMBERACT')) add(v('BOMBERX') + 14, v('BOMBERY') + 6);
  if (v('TRAINACT') && !v('TRAININ')) for (let i = 0; i < 5; i++) if (v('adr.CARHP', i)) add(v('adr.CARSX', i) + 10, 116);
  return out;
}
const log = []; let last = '', t = 0, shots = 0;
for (; t < +limit; t++) {
  const now = [v('ZONENUM'), v('ZONELEG'), v('WAVENUM'), +(v('TRAINACT') !== 0)].join('');
  if (now !== last) { log.push(`${now}@${t}`); last = now; }
  if (v('GAMESTATE') === 2) break;
  if (v('GAMESTATE') === 1) fail(`game over at ${log.join(' ')}`);
  put('LIVES', 3); put('SHIELD', 100, 0);
  const cx = v('CX'), cy = v('CY'), near = targets().sort((a, b) => Math.hypot(a[0] - cx, a[1] - cy) - Math.hypot(b[0] - cx, b[1] - cy))[0];
  joy.direction = 0; joy.trigger = false;
  if (near) {
    const dx = near[0] - cx, dy = near[1] - cy;
    joy.direction = (dy < -1 ? 1 : dy > 1 ? 2 : 0) | (dx < -1 ? 4 : dx > 1 ? 8 : 0);
    joy.trigger = Math.abs(dx) < 5 && Math.abs(dy) < 5;
    shots += joy.trigger;
  }
  tick();
}
console.log(log.join(' '));
if (v('GAMESTATE') !== 2) fail(`zone not cleared in ${t} ticks, left: ${JSON.stringify(targets())}`);
console.log(`[PASS] player: zone cleared by aimed shots alone in ${t} ticks (${(t / 24 / 60).toFixed(1)} min)`);
