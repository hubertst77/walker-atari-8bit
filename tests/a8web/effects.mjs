/* node effects.mjs walker-test.atr walker.lst campaign.bin: every zone brings its own blasts, a
 * vehicle blows up three times also at the edges, the beam of a drone strikes once and can be left
 * or stopped, the ship fires orbs in place of missiles. */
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
const campaign = rd(process.argv[4]), PAGES = campaign.length / 256 / 4;
const press = k => { m.keyboard.pressKey(k); frame(6); m.keyboard.releaseKey(k); frame(4); };
const zone = (z, key) => { press(key); for (let g = 0; get('ZONENUM') !== z && g < 100; g++) frame(10); frame(100); };
const none = () => {
  put('SHIELD', 100); put('LIVES', 3); put('SPECON', 0); put('WAVETIMER', 90); put('PENDINGCNT', 0); put('TRAINACT', 0); put('LEVEL', 0);
  for (const [n, k] of [['adr.SOLACT', 6], ['adr.TANKACT', 2], ['adr.SNACT', 2], ['adr.PARAACT', 3], ['HELIACT', 1], ['BOMBERACT', 1], ['CLIMBERACT', 1], ['TRUCKACT', 1], ['TOWERACT', 1], ['CRATEACT', 1], ['adr.MINEACT', 3], ['adr.ESHACT', 4], ['adr.EXPACT', 3]]) for (let i = 0; i < k; i++) put(n, 0, i);
};
const blasts = z => {
  for (let i = 0; i < 432; i++) {
    const want = campaign[(z * PAGES + 1) * 256 + i];
    if (get('adr.SPR_EXPA_D', i) !== want) fail(`blast byte ${i} of zone ${z}`);
    if (i < 216 && m.mmu.read(0x540 + i, 0) !== (want & ~((want >> 1) & 0x55))) fail(`street blast byte ${i} of zone ${z}`);
  }
};
const shoot = (x, y) => { put('adr.PSHACT', 1); put('adr.PSHX', x); put('adr.PSHY', y); put('adr.PSHDX', 0); put('adr.PSHDY', 0); put('adr.PSHLIFE', 9); };
frame(300); blasts(0);
zone(3, 24); blasts(3);
if ([...campaign.slice(256, 688)].join() === [...campaign.slice((3 * PAGES + 1) * 256, (3 * PAGES + 1) * 256 + 432)].join()) fail('the last zone has no blasts of its own');

/* a tank at the left edge, in the middle, at the right edge */
const three = [];
for (const x of [0, 60, 144]) {
  none(); put('PLANEACT', 0); put('WX', 88); put('adr.TANKACT', 1); put('adr.TANKX', x); put('adr.TANKHP', 1); put('adr.TANKCD', 50); tick();
  shoot(x + 8, 122); let n = 0, was = [0, 0, 0];
  for (let i = 0; i < 26; i++) {
    put('SHIELD', 100); put('WAVETIMER', 90); tick();
    for (let k = 0; k < 3; k++) { const t = get('adr.EXPACT', k) ? get('adr.EXPTIMER', k) : 0; if (t > was[k]) { n++; if (get('adr.EXPX', k) > 156 || get('adr.EXPY', k) > 132) fail('a blast outside the picture'); } was[k] = t; }
  }
  if (was.some(t => t)) fail('blasts without an end');
  three.push(n);
}
if (three.join() !== '3,3,2') fail('blasts of a tank left, middle, right: ' + three);

/* the second drone */
const drone = (each) => {
  none(); put('WX', 112); put('PLANEACT', 1); put('PLANEHP', 2); put('PLANEX', 0); put('PLANEDROP', 84); put('DRONELEFT', 1); put('BEAMT', 5); put('DRONEBACK', 0);
  const hits = []; let burning = 0;
  for (let i = 0; i < 130 && get('DRONELEFT') === 1; i++) {
    put('WAVETIMER', 90); each(); tick();
    if (get('PLANEDROP') === 0 && get('BEAMT') > 0 && get('BEAMT') < 5) burning++;
    const s = get('SHIELD'); if (s < 100) { hits.push([get('BEAMT'), 100 - s]); put('SHIELD', 100); }
  }
  return { hits, burning };
};
let d = drone(() => {});
if (d.burning !== 4 || JSON.stringify(d.hits[0]) !== '[4,18]' || d.hits.filter(h => h[0] && h[0] < 5).length !== 1) fail('beam: ' + JSON.stringify(d));
d = drone(() => { if (get('PLANEDROP') < 13) put('WX', Math.max(88, get('WX') - 2)); });
if (d.burning !== 4 || d.hits.length) fail('leaving the beam does not help: ' + JSON.stringify(d));
d = drone(() => { if (get('PLANEDROP') === 6) { put('PLANEHP', 1); shoot(get('PLANEX') + 10, get('PLANEY') + 4); } });
if (d.burning || d.hits.length) fail('a drone shot down still burns: ' + JSON.stringify(d));

/* the ship: whenever a shot flies no missile is seen */
press(24); let g = 0; while (!get('TRAINACT') && g++ < 3000) frame();
let orbs = 0;
for (let i = 0; i < 200; i++) { put('SHIELD', 100); tick(); for (let k = 0; k < 4; k++) { if (get('adr.ESHACT', k)) orbs++; if (get('adr.PESHACT', k)) fail('a missile beside an orb'); } }
if (!orbs) fail('the ship does not fire');
zone(0, 31); blasts(0);
let missiles = 0;
for (let i = 0; i < 300; i++) { put('SHIELD', 100); tick(); for (let k = 0; k < 4; k++) missiles += get('adr.PESHACT', k); }
if (!missiles) fail('no missiles in Berlin any more');
console.log('[PASS] effects: blasts of zone 3 and 0 in place, vehicles blow up 3, 3, 2 times, beam 18 once and avoidable, orbs without missiles');
