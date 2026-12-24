// Films the web build: node film.mjs <outDir> <WxH@dpr> <fragment> <seconds> <fps> [startAfterMs]
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { edge, page, size, sleep } from './edge.mjs';
const [out, dim, frag, secs, fps, start = '0'] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const { W, H, D } = size(dim), frames = [];
const b = await edge({ W, H, D }, {
  on: (method, p, cmd) => { if (method === 'Page.screencastFrame') { frames.push([p.metadata.timestamp, p.data]); cmd('Page.screencastFrameAck', { sessionId: p.sessionId }); } },
});
const ok = await b.open(page(frag, 8090), 30000);
await sleep(+start);
await b.cmd('Page.startScreencast', { format: 'jpeg', quality: 88, maxWidth: Math.round(W * D), maxHeight: Math.round(H * D) });
await sleep(+secs * 1000);
await b.cmd('Page.stopScreencast');
const t0 = frames[0]?.[0] ?? 0; let n = 0, next = 0;
for (const [t, data] of frames) if (t - t0 >= next) { writeFileSync(join(out, `f${String(n++).padStart(4, '0')}.jpg`), Buffer.from(data, 'base64')); next = n / +fps; }
console.log(ok ? 'ready' : 'TIMEOUT', 'captured', frames.length, 'raw,', n, 'kept,', (frames.length / +secs).toFixed(1), 'fps');
console.log(b.said());
await b.close();
