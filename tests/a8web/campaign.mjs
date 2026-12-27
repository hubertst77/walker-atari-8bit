/* Long run: play the whole campaign over and over the way player.mjs plays a zone, and count what it
 * costs. Lives never run out and the shield is filled up again, so the damage can be compared.
 * Usage: node campaign.mjs walker-test.atr LISTING [zones] [level: 0 hard, 1 normal, 2 easy]   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, zones = 8, level = 0] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const joy = new Joystick(m.joysticks[0]), mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, ...b) => b.forEach((x, i) => m.mmu.write(sym(n) + i, x, 0));
const frames = k => { while (k--) for (let i = 0; i < 312 * 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const tick = () => { const t = v('FRAMECNT'); let g = 0; while (v('FRAMECNT') === t) { for (let i = 0; i < 114; i++) m.cycle(); if (++g > 312 * 500) fail('the game stands still'); } };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) for (let i = 0; i < 312 * 114; i++) m.cycle();
put('LEVEL', +level); put('UNITMAX', [6, 4, 3][level]);
m.keyboard.pressKey(31); frames(8); m.keyboard.releaseKey(31); frames(20); put('GAMESTATE', 1); frames(20); m.keyboard.pressKey(12); frames(8); m.keyboard.releaseKey(12); frames(20);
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
  if (v('TRAINACT') && v('ZONENUM')) add((v('BOSSCOL') - 16 + v('adr.BOSSPAR')) * 4, v('BOSSROW') + (v('adr.BOSSPAR', 1) >> 1));
  else if (v('TRAINACT') && !v('TRAININ')) for (let i = 0; i < 5; i++) if (v('adr.CARHP', i)) add(v('adr.CARSX', i) + 10, 116);
  return out;
}
const RAM = [[0xFFFA, 0xFFFF], [0x0200, 0x0201]], sum = () => RAM.map(([a, b]) => Array.from({ length: b - a + 1 }, (_, i) => mem(a + i)).join()).join('|');
const vectors = sum(); let total = 0, low = 255;
for (let n = 0; n < +zones; n++) {
  const zone = v('ZONENUM'); if (zone !== n % 4) fail(`zone ${zone} instead of ${n % 4}`);
  let t = 0, hurt = 0, hot = 0, boss = 0;
  for (; v('GAMESTATE') !== 2; t++) {
    if (v('GAMESTATE') === 1) fail(`game over in zone ${zone}`);
    if (t > 12000) fail(`zone ${zone} not cleared, left ${JSON.stringify(targets())}`);
    put('LIVES', 3); put('SHIELD', 100, 0);
    const cx = v('CX'), cy = v('CY'), near = targets().sort((a, b) => Math.hypot(a[0] - cx, a[1] - cy) - Math.hypot(b[0] - cx, b[1] - cy))[0];
    joy.direction = 0; joy.trigger = false;
    if (near) {
      const dx = near[0] - cx, dy = near[1] - cy;
      joy.direction = (dy < -1 ? 1 : dy > 1 ? 2 : 0) | (dx < -1 ? 4 : dx > 1 ? 8 : 0);
      joy.trigger = Math.abs(dx) < 5 && Math.abs(dy) < 5;
    }
    tick();
    hurt += Math.max(0, 100 - v('SHIELD')); hot += v('OVERHEATED') !== 0; boss += v('TRAINACT') !== 0;
  }
  joy.direction = 0; joy.trigger = false; total += t;
  if (sum() !== vectors) fail('interrupt vectors changed');
  console.log(`zone ${zone}: ${t} steps (boss ${boss}), damage ${hurt}, overheated ${hot}`);
  frames(60); m.keyboard.pressKey(12); frames(8); m.keyboard.releaseKey(12);
  for (let g = 0; v('GAMESTATE') !== 0 || v('ZONENUM') !== (n + 1) % 4; g++) { frames(10); if (g > 300) fail(`no zone after ${zone}`); }
  frames(100);
}
console.log(`[PASS] campaign, level ${level}: ${zones} zones one after the other, ${total} steps`);
