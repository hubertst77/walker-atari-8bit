/* Take the disk out while a zone is loading, put it back after some seconds.
 * Usage: node eject.mjs FILE.atr LISTING (see check.mjs for the working directory) */
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const rd = f => new Uint8Array(fs.readFileSync(f)), [atr, listing] = process.argv.slice(2);
const text = fs.readFileSync(listing, 'latin1');
const sym = n => parseInt(text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n}\\s*=`, 'm'))[1], 16);
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') });
const disk = new AtrImage(rd(atr));
m.insertDisk(disk);
const mem = a => m.mmu.read(a, 0), frames = n => { for (let i = 0; i < n * 312 * 114; i++) m.cycle(); };
let f = 0;
while (!(mem(0xD301) === 0xFE && mem(sym('FRAMECNT')) > 6)) { frames(5); if (++f > 400) throw Error('no start'); }
m.mmu.write(sym('GAMESTATE'), 2, 0);
frames(20);
m.keyboard.pressKey(12); frames(6); m.keyboard.releaseKey(12);
m.ejectDisk();
frames(400);
if (mem(sym('GAMESTATE')) !== 2) throw Error('the game went on without the disk');
m.insertDisk(disk);
let t = 0;
while (mem(sym('GAMESTATE')) !== 0) { frames(10); t += 10; if (t > 3000) throw Error('loading did not resume'); }
const zone = new Uint8Array(fs.readFileSync(path.join(path.dirname(listing), '../assets_bin/campaign.bin'))).slice(53 * 256);
for (let i = 0; i < 5104; i++) if (mem(sym('adr.BG_BERLIN_DATA') + i) !== zone[3 * 256 + i]) throw Error('art differs at ' + i);
console.log(`[PASS] disk taken out for 8 s while loading; zone ${mem(sym('ZONENUM'))} intact ${(t / 50).toFixed(1)} s after its return`);
