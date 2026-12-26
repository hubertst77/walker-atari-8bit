// A tank which fires shows its second picture for six steps, then the first one again, and a tank
// destroyed in the flash does not leave it to the next one. The wreck burns and the fire moves.
// node tankfire.mjs walker-test.atr walker.lst   (from a folder with node_modules and os.rom)
import fs from 'node:fs'; import path from 'node:path'; import assert from 'node:assert'; import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing] = process.argv.slice(2);
const text = fs.readFileSync(listing, 'latin1'), rd = f => new Uint8Array(fs.readFileSync(f));
const sym = n => parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') }); m.insertDisk(new AtrImage(rd(file)));
const frame = (k = 1) => { while (k--) for (let i = 0; i < 312 * 114; i++) m.cycle(); };
const put = (n, v, o = 0) => m.mmu.write(sym(n) + o, v, 0), get = (n, o = 0) => m.mmu.read(sym(n) + o, 0);
const top = () => Array.from({ length: 48 }, (_, i) => get(i < 24 ? 'adr.SPR_TANK_D' : 'adr.SPR_TANK_M', i % 24)).join();
const others = { 'adr.SOLACT': 6, 'adr.SNACT': 2, 'adr.PARAACT': 3, CLIMBERACT: 1, TOWERACT: 1, CRATEACT: 1, 'adr.MINEACT': 3, TRUCKACT: 1, HELIACT: 1, BOMBERACT: 1, PLANEACT: 1 };
const clean = () => { for (const [n, k] of Object.entries(others)) for (let i = 0; i < k; i++) put(n, 0, i); put('SHIELD', 100); };
frame(90);
for (let z = 0; z < 4; z++) {
  if (z) { put('GAMESTATE', 2); frame(12); m.keyboard.pressKey(12); frame(8); m.keyboard.releaseKey(12); frame(700); }
  assert.equal(get('ZONENUM'), z);
  const still = top(), turn = Array.from({ length: 48 }, (_, i) => get('adr.ZONE_INFO', 71 + i));
  const fired = still.split(',').map((v, i) => v ^ turn[i]).join();
  assert.notEqual(still, fired);
  clean(); for (const i of [0, 1]) { put('adr.TANKACT', i, i); put('adr.TANKX', i ? 40 : 4, i); put('adr.TANKHP', 9, i); put('adr.TANKCD', i ? 5 : 100, i); }
  const steps = new Set(); let after = 0;
  for (let i = 0; i < 70; i++) {
    clean(); frame();
    assert([still, fired].includes(top()), `zone ${z}: tank damaged`);
    const cd = get('adr.TANKCD', 1);
    if (top() === fired) steps.add(cd);
    if (cd < 58 && cd > 50) { after++; assert.equal(top(), still, `zone ${z}: flash stays`); }
  }
  assert(steps.size >= 5 && after, `zone ${z}: flash in ${[...steps]}`);
  // Two tanks share the picture: only the state of the one drawn last may stay in memory.
  put('adr.TANKACT', 1, 0); put('adr.TANKCD', 100, 0); put('adr.TANKCD', 133, 1); frame(3); put('adr.TANKACT', 0, 1);
  for (let i = 0; i < 12; i++) { clean(); put('adr.TANKCD', 100, 0); frame(); }
  assert.equal(top(), still, `zone ${z}: flash left by a tank which is gone`);
  // Fire over the wreck, on the screen just shown.
  put('SMOKEX', 40);
  const seen = new Set();
  for (let i = 0; i < 40; i++) {
    clean(); put('adr.TANKCD', 100, 0); put('adr.TANKX', 4, 0); frame();
    let s = ''; const w = 376;                             // lines 112..119 of the picture
    for (let y = 0; y < 8; y++) s += Array.from(m.frame.slice((132 + y) * w + 100, (132 + y) * w + 160)).join();
    seen.add(s);
  }
  assert(seen.size >= 3, `zone ${z}: fire stands still`);
  put('SMOKEX', 0);
  console.log(`[PASS] zone ${z}: flash for six steps and gone again, fire in ${seen.size} pictures`);
}
