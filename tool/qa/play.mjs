// Plays the web build with real multitouch in headless Edge.
// node play.mjs <outDir> <WxH@dpr> <fragment> "<step>; <step>; ..."
// Steps, in table coordinates (1000 x 2222): "w 500" wait, "t x y" tap, "h x y ms" hold,
// "d id x y" finger down, "m id x y" move, "u id" finger up, "s name" screenshot,
// "r name" films into the folder of that name until "x" (or another "r").
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { edge, page, size, sleep } from './edge.mjs';
const [out, dim, frag, script] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const film = [];
const { W, H, D } = size(dim), b = await edge({ W, H, D }, {
  on: (method, p, cmd) => { if (method === 'Page.screencastFrame') { film.push([p.metadata.timestamp, p.data]); cmd('Page.screencastFrameAck', { sessionId: p.sessionId }); } },
});
let reel;
const roll = async (name) => {
  if (reel) {
    await b.cmd('Page.stopScreencast');
    const dir = join(out, reel), t0 = film[0]?.[0] ?? 0;
    mkdirSync(dir, { recursive: true });
    // The name of each frame is its time, in milliseconds.
    for (const [t, data] of film) writeFileSync(join(dir, `${String(Math.round((t - t0) * 1000)).padStart(6, '0')}.jpg`), Buffer.from(data, 'base64'));
    console.log('filmed', reel, film.length);
  }
  reel = name;
  film.length = 0;
  if (name) await b.cmd('Page.startScreencast', { format: 'jpeg', quality: 88, maxWidth: Math.round(W * D), maxHeight: Math.round(H * D) });
};
console.log(await b.open(page(frag, 8091)) ? 'ready' : 'TIMEOUT');
const k = Math.min(W / 1000, H / 2222), at = (x, y) => ({ x: (x - 500) * k + W / 2, y: (y - 1111) * k + H / 2 });
const fingers = new Map();
// One pointer event per finger. The touch protocol of the browser lets go of all fingers at once.
const send = (type, i, p) => b.cmd('Runtime.evaluate', { expression: `document.querySelector('flutter-view').dispatchEvent(new PointerEvent('pointer${type}', { pointerId: ${20 + +i}, pointerType: 'touch',
  clientX: ${p.x}, clientY: ${p.y}, bubbles: true, cancelable: true, composed: true, button: ${type === 'move' ? -1 : 0}, buttons: ${type === 'up' ? 0 : 1}, pressure: .5, width: 20, height: 20 }))` });
const down = async (i, x, y) => { if (Number.isNaN(+i)) throw Error('finger ids are numbers: ' + i); fingers.set(i, at(+x, +y)); await send('down', i, fingers.get(i)); };
const lift = async (i) => { const p = fingers.get(i); fingers.delete(i); await send('up', i, p); };
try {
  for (const step of script.split(';').map((s) => s.trim()).filter(Boolean)) {
    const [op, ...a] = step.split(/\s+/);
    if (op === 'w') await sleep(+a[0]);
    if (op === 't') { await down('9', a[0], a[1]); await sleep(60); await lift('9'); }
    if (op === 'h') { await down('9', a[0], a[1]); await sleep(+a[2]); await lift('9'); }
    if (op === 'd') await down(a[0], a[1], a[2]);
    if (op === 'm') { fingers.set(a[0], at(+a[1], +a[2])); await send('move', a[0], fingers.get(a[0])); }
    if (op === 'u') await lift(a[0]);
    if (op === 's') { await b.shot(join(out, a[0] + '.png')); console.log('shot', a[0]); }
    if (op === 'r') await roll(a[0]);
    if (op === 'x') await roll();
  }
  await roll();
} finally {
  console.log(b.said(/READY|menu|logo|DDC|Injecting/));
  await b.close();
}
