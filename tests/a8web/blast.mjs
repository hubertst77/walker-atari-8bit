/* A blast throws the men near it to both sides, the walker's advance makes them run, big blasts shake the picture.
 * Usage: node blast.mjs walker-test.atr LISTING   (os.rom in the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2), rd = f => new Uint8Array(fs.readFileSync(f)), text = fs.readFileSync(listing, 'latin1');
const names = {}, sym = n => names[n] ??= parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), v = (n, i = 0) => mem(sym(n) + i), put = (n, x, i = 0) => m.mmu.write(sym(n) + i, x, 0);
const frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
const tick = () => { const t = v('FRAMECNT'); let g = 0; while (v('FRAMECNT') === t) { for (let i = 0; i < 114; i++) m.cycle(); if (++g > 312 * 500) fail('the game stands still'); } };
const press = k => { m.keyboard.pressKey(k); frames(6); m.keyboard.releaseKey(k); frames(4); };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) frames(1);
const GROUPS = { 'adr.SOLACT': 6, 'adr.TANKACT': 2, 'adr.SNACT': 2, 'adr.PARAACT': 3, HELIACT: 1, PLANEACT: 1, BOMBERACT: 1, CLIMBERACT: 1, TRUCKACT: 1,
  TOWERACT: 1, BOMBTIMER: 1, CRATEACT: 1, 'adr.MINEACT': 3, 'adr.ESHACT': 4, PENDINGCNT: 1 };
const calm = shield => { for (const [n, k] of Object.entries(GROUPS)) for (let i = 0; i < k; i++) put(n, 0, i); put('WAVETIMER', 90); put('SPECON', 0); put('SHIELD', shield); };

const line = (...xs) => xs.forEach((x, i) => { put('adr.SOLACT', 1, i); put('adr.SOLX', x, i); put('adr.SOLCD', 60, i); });
const all = (n, k) => Array.from({ length: k }, (_, i) => v(n, i));

/* A tank with its middle at 54 blows up. Men within 18 pixels fly away from it, four at a time. */
calm(100); put('WX', 134); line(4, 32, 34, 58, 62, 92);
put('adr.TANKACT', 1); put('adr.TANKX', 46); put('adr.TANKHP', 1); put('adr.TANKCD', 50);
for (const [k, x] of Object.entries({ PSHACT: 1, PSHX: 54, PSHY: 114, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, x);
tick(); tick();
if (v('adr.TANKACT')) fail('the tank stands');
if (all('adr.SOLACT', 6).join() !== '1,0,0,0,0,1') fail(`men left: ${all('adr.SOLACT', 6)}`);
const from = all('adr.FALLX', 4), speed = all('adr.FALLV', 4);
if (all('adr.FALLY', 4).some(y => !y) || speed.some(f => f < 224)) fail(`thrown: ${speed}`);
const frame = () => { for (let i = 0; i < 312 * 114; i++) m.cycle(); };
let shaken = 0;
for (let i = 0; i < 40; i++) { frame(); shaken += mem(0xBC01) !== 0x70; }
if (shaken < 3 || shaken > 6 || v('SHAKE') || [0xBC01, 0xBCB6, 0xBD6B].some(a => mem(a) !== 0x70)) fail(`shaken ${shaken} times`);
calm(100); line(4, 32, 34, 58, 62, 92); put('adr.TANKACT', 1); put('adr.TANKX', 46); put('adr.TANKHP', 1); put('adr.TANKCD', 50);
for (const [k, x] of Object.entries({ PSHACT: 1, PSHX: 54, PSHY: 114, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, x);
tick(); tick(); const start = all('adr.FALLX', 4);
for (let i = 0; i < 9; i++) { calm(100); tick(); }
const moved = all('adr.FALLX', 4).map((x, i) => (x - start[i]) * (start[i] < 50 ? -1 : 1));
if (moved.some(d => d < 8)) fail(`they do not fly away from the blast: ${start} to ${all('adr.FALLX', 4)}`);
for (let i = 0; i < 20; i++) { calm(100); tick(); }

/* He walks at them: they turn back with their hands up and do not shoot. The closest one is caught. */
const charge = (...xs) => {
  calm(100); put('WX', 134); line(...xs); put('adr.SOLACT', 0, 0); m.keyboard.pressKey(23);
  let panic = 0, shots = 0, back = 0;
  for (let i = 0; i < 26; i++) { const x = v('adr.SOLX', 1); tick(); for (const k of ['adr.ESHACT']) for (let j = 0; j < 4; j++) { shots += v(k, j); put(k, 0, j); } put('SHIELD', 100); put('WAVETIMER', 90); panic += v('adr.SOLCD', 1) === 127; back += v('adr.SOLX', 1) < x; }
  m.keyboard.releaseKey(23); for (let i = 0; i < 6; i++) { put('adr.ESHACT', 0); tick(); }
  return { panic, shots, back, alive: all('adr.SOLACT', 6).slice(1), cd: v('adr.SOLCD', 1) };
};
const far = charge(0, 70), near = charge(0, 108);
if (far.panic < 8 || far.back < 6 || far.shots || !far.alive[0] || far.cd > 100 && far.cd < 128) fail(`far: ${JSON.stringify(far)}`);
if (near.alive[0]) fail(`the closest man escapes: ${JSON.stringify(near)}`);
/* He walks away or stands: no panic. */
calm(100); put('WX', 100); line(0, 70); m.keyboard.pressKey(22);
for (let i = 0; i < 12; i++) { put('adr.SOLCD', 60, 1); tick(); if (v('adr.SOLCD', 1) === 127) fail('panic without a reason'); }
m.keyboard.releaseKey(22);
console.log(`[PASS] blast: four men thrown to both sides, picture shaken ${shaken} times; panic for ${far.panic} steps, the closest man is caught`);
