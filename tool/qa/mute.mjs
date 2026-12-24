// Opens the web build while the sound does not answer, then lets it come.
// node mute.mjs <outDir> <WxH@dpr> <fragment> [heldMs]   the game has to open all the same, and be heard later.
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { edge, page, size, sleep } from './edge.mjs';
const [out, dim, frag, held = '9000'] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
let waiting = [], letting = false;
const b = await edge(size(dim), {
  on: (method, p, cmd) => {
    if (method !== 'Fetch.requestPaused') return;
    letting ? cmd('Fetch.continueRequest', { requestId: p.requestId }) : waiting.push(p.requestId);
  },
});
await b.cmd('Fetch.enable', { patterns: [{ urlPattern: '*.ogg*' }] });
// Listens to whatever goes out to the speakers.
await b.cmd('Page.addScriptToEvaluateOnNewDocument', { source: `
  const plug = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (to, ...a) {
    if (to instanceof AudioDestinationNode) { const ear = window.__ear ??= new AnalyserNode(to.context, { fftSize: 8192 }); plug.call(this, ear); }
    return plug.call(this, to, ...a);
  };` });
const loud = async () => (await b.cmd('Runtime.evaluate', { expression: `(() => { if (!window.__ear) return -1; const v = new Float32Array(8192); __ear.getFloatTimeDomainData(v); return Math.sqrt(v.reduce((a, x) => a + x * x, 0) / v.length); })()` })).result.value;
const t0 = Date.now(), ok = await b.open(page(frag, 8091), +held);
console.log(ok ? `opened in ${Date.now() - t0} ms with ${waiting.length} sounds held` : `STILL CLOSED after ${held} ms`);
await sleep(Math.max(0, +held - (Date.now() - t0)));
await b.shot(join(out, 'mute_held.png'));
console.log('loudness while held', (await loud()).toFixed(5));
letting = true;
for (const requestId of waiting) b.cmd('Fetch.continueRequest', { requestId });
const heard = [];
for (let i = 0; i < 12; i++) { await sleep(500); heard.push((await loud()).toFixed(4)); }
console.log('and after they came, every half second:', heard.join(' '));
await b.shot(join(out, 'mute_after.png'));
console.log(b.said());
await b.close();
