// Opens the web build and checks that it never stops drawing.
// node pulse.mjs <WxH@dpr> <fragment> <seconds>   prints frames asked for in each half second, and every message.
import { edge, page, size, sleep } from './edge.mjs';
const [dim, frag, secs, shot] = process.argv.slice(2);
const b = await edge(size(dim));
await b.cmd('Log.enable'); await b.cmd('Inspector.enable');
await b.cmd('Page.addScriptToEvaluateOnNewDocument', { source: `
  window.__asked = 0; window.__ran = 0; const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (f) => { window.__asked++; return raf((t) => { window.__ran++; return f(t); }); };
  const get = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function (...a) { this.addEventListener?.('webglcontextlost', () => console.log('WEBGL CONTEXT LOST')); return get.apply(this, a); };` });
const ok = await b.open(page(frag, 8091), 30000);
let was = null; const row = [];
for (let i = 0; i <= secs * 2; i++) {
  const v = JSON.parse((await b.cmd('Runtime.evaluate', { expression: 'JSON.stringify([window.__asked, window.__ran])' })).result.value);
  if (was) row.push(v[1] - was[1]);
  was = v; await sleep(500);
}
const dead = row.slice(-4).every((n) => n === 0);
console.log(ok ? 'ready' : 'TIMEOUT', dead ? 'FROZEN' : 'alive', row.join(' '));
if (dead || !ok) {
  console.log(b.said(/^$/));
  if (shot) await b.shot(shot);
}
await b.close();
