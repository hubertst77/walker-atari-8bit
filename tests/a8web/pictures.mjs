/* Title, victory and the picture before each zone on the A8 Web core: loaded whole, the zone is
 * loaded behind its picture, all wait for the button and lead on.
 * Usage: node pictures.mjs walker.atr LISTING pictures.bin [OUTDIR]   (cwd as for check.mjs) */
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, art, out] = process.argv.slice(2);
const text = fs.readFileSync(listing, 'latin1'), rd = f => new Uint8Array(fs.readFileSync(f)), blob = rd(art);
const sym = n => parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const joy = new Joystick(m.joysticks[0]), mem = a => m.mmu.read(a, 0), v = n => mem(sym(n)), put = (n, x) => m.mmu.write(sym(n), x, 0);
const frame = () => { for (let i = 0; i < 312 * 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); if (out) fs.writeFileSync(`${out}/fail.raw`, m.frame); process.exit(1); };
const shown = n => { for (let i = 0; i < 4080; i++) if (mem(0xA000 + i) !== blob[n * 5888 + i]) return false;
  for (let i = 0; i < 1680; i++) if (mem(0xB000 + i) !== blob[n * 5888 + 4096 + i]) return false; return true; };
const until = (what, test, max) => { let f = 0; while (!test()) { frame(); if (++f > max) fail(what); } return f; };
// The picture before zone z: PRESS FIRE has replaced LOADING, the zone is there, the picture whole.
const ready = z => shown(2 + z) && v('ZONENUM') === z && mem(0xB800 + 17 * 40 + 24) !== 0x55;
const fire = () => { for (let i = 0; i < 5; i++) frame(); joy.trigger = true; for (let i = 0; i < 5; i++) frame(); joy.trigger = false; };
const intro = z => {
  const seen = until(`no picture before zone ${z}`, () => shown(2 + z), 1500);
  if (out) { frame(); fs.writeFileSync(`${out}/loading${z}.raw`, m.frame); }
  const all = seen + until(`zone ${z} is not loaded behind its picture`, () => ready(z), 1500);
  for (let i = 0; i < 100; i++) frame();
  if (!ready(z)) fail(`picture ${z} does not wait`);
  if (mem(0x2C4) !== blob[(2 + z) * 5888 + 5776] || mem(0x2C5) !== blob[(2 + z) * 5888 + 5777]) fail(`colours of picture ${z}`);
  if (out) fs.writeFileSync(`${out}/zone${z}.raw`, m.frame);
  fire();
  until(`no game in zone ${z}`, () => v('GAMESTATE') === 0 && mem(0x22F) === 0x3E && v('READYBUF') >= 128, 300);
  for (let i = 0; i < 20; i++) frame();
  const pal = [0, 1, 2].map(i => mem(0x2C4 + i)).join(), want = [...zones.subarray(z * 51 * 256 + 40, z * 51 * 256 + 43)].join();
  if (pal !== want) fail(`zone ${z} has the colours ${pal} instead of ${want}`);
  if (out) fs.writeFileSync(`${out}/game${z}.raw`, m.frame);
  return all;
};
const zones = rd(path.join(path.dirname(art), 'campaign.bin'));
const press = k => { m.keyboard.pressKey(k); for (let i = 0; i < 6; i++) frame(); m.keyboard.releaseKey(k); };
let t = until('title is not loaded', () => mem(0xD301) === 0xFE && shown(0), 3000);
const boot = t; for (let i = 0; i < 100; i++) frame();
if (!shown(0)) fail('title does not wait');
if (out) fs.writeFileSync(`${out}/title.raw`, m.frame);
fire(); intro(0);
const ways = [];
for (const z of [1, 2, 3]) {      // from zone to zone by a cleared one, the score goes along
  put('SCORE', 0x40 + z); put('GAMESTATE', 2);
  for (let i = 0; i < 20; i++) frame();
  press(12); ways.push(intro(z));
  if (v('SCORE') < 0x40 + z && !mem(sym('SCORE') + 1)) fail(`score lost on the way to zone ${z}`);
}
put('SCORE', 0x39); m.mmu.write(sym('SCORE') + 1, 0x30, 0); put('GAMESTATE', 2);
for (let i = 0; i < 20; i++) frame();
joy.trigger = true;      // still firing when the picture arrives
press(12); t = until('victory is not loaded', () => mem(0xD301) === 0xFE && shown(1), 1500);
for (let i = 0; i < 100; i++) frame();
if (!shown(1)) fail('a held button skips the victory');
if (out) fs.writeFileSync(`${out}/victory.raw`, m.frame);
joy.trigger = false; fire(); intro(0);
until('no new game in Berlin', () => v('ZONENUM') === 0 && v('GAMESTATE') === 0 && mem(0xD301) === 0xFE, 1500);
for (let i = 0; i < 40; i++) frame();
if (v('SCORE') > 200 || mem(sym('SCORE') + 1)) fail('score kept after the victory');
if (out) fs.writeFileSync(`${out}/again.raw`, m.frame);
console.log(`[PASS] title after ${(boot / 50).toFixed(1)} s, victory after ${(t / 50).toFixed(1)} s, zones after ${ways.map(f => (f / 50).toFixed(1)).join(', ')} s, all wait for the button`);
