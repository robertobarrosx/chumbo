// Sits down over and over, and checks that no table ever stands still:
// node many.mjs <outDir> <WxH@dpr> <times> <fragment>...
// Every sitting gets another seed. The candles always burn: two pictures a third
// of a second apart are only the same when the game has stopped.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { edge, page, size, sleep } from './edge.mjs';
const [out, dim, times, ...entries] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const b = await edge(size(dim)), took = [];
const look = async () => (await b.cmd('Page.captureScreenshot', { format: 'jpeg', quality: 40 })).data;
let still = 0, late = 0;
for (let i = 0; i < +times; i++) {
  const entry = entries[i % entries.length].replace('SEED', `seed${100 + i}`), from = Date.now();
  b.logs.length = 0;
  await b.cmd('Page.navigate', { url: 'about:blank' });
  if (!(await b.open(page(entry, 8090)))) { late++; console.log(i, entry, 'NOT READY', b.said()); continue; }
  took.push(Date.now() - from);
  await sleep(700 + (i % 5) * 250);
  let one = await look(), two = one;
  for (let k = 0; k < 4 && one === two; k++) { await sleep(330); two = await look(); }
  const said = b.said(/READY|inactive|resumed|createWorker|Web Worker|WavStream|flutter_soloud|Injecting/);
  if (one === two) {
    still++;
    writeFileSync(join(out, `still_${i}.jpg`), Buffer.from(two, 'base64'));
    console.log(i, entry, 'STANDS STILL', b.said(/^$/));
  } else if (said) console.log(i, entry, said);
}
took.sort((x, y) => x - y);
console.log(`${times} sittings: ${still} stood still, ${late} never got ready; ready in ${took[took.length >> 1]} ms, at most ${took.at(-1)} ms`);
await b.close();
