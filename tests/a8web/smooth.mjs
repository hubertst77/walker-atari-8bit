/* The way from one view to the next. Every TV frame is compared with a picture computed here
 * from the untouched panorama, the street with its bodies and the walker shapes. Afterwards the
 * panorama has to be as before and the street has to have moved by the length of the way.
 * Usage: node smooth.mjs walker-test.atr LISTING [zone] [raw output dir]   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, zone = '0', out] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const LINE = 114, FRAME = 312 * LINE, mem = a => m.mmu.read(a & 0xFFFF, 0), put = (n, ...v) => v.forEach((b, i) => m.mmu.write(sym(n) + i, b, 0));
const dump = (a, n) => Uint8Array.from({ length: n }, (_, i) => mem(a + i));
const reg = new Uint8Array(32);
for (let a = 0; a < 32; a++) m.observeWrite(0xD000 + a, (_, v) => { reg[a] = v; });
let fine = 0, list = 0;
m.observeWrite(0xD404, (_, v) => { fine = v; });
m.observeWrite(0xD403, (_, v) => { list = v; });
const run = lines => { for (let i = 0; i < lines * LINE; i++) m.cycle(); };
while (!(mem(0xD301) === 0xFE && mem(sym('FRAMECNT')) > 6)) run(312);
if (+zone) {
  const key = [0, 30, 26, 24][+zone];
  m.keyboard.pressKey(key); run(312 * 8); m.keyboard.releaseKey(key); run(312 * 300);
  put('GAMESTATE', 1); m.keyboard.pressKey(12); run(312 * 8); m.keyboard.releaseKey(12); run(312 * 20);
}
const ENEMIES = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, 'adr.FALLY': 2, HELIACT: 1, PLANEACT: 1, BOMBERACT: 1,
  CLIMBERACT: 1, TRUCKACT: 1, TOWERACT: 1, BOMBTIMER: 1, PENDINGCNT: 1 };
const LOW = sym('adr.BG_BERLIN_DATA'), HIGH = 0xE4D0, STREET = 0xF9C8, C1 = 0xB690, C2 = 0xBE20;
const ART = sym('adr.SPR_WALKER'), INK = sym('adr.WALKER_INK'), HOLE = sym('adr.WALKER_HOLE');
const base = r => r < 58 ? LOW + 88 * r : HIGH + 88 * (r - 58);
let bad = 0, frames = 0, ways = 0, torn = 0;
const wrong = (...a) => { if (bad++ < 12) console.log('  ', ...a); };
for (let way = 0; way < 7; way++) {
  put('SHIELD', 100, 0); put('LIVES', 3); put('WX', [124, 88, 100, 134, 110, 96, 134][way]);
  // Clear the wave, leave some bodies behind.
  while (!mem(sym('PANDUE'))) {
    for (const [n, k] of Object.entries(ENEMIES)) put(n, ...Array(k).fill(0));
    for (let i = 0; i < 40; i++) m.mmu.write(STREET + 40 * (6 + i % 12) + (i * 7 + way * 5) % 40, 0xC3 ^ i, 0);
    for (let i = 0; i < 78 && !mem(sym('PANDUE')); i++) run(4);
  }
  const from = mem(sym('SCROLLX')), low = dump(LOW, 5104 + 88), high = dump(HIGH, 5368), street = dump(STREET, 720), clean = [...dump(C1, 280), ...dump(C2 + 40, 440)];
  const cells = r => r < 58 ? low.subarray(88 * r) : high.subarray(88 * (r - 58));
  let first = 0, steps = 0, last = null, lastN = -1, n = -1, prevFine = 0, prevList = 0;
  run(120 - 0);
  let guard = 0;
  while (mem(sym('PANDUE'))) {
    if (guard++ > 400) { wrong('never arrives'); break; }
    // Line 200: the game picture is complete and the VBI has not touched anything yet.
    do m.cycle(); while (mem(0xD40B) !== 100);
    const way_ = list >= 8 && list < 16;
    if (way_) {
      if (n < 0 || fine !== prevFine || list !== prevList) n++;
      prevFine = fine; prevList = list;
      frames++;
      const target = [48, 32, 16, 0, 40, 24, 8, 44][way + 1], start = from < target ? from + 88 : from, p = 4 * start - 2 * n, dist = start - target;
      const wx = mem(sym('WX')) >> 2 << 2, pose = mem(sym('OLDPOSE')), drop = mem(sym('OLDDROP'));
      if (fine !== (2 * n & 15)) wrong('step', n, 'fine', fine);
      const view = Math.ceil((p + fine) / 4) - 0;
      const pal = [0, mem(0x2C4), mem(0x2C5), mem(0x2C6)], st = [0, pal[1], mem(0x695), mem(0x690)], blood = [0, pal[1], st[2], mem(0x6DA)];
      let diff = 0, where = '';
      for (let y = 0; y < 144; y++) {
        const colours = y >= 129 ? blood : y >= 115 ? st : pal;
        let r = y;
        if (y < 119) {
          const fetch = base(y) + view - 4;
          if (((fetch >> 8 & 15) === 15 && (fetch & 255) >= 209) || (view >= 49 && (y === 57 || y === 118))) r = y - 1;
        }
        const back = at => {                          // pixel at of the whole row
          let b;
          if (y < 119) b = cells(r)[at >> 2];
          else {
            const q = (y - 119) % 18, x = (at >> 2) - start;
            b = x >= 0 ? (y < 137 ? street[40 * q + x] : clean[40 * q + x]) : clean[40 * q + ((x % 40) + 40) % 40];
          }
          return b >> 6 - 2 * (at & 3) & 3;
        };
        for (let x = 0; x < 160; x++) {
          let c = back(p + x), ink = -1;
          const wy = r - 81, bx = x - wx;
          if (wy >= 0 && wy < 48 && bx >= 0 && bx < 24) {
            const src = wy < 24 ? (wy < drop ? -1 : ART + 6 * (wy - drop)) : ART + 144 * (4 + pose) + 6 * (wy - 24);
            if (src >= 0) {
              const code = mem(src + (bx >> 2)), sh = 6 - 2 * (bx & 3);
              c = c & (mem(HOLE + code) >> sh & 3) | mem(INK + code) >> sh & 3;
            }
          }
          if (r === 99 && bx > 0 && bx < 9) c = 3;     // the gun
          let want = colours[c];
          for (let i = 1; i < 4; i++) { const k = x + 48 - reg[i]; if (y >= 81 && k >= 0 && k < 8 && mem(0x9C00 + 256 * i + y + 32) & 128 >> k) want = reg[18 + i]; }
          const k = x + 48 - reg[0];
          if (k >= 0 && k < 8 && mem(0x9C00 + y + 32) & 128 >> k) want = reg[18];
          const got = m.frame[(y + 24) * 376 + 28 + 2 * x];
          if ((got ^ want) & 0xFE) { if (!diff++) where = `x=${x} y=${y}`; }
        }
      }
      if (diff) wrong(`way ${from}-${target} step ${n}: ${diff} pixels, first ${where}`);
      if (n === lastN && last && Buffer.compare(last, Buffer.from(m.frame.subarray(24 * 376, 168 * 376)))) torn++;
      last = Buffer.from(m.frame.subarray(24 * 376, 168 * 376)); lastN = n; steps = n;
    }
    if (out) fs.writeFileSync(`${out}/${String(way).padStart(2, '0')}-${String(guard).padStart(4, '0')}.raw`, m.frame);
    run(20);
  }
  const target = mem(sym('SCROLLX')), dist = (from - target + 88) % 88;
  if (steps !== dist * 2) wrong(`way ${from}-${target}: ${steps} steps instead of ${dist * 2}`);
  const same = (a, b) => a.every((v, i) => v === b[i]);
  if (!same(low.subarray(0, 5104), dump(LOW, 5104)) || !same(high, dump(HIGH, 5368))) wrong(`way ${from}-${target}: panorama damaged`);
  const now = dump(STREET, 720), nowClean = [...dump(C1, 280), ...dump(C2 + 40, 440)], c2 = dump(C2, 40);
  for (let i = 0; i < 720; i++) {
    const r = i - i % 40, x = i % 40, turned = clean[r + ((x - dist) % 40 + 40) % 40];
    if (nowClean[i] !== turned || (r === 240 && c2[x] !== turned)) { wrong(`way ${from}-${target}: clean street row ${r / 40} column ${x}`); break; }
    if (now[i] !== (x < dist ? turned : street[i - dist])) { wrong(`way ${from}-${target}: street row ${r / 40} column ${x}`); break; }
  }
  ways++;
}
console.log(`[${bad || torn ? 'FAIL' : 'PASS'}] zone ${zone}: ${ways} ways, ${frames} TV frames, ${bad} wrong, ${torn} torn`);
process.exit(bad || torn ? 1 : 0);
