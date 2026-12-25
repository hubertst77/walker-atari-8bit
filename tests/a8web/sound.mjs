/* Start every sound effect alone on the A8 Web core and store what POKEY plays.
 * Usage: node sound.mjs FILE.atr LISTING OUT.s16   (44100 Hz mono, one effect every 0.8 s) */
import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const { Atari, AtrImage } = await import(pathToFileURL(path.join(process.cwd(), 'node_modules/@sfotty-pie/a8/dist/index.js')));
const [file, listing, out] = process.argv.slice(2), text = fs.readFileSync(listing, 'latin1'), rd = f => new Uint8Array(fs.readFileSync(f));
const sym = n => { const m = text.match(new RegExp(`^[ \\t]*\\d+\\s*= ([0-9A-F]{4})\\s+${n.replace('.', '\\.')}\\s*=`, 'mi')); if (!m) throw Error(n); return parseInt(m[1], 16); };
const m = new Atari({ xl: true, tvSystem: 'pal', os: rd('os.rom') }); m.insertDisk(new AtrImage(rd(file)));
const mem = a => m.mmu.read(a, 0), put = (a, v) => m.mmu.write(a, v, 0), pcm = [];
let acc = 0, sum = 0, cnt = 0, rec = false;
const frame = () => { for (let i = 0; i < 312 * 114; i++) { m.cycle(); sum += m.audio; cnt++; acc += 44100; if (acc >= 1778400) { acc -= 1778400; if (rec) pcm.push(sum / cnt); sum = cnt = 0; } } };
while (!(mem(0xD301) === 0xFE && mem(sym('FRAMECNT')) > 6)) frame();
put(sym('GAMESTATE'), 3);                      // a frozen, silent game
for (let i = 0; i < 60; i++) frame();
rec = true;
for (let cue = 0; cue < 13; cue++) {
  const c = mem(sym('adr.SFX_CHAN') + cue);
  for (const [to, from] of [['chAudf', 'SFX_AUDF'], ['chStep', 'SFX_STEP_D'], ['chDist', 'SFX_DIST'], ['chVol', 'SFX_VOL'], ['chDecay', 'SFX_DECAY'], ['chFrames', 'SFX_FRAMES']])
    put(sym('adr.' + to) + c, mem(sym('adr.' + from) + cue));
  for (let i = 0; i < 40; i++) frame();
}
const a = new Int16Array(pcm.length); let dc = pcm[0];
pcm.forEach((s, i) => { dc += (s - dc) * .002; a[i] = Math.max(-32767, Math.min(32767, (s - dc) * 30000)); });
fs.writeFileSync(out, a);
