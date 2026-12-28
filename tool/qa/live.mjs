// Keeps one game open and plays it a few steps at a time, the way people do: look, think, touch.
// PORT=8096 node live.mjs <outDir> <WxH@dpr> <fragment> [door]      stays until "close"
// curl -s localhost:9700 -d "t 500 1622; w 2000; s modos"           the steps of play.mjs
// curl -s localhost:9700 -d reload                                  as if the game was killed and opened again: the ledger stays
// curl -s localhost:9700 -d close
// It answers with the second of each photo and with what the page had to say since the last time.
import { createServer } from 'node:http';
import { mkdirSync } from 'node:fs';
import { edge, page, size } from './edge.mjs';
import { hands } from './hands.mjs';
const [out, dim, frag = '', door = '9700'] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const s = size(dim), b = await edge(s, { on: (...event) => h?.heard(...event) });
var h = hands(b, s, out);
const url = page(frag, 8096);
console.log(await b.open(url) ? 'ready' : 'TIMEOUT');
let start = Date.now(), told = b.logs.length;
const server = createServer((req, res) => {
  let body = '';
  req.on('data', (d) => (body += d)).on('end', async () => {
    const said = [], now = () => ((Date.now() - start) / 1000).toFixed(1) + ' s';
    try {
      if (body.trim() === 'reload') {
        // Going to the same address again does not load anything.
        await b.cmd('Page.navigate', { url: 'about:blank' });
        said.push(await b.open(url) ? 'ready' : 'TIMEOUT');
        start = Date.now();
      } else if (body.trim() === 'close') {
        res.end('closed\n');
        await b.close();
        process.exit();
      } else {
        await h.run(body, (name) => said.push(`${name} at ${now()}`));
      }
    } catch (e) { said.push('ERROR ' + e.message); }
    said.push(...new Set(b.logs.slice(told).filter((l) => !/READY|menu|logo|Injecting|SoLoud|soloud|WebWorker|Web Worker|createWorker|WavStream/.test(l))), `now ${now()}`);
    told = b.logs.length;
    res.end(said.join('\n').slice(0, 4000) + '\n');
  });
}).listen(+door, '127.0.0.1', () => console.log(`door ${door}`));
server.requestTimeout = 0;
