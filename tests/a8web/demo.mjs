/* Record a scripted walk with sweeping aim on the A8 Web core: raw frames for a GIF.
 * Usage: node demo.mjs FILE.atr LISTING OUTDIR LEG WAVE [ZONE]   (cwd as for check.mjs) */
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, out, leg, wave, zone = 0] = process.argv.slice(2);
const text = fs.readFileSync(listing, 'latin1'), rd = f => new Uint8Array(fs.readFileSync(f));
const sym = n => parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') }); m.insertDisk(new AtrImage(rd(file)));
const joy = new Joystick(m.joysticks[0]), frame = () => { for (let i = 0; i < 312 * 114; i++) m.cycle(); };
const put = (n, v, o = 0) => m.mmu.write(sym(n) + o, v, 0);
for (let i = 0; i < 90; i++) frame();
for (let z = 0; z < +zone; z++) {
  put('GAMESTATE', 2); for (let i = 0; i < 12; i++) frame();
  m.keyboard.pressKey(12); for (let i = 0; i < 8; i++) frame(); m.keyboard.releaseKey(12);
  for (let i = 0; i < 60; i++) frame();
}
const target = +leg * 4 + +wave;
if (target > 1) {
  for (const [n, k] of Object.entries({ 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, HELIACT: 1, CLIMBERACT: 1, PLANEACT: 1,
    BOMBERACT: 1, TRUCKACT: 1, TOWERACT: 1, CRATEACT: 1, 'adr.MINEACT': 3, PENDINGCNT: 1, WAVETIMER: 1 })) for (let i = 0; i < k; i++) put(n, 0, i);
  const prev = target - 1; put('ZONELEG', prev > 4 ? 1 : 0); put('WAVENUM', prev > 4 ? prev - 4 : prev);
  for (let i = 0; i < 24; i++) frame();
}
const plan = [[23, 50], [-1, 20], [22, 50], [-1, 20], [23, 40]];   // Z, stand, X, stand, Z
let n = 0;
for (const [key, len] of plan) {
  if (key >= 0) m.keyboard.pressKey(key);
  for (let i = 0; i < len; i++) {
    joy.direction = n % 90 < 36 ? 1 : n % 90 < 45 ? 0 : n % 90 < 81 ? 2 : 0;
    joy.trigger = n % 60 > 20; put('SHIELD', 100); frame();
    if (n % 2 === 0) fs.writeFileSync(`${out}/${String(n / 2).padStart(4, '0')}.raw`, m.frame);
    n++;
  }
  if (key >= 0) m.keyboard.releaseKey(key);
}
