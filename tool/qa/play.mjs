// Plays the web build with real multitouch in headless Edge.
// node play.mjs <outDir> <WxH@dpr> <fragment> "<step>; <step>; ..."
// Steps, in table coordinates (1000 x 2222): "w 500" wait, "t x y" tap, "h x y ms" hold,
// "d id x y" finger down, "m id x y" move, "u id" finger up, "s name" screenshot.
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
const [out, dim, frag, script] = process.argv.slice(2);
const [, W, H, D] = dim.match(/(\d+)x(\d+)@([\d.]+)/).map(Number);
mkdirSync(out, { recursive: true });
const port = 9300 + Math.floor(Math.random() * 500);
const edge = 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const proc = spawn(edge, ['--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${mkdtempSync(join(tmpdir(), 'chumbo-edge-'))}`,
  '--no-first-run', '--autoplay-policy=no-user-gesture-required', '--mute-audio', '--ignore-gpu-blocklist', '--use-angle=d3d11', 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let tabs;
for (let i = 0; i < 50 && !tabs; i++) { try { tabs = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); } catch { await sleep(200); } }
const ws = new WebSocket(tabs.find((t) => t.type === 'page').webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0, ready; const wait = new Map(), logs = [];
ws.onmessage = (m) => {
  const d = JSON.parse(m.data);
  if (d.id) { wait.get(d.id)?.(d.result ?? d.error); wait.delete(d.id); }
  if (d.method === 'Runtime.consoleAPICalled') { const t = d.params.args.map((a) => a.value ?? a.description).join(' '); logs.push(t); if (t.includes('CHUMBO READY')) ready?.(); }
  if (d.method === 'Runtime.exceptionThrown') logs.push('EXC ' + JSON.stringify(d.params.exceptionDetails).slice(0, 600));
};
const cmd = (method, params = {}) => new Promise((r) => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
await cmd('Runtime.enable'); await cmd('Page.enable');
await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: D, mobile: true });
await cmd('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
const up = new Promise((r) => (ready = r));
await cmd('Page.navigate', { url: `http://127.0.0.1:${process.env.PORT ?? 8091}/#${frag}` });
const ok = await Promise.race([up.then(() => true), sleep(25000).then(() => false)]);
console.log(ok ? 'ready' : 'TIMEOUT');
const k = Math.min(W / 1000, H / 2222), at = (x, y) => ({ x: (x - 500) * k + W / 2, y: (y - 1111) * k + H / 2 });
const fingers = new Map();
// One pointer event per finger. The touch protocol of the browser lets go of all fingers at once.
const send = (type, i, p) => cmd('Runtime.evaluate', { expression: `document.querySelector('flutter-view').dispatchEvent(new PointerEvent('pointer${type}', { pointerId: ${20 + +i}, pointerType: 'touch',
  clientX: ${p.x}, clientY: ${p.y}, bubbles: true, cancelable: true, composed: true, button: ${type === 'move' ? -1 : 0}, buttons: ${type === 'up' ? 0 : 1}, pressure: .5, width: 20, height: 20 }))` });
const down = async (i, x, y) => { if (Number.isNaN(+i)) throw Error('finger ids are numbers: ' + i); fingers.set(i, at(+x, +y)); await send('down', i, fingers.get(i)); };
const lift = async (i) => { const p = fingers.get(i); fingers.delete(i); await send('up', i, p); };
for (const step of script.split(';').map((s) => s.trim()).filter(Boolean)) {
  const [op, ...a] = step.split(/\s+/);
  if (op === 'w') await sleep(+a[0]);
  if (op === 't') { await down('9', a[0], a[1]); await sleep(60); await lift('9'); }
  if (op === 'h') { await down('9', a[0], a[1]); await sleep(+a[2]); await lift('9'); }
  if (op === 'd') await down(a[0], a[1], a[2]);
  if (op === 'm') { fingers.set(a[0], at(+a[1], +a[2])); await send('move', a[0], fingers.get(a[0])); }
  if (op === 'u') await lift(a[0]);
  if (op === 's') { const s = await cmd('Page.captureScreenshot', { format: 'png' }); writeFileSync(join(out, a[0] + '.png'), Buffer.from(s.data, 'base64')); console.log('shot', a[0]); }
}
console.log([...new Set(logs)].filter((l) => !/READY|menu|logo|DDC|Injecting/.test(l)).slice(0, 20).join('\n'));
ws.close(); proc.kill();
