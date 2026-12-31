// Plays the web build with real multitouch in headless Edge.
// node play.mjs <outDir> <WxH@dpr> <fragment> "<step>; <step>; ..."
// Steps, in table coordinates (1000 x 2222): "w 500" wait, "t x y" tap, "h x y ms" hold,
// "d id x y" finger down, "m id x y" move, "u id" finger up, "k text" types it, "s name" screenshot,
// "r name" films into the folder of that name until "x" (or another "r").
import { mkdirSync } from 'node:fs';
import { edge, page, size } from './edge.mjs';
import { hands } from './hands.mjs';
const [out, dim, frag, script] = process.argv.slice(2);
mkdirSync(out, { recursive: true });
const s = size(dim), b = await edge(s, { on: (...event) => h?.heard(...event) });
var h = hands(b, s, out);
console.log(await b.open(page(frag, 8091)) ? 'ready' : 'TIMEOUT');
try {
  await h.run(script);
  await h.roll();
} finally {
  console.log(b.said(/READY|menu|logo|DDC|Injecting/));
  await b.close();
}
