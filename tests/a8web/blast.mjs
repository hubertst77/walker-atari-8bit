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
if (all('adr.FALLY', 4).some(y => !y) || speed.some(f => f < 192 || f > 223)) fail(`thrown: ${speed}`);
const frame = () => { for (let i = 0; i < 312 * 114; i++) m.cycle(); };
let shaken = 0;
let still = true;
for (let i = 0; i < 40 * 312; i++) { for (let c = 0; c < 114; c++) m.cycle(); const now = mem(0xBC01) === 0x70; shaken += still && !now; still = now; }
if (shaken < 3 || shaken > 6 || v('SHAKE') || [0xBC01, 0xBCB6, 0xBD6B].some(a => mem(a) !== 0x70)) fail(`shaken ${shaken} times`);
calm(100); line(4, 32, 34, 58, 62, 92); put('adr.TANKACT', 1); put('adr.TANKX', 46); put('adr.TANKHP', 1); put('adr.TANKCD', 50);
for (const [k, x] of Object.entries({ PSHACT: 1, PSHX: 54, PSHY: 114, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, x);
tick(); tick(); const start = all('adr.FALLX', 4);
for (let i = 0; i < 9; i++) { calm(100); tick(); }
const moved = all('adr.FALLX', 4).map((x, i) => (x - start[i]) * (start[i] < 50 ? -1 : 1));
if (moved.some(d => d < 8)) fail(`they do not fly away from the blast: ${start} to ${all('adr.FALLX', 4)}`);
for (let i = 0; i < 20; i++) { calm(100); tick(); }

/* The truck: only the men who are still in it are thrown out, as many as find room, and the score
 * counts the truck alone. The first flight is caught at both edges. */
const truck = (x, cargo, falling, parked = 1) => {
  calm(100); for (let i = 0; i < 4; i++) put('adr.FALLY', 0, i); for (let i = 0; i < 6; i++) put('adr.SOLACT', 0, i);
  put('TORCHT', 1); tick(); put('WX', 134); for (let i = 0; i < 8; i++) { calm(100); tick(); }
  for (let i = 0; i < 4; i++) put('adr.FALLY', 0, i);
  put('TRUCKACT', 1); put('TRUCKX', x); put('TRUCKHP', 1); put('TRUCKPARKED', parked); put('TRUCKCARGO', cargo); put('TRUCKCD', 99);
  for (let i = 0; i < falling; i++) { put('adr.FALLY', 119, i); put('adr.FALLV', 240, i); put('adr.FALLX', 60, i); put('adr.FALLM', 0, i); }
  put('SCORE', 0); put('SCORE', 0, 1);
  for (const [k, n] of Object.entries({ PSHACT: 1, PSHX: x + 12, PSHY: 122, PSHDX: 0, PSHDY: 0, PSHLIFE: 9 })) put('adr.' + k, n);
  tick(); if (v('TRUCKACT')) fail('the truck stands');
  if (!all('adr.EXPACT', 3).includes(2)) fail('the truck blows up only once');
  const out = all('adr.FALLV', 4).filter((f, i) => v('adr.FALLY', i) && f < 224).length, score = v('SCORE') + 256 * v('SCORE', 1);
  let steps = 0;
  while (all('adr.FALLY', 4).some(y => y) && ++steps < 30) { if (all('adr.FALLX', 4).some((q, i) => v('adr.FALLY', i) && q > 152)) fail('a man outside the picture'); calm(100); put('TORCHT', 0); tick(); }
  if (steps > 17 || score !== 200) fail(`truck: ${steps} steps, score ${score}`);
  return out;
};
const cargo = [truck(20, 3, 0), truck(20, 0, 0), truck(40, 1, 0), truck(40, 3, 3), truck(40, 3, 4), truck(0, 3, 0), truck(136, 3, 0), truck(40, 3, 0, 2)];
if (cargo.join() !== '3,0,1,1,0,3,3,0') fail(`men out of the truck: ${cargo}`);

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
console.log(`[PASS] blast: four men thrown to both sides, picture shaken ${shaken} times; the truck throws out who is left, up to four; panic for ${far.panic} steps, the closest man is caught`);
