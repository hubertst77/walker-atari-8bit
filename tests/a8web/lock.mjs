/* node lock.mjs walker-test.atr walker.lst: the crosshair over a machine. Brackets, ring and
 * crosshair again, for a cursor that moves sideways only, a machine that leaves, two that overlap,
 * and a shot goes where it went before. */
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [disk, lst] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(lst, 'latin1');
const N = {}, sym = n => N[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(disk)));
const frame = (k = 1) => { while (k--) for (let i = 0; i < 312 * 114; i++) m.cycle(); };
const put = (n, v, o = 0) => m.mmu.write(sym(n) + o, v, 0), get = (n, o = 0) => m.mmu.read(sym(n) + o, 0);
const tick = () => { const t = get('FRAMECNT'); while (get('FRAMECNT') === t) for (let i = 0; i < 114; i++) m.cycle(); };
const fail = why => { console.log('[FAIL] ' + why); process.exit(1); };
const ART = { cross: '10 28 44 82 92 82 44 28 10', brackets: 'c6 82 82 0 10 0 82 82 c6', ring: '38 44 44 0 54 0 44 44 38' };
const shown = () => {
  frame(4);
  const page = Array.from({ length: 256 }, (_, i) => m.mmu.read(0x9c00 + i, 0)), y = get('CY') + 28;
  if (page.some((v, i) => v && i >= 32 && i < 230 && (i < y || i > y + 8))) fail('lines of an old crosshair are left');
  const now = page.slice(y, y + 9).map(v => v.toString(16)).join(' ');
  return Object.keys(ART).find(k => ART[k] === now) ?? fail('unknown picture ' + now);
};
frame(400);
const quiet = () => {
  put('SHIELD', 100); put('LIVES', 3); put('SPECON', 0); put('WAVETIMER', 90); put('PENDINGCNT', 0); put('TRAINACT', 0);
  for (const [n, k] of [['adr.SOLACT', 6], ['adr.SNACT', 2], ['adr.PARAACT', 3], ['PLANEACT', 1], ['BOMBERACT', 1], ['CLIMBERACT', 1], ['TRUCKACT', 1], ['TOWERACT', 1], ['CRATEACT', 1], ['adr.MINEACT', 3], ['adr.ESHACT', 4]]) for (let i = 0; i < k; i++) put(n, 0, i);
};
const steps = n => { while (n--) { quiet(); put('adr.TANKCD', 60); put('adr.TANKCD', 60, 1); put('HELICD', 40); tick(); } };
const none = () => { quiet(); put('adr.TANKACT', 0); put('adr.TANKACT', 0, 1); put('HELIACT', 0); };
none(); put('CX', 60); put('CY', 110); steps(3);
if (shown() !== 'cross') fail('a sign without a machine');
/* a tank, the crosshair comes to it sideways */
put('adr.TANKACT', 1); put('adr.TANKX', 60); put('adr.TANKHP', 4); put('CX', 100); put('CY', 122); steps(3);
if (shown() !== 'cross') fail('locked too far away');
put('CX', 68); steps(2);
const first = get('LOCKART'); steps(3);
if (first !== 9 || shown() !== 'ring') fail(`brackets ${first}, then ${shown()}`);
/* a second one over it: the first one stays */
put('adr.TANKACT', 1, 1); put('adr.TANKX', 64, 1); put('adr.TANKHP', 4, 1); steps(3);
if (get('LOCKNO') !== 3 || get('LOCKART') !== 18) fail('the older target was dropped');
put('adr.TANKACT', 0); steps(2);
if (get('LOCKNO') !== 4 || get('LOCKART') !== 9) fail('no change to the second tank');
if (get('CX') !== 68 || get('CY') !== 122) fail('the crosshair was moved');
/* a helicopter flies through a crosshair at rest */
none(); put('CX', 60); put('CY', 34); put('HELIACT', 1); put('HELIX', 30); put('HELIY', 28); put('HELIHP', 3);
const seen = [];
for (let i = 0; i < 44; i++) { steps(1); const v = get('LOCKART'); if (v !== seen.at(-1)) seen.push(v); }
if (!seen.join().startsWith('0,9,18')) fail('helicopter: ' + seen);
put('HELIACT', 0); steps(2);
if (shown() !== 'cross') fail('the sign outlived the machine');
/* and no sign when the game is lost */
put('HELIACT', 1); put('HELIX', 52); steps(8); put('GAMESTATE', 1); put('OVERTIMER', 200); tick(); tick();
if (shown() !== 'cross') fail('a sign after the end');
console.log('[PASS] lock: brackets, ring, crosshair; sideways, passing by, two tanks, destroyed, game over');
