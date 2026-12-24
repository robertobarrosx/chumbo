// Drives the web build in headless Edge: node shot.mjs <outDir> <WxH@dpr> <name=fragment[:waitMs]>...
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { edge, page, size, sleep } from './edge.mjs';
const [out, dim, ...jobs] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const b = await edge(size(dim));
for (const j of jobs) {
  const [name, rest = ''] = j.split('='), [frag, ms = '700'] = rest.split(':');
  await b.cmd('Page.navigate', { url: 'about:blank' });
  const ok = await b.open(page(frag, 8090));
  await sleep(+ms);
  await b.shot(join(out, name + '.png'));
  console.log(name, ok ? 'ready' : 'TIMEOUT');
}
console.log(b.said());
await b.close();
