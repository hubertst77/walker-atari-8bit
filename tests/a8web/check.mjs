/* Play WALKER on the A8 Web core (@sfotty-pie/a8) and check every displayed frame.
 *
 * After each PAL frame the expected picture is rebuilt from the frame buffer on screen,
 * the players and missiles, their last position registers and the street palette, and
 * compared with the emulator's own output, pixel by pixel. A frame buffer touched while
 * it is displayed, players shown with the wrong frame or a late palette change all fail.
 *
 * Usage: node check.mjs FILE.atr|xex LISTING FRAMES [--xe] [--basic] [--hop N] [--shots DIR] [--gif DIR FROM COUNT]
 * Needs: npm i @sfotty-pie/a8, os.rom (AltirraOS XL-XE) and basic.rom in the working directory.
 */
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
const req = createRequire(path.join(process.cwd(), 'x.js'));
const pkg = path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js');
const { Atari, AtrImage, buildBootDisk, Joystick } = await import(pathToFileURL(pkg));

const argv = process.argv.slice(2);
const [file, listing, count] = argv;
const has = f => argv.includes(f), after = (f, n = 1) => argv[argv.indexOf(f) + n];
const rd = f => new Uint8Array(fs.readFileSync(f));
const text = fs.readFileSync(listing, 'latin1');
const sym = n => {
  const m = text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'));
  if (!m) throw Error('symbol ' + n);
  return parseInt(m[1], 16);
};
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom'), basic: has('--basic') ? rd('basic.rom') : undefined,
  ...(has('--xe') ? { xeBankCount: 4, separateAnticAccess: true } : {}) });
m.insertDisk(file.endsWith('.xex') ? buildBootDisk(rd(file)) : new AtrImage(rd(file)));
const reg = new Uint8Array(0x20);
for (let a = 0; a < 0x20; a++) m.observeWrite(0xD000 + a, (_, v) => { reg[a] = v; });
// The list ANTIC runs now; the shadow may already name the next one.
let list = 0;
m.observeWrite(0xD402, (_, v) => { list = list & 0xFF00 | v; });
m.observeWrite(0xD403, (_, v) => { list = list & 0xFF | v << 8; });
const mem = a => m.mmu.read(a, 0);
let sky = null;                  // positions, widths and colours of P1..P3 above row 80
const S = Object.fromEntries(['GAMESTATE', 'ZONENUM', 'LIVES', 'SHIELD', 'ZONELEG', 'WAVENUM', 'TRAINACT', 'FRAMECNT', 'CX', 'CY', 'WX',
  'WALKERFRAME', 'WALKMOVED', 'SCROLLX', 'FIRECOOL'].map(n => [n, sym(n)]));
const LINE = 114, FRAME = 312 * LINE, SAMPLE = 240 * LINE;
const DLS = { 0xBC00: [0xA000, 102, 0xB000], 0xBCB5: [0x0800, 51, 0x1000], 0xBD6A: [0xC000, 102, 0xD800] };
const want = new Uint8Array(320 * 144);
let lift = 0;                    // a blast shakes the picture: it begins two lines higher, the players stay
let seed = 7;
const rnd = n => (seed = (seed * 1103515245 + 12345) & 0x7fffffff, (seed >> 8) % n);

function expected() {
  const dl = list, map = DLS[dl];
  if (!map) return false;
  const [a, split, b] = map, pf = [mem(0x2C8), mem(0x2C4), mem(0x2C5), mem(0x2C6)];
  const street = [pf[0], pf[1], mem(0x695), mem(0x690)], blood = [pf[0], pf[1], mem(0x695), mem(0x6DA)], col = [0, 1, 2, 3].map(i => mem(0x2C0 + i)), fifth = mem(0x2C7);
  lift = mem(dl + 1) === 0x50 ? 2 : 0;
  for (let y = lift; y < 144; y++) {
    const row = y < split ? a + y * 40 : b + (y - split) * 40, pal = y >= 129 ? blood : y >= 115 ? street : pf;
    for (let x = 0; x < 40; x++) {
      const v = mem(row + x);
      for (let k = 0; k < 4; k++) {
        const c = pal[v >> (6 - 2 * k) & 3], at = (y - lift) * 320 + x * 8 + k * 2;
        want[at] = want[at + 1] = c;
      }
    }
    const put = (h, colour) => { const x = (h - 48) * 2; if (x >= 0 && x < 320) want[(y - lift) * 320 + x] = want[(y - lift) * 320 + x + 1] = colour; };
    const miss = mem(0x9B00 + y - lift + 32);
    for (let i = 0; i < 4; i++) {
      const wide = [1, 2, 1, 4][reg[12] >> 2 * i & 3];
      for (let k = 0; k < 2 * wide; k++) if (miss & (2 >> (k / wide | 0)) << 2 * i) put(reg[4 + i] + k, fifth);
    }
    for (let i = 3; i >= 0; i--) {
      const bits = mem(0x9C00 + 256 * i + y - lift + 32), up = i && y < 80;
      const h = up ? sky[i] : reg[i], w = up ? sky[8 + i] + 1 : 1, ink = up ? sky[18 + i] : reg[18 + i];
      for (let k = 0; k < 8 * w; k++) if (bits & 128 >> (k / w | 0)) put(h + k, ink);
    }
  }
  return true;
}

