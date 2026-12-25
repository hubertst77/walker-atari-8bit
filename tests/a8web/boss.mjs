/* Trainer and boss keys on the A8 Web core: E, then 1..4. Aims at the boss like a player would.
 * Usage: node boss.mjs FILE LISTING [--fair] [--out DIR]   (cwd as for check.mjs)
 * --fair leaves the trainer off. --out writes frames (every second) and audio (s16le, 44100 Hz). */
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const { Atari, AtrImage, buildBootDisk, Joystick } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const argv = process.argv.slice(2), [file, listing] = argv, fair = argv.includes('--fair');
const out = argv.includes('--out') ? argv[argv.indexOf('--out') + 1] : null;
const text = fs.readFileSync(listing, 'latin1'), rd = f => new Uint8Array(fs.readFileSync(f));
const sym = n => parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
m.insertDisk(file.endsWith('.xex') ? buildBootDisk(rd(file)) : new AtrImage(rd(file)));
const joy = new Joystick(m.joysticks[0]), mem = a => m.mmu.read(a, 0), v = n => mem(sym(n));
const pcm = []; let acc = 0, sum = 0, cnt = 0, shot = 0, vbl = 0;
const frame = () => {
  for (let i = 0; i < 312 * 114; i++) {
    m.cycle();
    if (out) { sum += m.audio; cnt++; acc += 44100; if (acc >= 1778400) { acc -= 1778400; pcm.push(sum / cnt); sum = cnt = 0; } }
  }
  if (out && vbl++ % 2 === 0) fs.writeFileSync(`${out}/${String(shot++).padStart(5, '0')}.raw`, m.frame);
};
const press = k => { m.keyboard.pressKey(k); for (let i = 0; i < 6; i++) frame(); m.keyboard.releaseKey(k); for (let i = 0; i < 4; i++) frame(); };
const fail = t => { console.log('[FAIL] ' + t); process.exit(1); };
while (!(mem(0xD301) === 0xFE && v('FRAMECNT') > 6)) frame();
if (!fair) { press(42); if (!v('TRAINER')) fail('E does not switch the trainer on'); }
const zones = file.endsWith('.xex') ? 1 : 4, info = sym('adr.ZONE_INFO');
for (let z = 0; z < zones; z++) {
  press([31, 30, 26, 24][z]);
  let t = 0;
  while (!(v('ZONENUM') === z && v('TRAINACT'))) { frame(); if (++t > 1500) fail(`key ${z + 1}: no boss`); }
  const wait = t; t = 0;
  let hits = 0, shield = v('SHIELD'), lives = v('LIVES'), col = [99, 0], row = [255, 0], maxShots = 0, orange = 0, fired = 0;
  const flying = [0, 0, 0, 0], esh = (n, i) => mem(sym('adr.' + n) + i);
  const hp0 = [0, 1, 2, 3, 4].reduce((a, i) => a + mem(sym("adr.CARHP") + i), 0);
  if (!hp0) fail(`zone ${z}: boss without HP`);
  while (v('GAMESTATE') === 0) {
    const cars = sym('adr.CARHP'), car = [4, 3, 2, 1, 0].find(i => mem(cars + i)) ?? 0;
    const x = z ? (v('BOSSCOL') - 16) * 4 + mem(info + 51) * 4 : mem(sym('adr.CARSX') + car) + 10;
    const y = z ? v('BOSSROW') + 16 : 118;
    joy.direction = v('CX') > x + 3 ? 4 : v('CX') < x - 3 ? 8 : v('CY') > y + 3 ? 1 : v('CY') < y - 3 ? 2 : 0;
    joy.trigger = v('HEAT') < 70;
    frame(); t++;
    if (v('SHIELD') < shield || v('LIVES') < lives) hits++;
    shield = v('SHIELD'); lives = v('LIVES');
    if (z) { col = [Math.min(col[0], v('BOSSCOL') - 16), Math.max(col[1], v('BOSSCOL') - 16)]; row = [Math.min(row[0], v('BOSSROW')), Math.max(row[1], v('BOSSROW'))]; }
    maxShots = Math.max(maxShots, [0, 1, 2, 3].filter(i => mem(sym('adr.ESHACT') + i)).length);
    if (v('PCOREY')) orange++;
    // A new shot has to be first seen at the gun drawn on the boss.
    for (let i = 0; i < 4; i++) {
      const on = esh('ESHACT', i);
      if (on && !flying[i]) {
        const x = esh('ESHX', i), y = esh('ESHY', i);
        const guns = z ? [0, z === 2 ? 5 : 0].map(d => [(v('BOSSCOL') - 16) * 4 + mem(info + 55), v('BOSSROW') + mem(info + 56) + d])
          : [0, 2].map(c => [mem(sym('adr.CARSX') + c) + 18, 108]);
        if (!guns.some(([gx, gy]) => gx === x && gy === y)) fail(`zone ${z}: shot starts at ${x},${y}, guns at ${guns.join(' / ')}`);
        fired++;
      }
      flying[i] = on;
    }
    if (t > 6000) fail(`zone ${z}: boss still has ${v('BOSSHP')} HP`);
  }
  joy.trigger = false; joy.direction = 0;
  const over = v('GAMESTATE') === 1;
  console.log(`zone ${z}: boss after ${(wait / 50).toFixed(1)} s, ${hp0} HP, ${over ? 'WALKER LOST' : 'beaten'} in ${(t / 50).toFixed(1)} s, walker hit ${hits}x, ` +
    `lives ${v('LIVES')} shield ${v('SHIELD')}, ${fired} shots from the guns, up to ${maxShots} at once, orange blast ${orange} VBL${z ? `, columns ${col}, rows ${row}` : ''}`);
  for (let i = 0; i < 130; i++) frame();
  if (!over && v('TRAINACT')) fail('the wreck stays');
}
if (!fair) { press(42); if (v('TRAINER')) fail('E does not switch the trainer off'); }
if (out) { const a = new Int16Array(pcm.length); let dc = pcm[0]; pcm.forEach((s, i) => { dc += (s - dc) * .002; a[i] = Math.max(-32767, Math.min(32767, (s - dc) * 30000)); }); fs.writeFileSync(`${out}/audio.s16`, a); }
console.log('[PASS] trainer and boss keys');
