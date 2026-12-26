/* The best score goes to the last sector of the disk and comes back after a restart. A write
 * protected or missing disk must not stop the game, and nothing else on the disk may change.
 * Usage: node best.mjs walker.atr LISTING [OUTDIR]   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, out] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n}\\s*=`, 'm'))[1], 16);
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const original = rd(file), image = original.slice();
const entry = 16 + 384 + 8 + 3 * 16;                       // fourth entry of the catalog in sector 4
const sector = image[entry + 8] + 256 * image[entry + 9], at = 16 + 128 * (2 * sector - 1);  // a page: sectors 2n, 2n + 1
if (String.fromCharCode(...image.subarray(entry, entry + 5)) !== 'SCORE') fail('no SCORE entry');

function boot(bytes, options) {
  const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') }), disk = new AtrImage(bytes, options), joy = new Joystick(m.joysticks[0]);
  m.insertDisk(disk);
  const mem = a => m.mmu.read(a, 0), v = n => mem(sym(n)), frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
  const word = n => v(n) + 256 * mem(sym(n) + 1), put = (n, x) => { m.mmu.write(sym(n), x & 255, 0); m.mmu.write(sym(n) + 1, x >> 8, 0); };
  const until = (what, test, max) => { let f = 0; while (!test()) { frames(1); if (++f > max) fail(what); } return f; };
  const press = k => { m.keyboard.pressKey(k); frames(8); m.keyboard.releaseKey(k); frames(4); };
  const title = () => { frames(700); if (v('FRAMECNT') || mem(0xD301) !== 0xFE) fail('no title'); };
  const start = () => { for (const wait of [400, 0]) { joy.trigger = true; frames(8); joy.trigger = false; frames(wait); }   // title, Berlin
    until('no game', () => v('FRAMECNT') > 6 && mem(0xD301) === 0xFE && v('GAMESTATE') === 0, 500); frames(30); };
  // A real last hit: no shield, one life left.
  const lose = score => { until('nobody hits the walker', () => { if (v('GAMESTATE') === 0) { m.mmu.write(sym('LIVES'), 1, 0); m.mmu.write(sym('SHIELD'), 1, 0); if (word('SCORE') !== score) put('SCORE', score); }
    return v('GAMESTATE') === 1; }, 3000); };
  const shot = n => { if (out) fs.writeFileSync(`${out}/${n}.raw`, m.frame); };
  return { m, disk, v, word, frames, until, press, title, start, lose, shot, mem };
}
const stored = b => b[at] + 256 * b[at + 1];

let g = boot(image);
g.title(); g.shot('title');
if (g.word('BEST') !== 0) fail('a new disk has a score');
g.start(); g.shot('game');
const ink = (h, where) => { if (h.mem(0x2C1) !== h.mem(0x690)) fail(`${where}: the sniper is $${h.mem(0x2C1).toString(16)}, soldiers are $${h.mem(0x690).toString(16)}`); };
ink(g, 'Berlin after the title');
g.lose(1337);
g.until('nothing saved', () => g.v('BESTNEW') === 0, 400); g.frames(60); g.shot('over');
const first = g.disk.toBytes(), disk1 = first.slice();
if (stored(disk1) < 1337 || (stored(disk1) ^ disk1[at + 2] + 256 * disk1[at + 3]) !== 0xFFFF) fail(`sector ${sector} holds ${stored(disk1)}`);
for (let i = 0; i < disk1.length; i++) if (disk1[i] !== original[i] && (i < at || i >= at + 128)) fail('another sector was written at ' + i);
const best = stored(disk1), tick = g.v('FRAMECNT');
g.frames(20); if (g.v('FRAMECNT') === tick) fail('the game stopped after writing');
g.press(12); g.frames(60);
if (g.v('GAMESTATE') !== 0 || g.word('BEST') !== best) fail('no new game with the same best score');
g.lose(200); g.frames(200);                               // worse: stays as it is
if (stored(g.disk.toBytes()) !== best) fail('a worse score was written');

g = boot(disk1.slice(), { writeProtected: true });
g.title(); g.shot('again');
if (g.word('BEST') !== best) fail(`after a restart ${g.word('BEST')} instead of ${best}`);
g.start(); g.lose(9000);
const t = g.until('a protected disk stops the game', () => g.v('BESTNEW') === 0 && g.mem(0xD301) === 0xFE && g.v('FRAMECNT') !== 0, 3000);
g.frames(100); g.press(12); g.frames(60);
if (g.v('GAMESTATE') !== 0 || g.word('BEST') < 9000) fail('no new game with a protected disk');

g.m.ejectDisk(); g.lose(12000);
let n = g.until('a missing disk stops the game', () => g.v('BESTNEW') === 0 && g.mem(0xD301) === 0xFE, 6000);
const before = g.v('FRAMECNT'); n += g.until('a missing disk stops the game', () => g.v('FRAMECNT') !== before, 3000);
console.log(`[PASS] best score ${best} in sector ${sector}, back after a restart; protected disk ${(t / 50).toFixed(1)} s, no disk ${(n / 50).toFixed(1)} s, then the game goes on`);