const joy = new Joystick(m.joysticks[0]);
const dir = has('--shots') ? after('--shots') : null, gif = has('--gif') ? [after('--gif'), +after('--gif', 2), +after('--gif', 3)] : null;
let started = 0, checked = 0, bad = 0, flips = 0, last = -1, lastFlip = 0, lastTick = 0, tickAt = 0, key = -1, clears = 0, prevState = 0;
const gaps = {}, ticks = {}, seen = new Set(), rowsBad = {};
const N = +count, poses = {};
for (let f = 0; f < N; f++) {
  for (let i = 0; i < 60 * LINE; i++) m.cycle();
  sky = reg.slice();
  for (let i = 60 * LINE; i < SAMPLE; i++) m.cycle();
  const dl = list, ready = started || (mem(0xD301) === 0xFE && DLS[dl] && mem(S.FRAMECNT) > 6);
  let valid = false;
  if (ready) { if (!started) started = f; valid = f > started + 4 && expected(); }
  for (let i = SAMPLE; i < FRAME; i++) m.cycle();
  if (!ready) continue;
  if (dl !== last) { if (last >= 0) { const g = f - lastFlip; gaps[g] = (gaps[g] ?? 0) + 1; flips++; } last = dl; lastFlip = f; }
  if (valid) {
    checked++;
    let diff = 0, first = -1;
    for (let y = 0; y < 144 - lift; y++) for (let x = 0; x < 320; x++) {
      const got = m.frame[(y + 24) * 376 + 28 + x];
      if ((got ^ want[y * 320 + x]) & 0xFE) { diff++; rowsBad[y] = (rowsBad[y] ?? 0) + 1; if (first < 0) first = y * 320 + x; }
    }
    if (diff) {
      if (bad++ < 6) console.log(`  frame ${f}: ${diff} px differ, first x=${first % 320} y=${first / 320 | 0}, zone ${mem(S.ZONENUM)} leg ${mem(S.ZONELEG)} wave ${mem(S.WAVENUM)}`);
      if (dir && bad < 4) { fs.writeFileSync(`${dir}/bad${bad}-got.raw`, m.frame); fs.writeFileSync(`${dir}/bad${bad}-want.raw`, want); }
    }
  }
  const state = mem(S.GAMESTATE), scene = `${mem(S.ZONENUM)}${mem(S.ZONELEG)}${mem(S.WAVENUM)}${mem(S.TRAINACT)}${state}`;
  // --hop N: clear the zone every N frames to visit all of them; --hold Z: play zone Z in full.
  if (has('--hop') && !(has('--hold') && mem(S.ZONENUM) === +after('--hold')) && f % +after('--hop') === 0 && state === 0) m.mmu.write(S.GAMESTATE, 2, 0);
  if (state === 2 && prevState !== 2) clears++;
  prevState = state;
  if (!seen.has(scene)) { seen.add(scene); if (dir) fs.writeFileSync(`${dir}/scene-${scene}.raw`, m.frame); }
  if (gif && f >= gif[1] && f < gif[1] + gif[2]) fs.writeFileSync(`${gif[0]}/${String(f - gif[1]).padStart(4, '0')}.raw`, m.frame);
  // Random play: keyboard walks, joystick aims and fires. Refilled shield keeps it going.
  if (f % 40 === 0) {
    if (key >= 0) m.keyboard.releaseKey(key);
    key = [23, 22, -1][rnd(3)];
    if (state) key = 12;
    if (key >= 0) m.keyboard.pressKey(key);
    joy.trigger = rnd(5) > 0;
    joy.direction = 1 << rnd(4);
    if (!has('--mortal') && state === 0) { m.mmu.write(S.LIVES, 3, 0); m.mmu.write(S.SHIELD, 100, 0); }
  }
}
const time = (N - started) / 50;
console.log(`${path.basename(file)} ${has('--xe') ? '130XE 128K' : '800XL 64K'}${has('--basic') ? ' BASIC' : ''}: ` +
  `${checked} TV frames checked, ${bad} wrong; ${(flips / time).toFixed(2)} pictures/s over ${time.toFixed(0)} s, gaps (VBL) ${JSON.stringify(gaps)}`);
console.log(`  scenes zone/leg/wave/train/state: ${[...seen].join(' ')}; stage cleared ${clears}x`);
if (bad) console.log('  rows', JSON.stringify(rowsBad).slice(0, 300));
process.exit(bad ? 1 : 0);
