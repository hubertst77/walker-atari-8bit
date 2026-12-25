/* The game does not redraw the legs of the walker and the train cars while nothing touched
 * them. Play at random, freeze the scene, and compare all three buffers with a full redraw.
 * Usage: node untouched.mjs walker-test.atr LISTING   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), put = (n, ...v) => v.forEach((b, i) => m.mmu.write(sym(n) + i, b, 0));
const frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
while (!(mem(0xD301) === 0xFE && mem(sym('FRAMECNT')) > 6)) frames(1);
const joy = new Joystick(m.joysticks[0]);
let seed = 5;
const rnd = n => (seed = (seed * 1103515245 + 12345) & 0x7fffffff, (seed >> 8) % n);
// A new tick has just begun, so nothing is half drawn.
const clock = sym('FRAMECNT'), settle = () => { const t = mem(clock); while (mem(clock) === t) m.cycle(); };
const buffers = () => settle() ?? [[0xA000, 4080], [0xB000, 1680], [0x0800, 2040], [0x1000, 3720], [0xC000, 4080], [0xD800, 1680]]
  .map(([a, n]) => Array.from({ length: n }, (_, i) => mem(a + i)));
const GONE = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.MINEACT': 3, 'adr.SNACT': 2, 'adr.PARAACT': 3, 'adr.BOMBACT': 3, 'adr.EXPACT': 3,
  'adr.PSHACT': 3, 'adr.ESHACT': 4, 'adr.FALLY': 2, HELIACT: 1, CLIMBERACT: 1, BOMBTIMER: 1, BOMBERACT: 1, PLANEACT: 1, TRUCKACT: 1,
  TOWERACT: 1, CRATEACT: 1, FIRECOOL: 1, SPLASHT: 1, SMOKEX: 1, MUZZLET: 1 };
let bad = 0, key = -1, cars = 0;
for (let round = 0; round < 60; round++) {
  if (round === 20) { m.keyboard.pressKey(31); frames(6); m.keyboard.releaseKey(31); frames(200); }   // key 1: the train
  for (let i = 0; i < 6 + rnd(6); i++) {
    if (key >= 0) m.keyboard.releaseKey(key);
    key = [23, 22, -1][rnd(3)];
    if (key >= 0) m.keyboard.pressKey(key);
    joy.trigger = rnd(4) > 0; joy.direction = 1 << rnd(4);
    put('LIVES', 3); put('SHIELD', 100, 0);
    if (mem(sym('TRAINACT'))) { put('adr.CARHP', ...Array(5).fill(9)); }
    frames(5 + rnd(20));
  }
  if (key >= 0) m.keyboard.releaseKey(key);
  key = -1; joy.trigger = false; joy.direction = 0;
  while (mem(sym('PANDUE'))) frames(1);    // on the way to the next view the enemy block has another use
  put('GAMESTATE', 3); put('OVERTIMER', 255);
  frames(10);
  for (const [n, k] of Object.entries(GONE)) put(n, ...Array(k).fill(0));
  frames(24);
  const kept = buffers();
  put('adr.BUFSCROLLX', 255, 255, 255);
  frames(24);
  const fresh = buffers();
  let diff = 0;
  kept.forEach((b, k) => b.forEach((v, i) => { if (v !== fresh[k][i]) { if (!diff++) console.log(`  round ${round}: block ${k} row ${i / 40 | 0} column ${i % 40}`); } }));
  bad += diff > 0; cars += mem(sym('TRAINACT'));
  put('GAMESTATE', 0); put('OVERTIMER', 0);
}
console.log(`[${bad || !cars ? 'FAIL' : 'PASS'}] legs and train left alone equal a full redraw: 60 scenes, ${cars} with the train, ${bad} wrong`);
process.exit(bad || !cars ? 1 : 0);
