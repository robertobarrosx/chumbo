// Films the web build: node film.mjs <outDir> <WxH@dpr> <fragment> <seconds> <fps> [startAfterMs]
import { spawn, spawnSync } from 'node:child_process';
import { writeFileSync, mkdirSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
const [out, dim, frag, secs, fps, start = '0'] = process.argv.slice(2);
const [, W, H, D] = dim.match(/(\d+)x(\d+)@([\d.]+)/).map(Number);
mkdirSync(out, { recursive: true });
const port = 9800 + Math.floor(Math.random() * 500);
const proc = spawn('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', ['--headless=new', `--remote-debugging-port=${port}`,
  `--user-data-dir=${mkdtempSync(join(tmpdir(), 'chumbo-edge-'))}`, '--no-first-run', '--autoplay-policy=no-user-gesture-required', '--mute-audio',
  '--ignore-gpu-blocklist', '--use-angle=d3d11', 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let tabs;
for (let i = 0; i < 50 && !tabs; i++) { try { tabs = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); } catch { await sleep(200); } }
const ws = new WebSocket(tabs.find((t) => t.type === 'page').webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
let id = 0, ready; const wait = new Map(), logs = [], frames = [];
ws.onmessage = (m) => {
  const d = JSON.parse(m.data);
  if (d.id) { wait.get(d.id)?.(d.result ?? d.error); wait.delete(d.id); }
  if (d.method === 'Runtime.consoleAPICalled') { const t = d.params.args.map((a) => a.value ?? a.description).join(' '); logs.push(t); if (t.includes('CHUMBO READY')) ready(); }
  if (d.method === 'Runtime.exceptionThrown') logs.push('EXC ' + JSON.stringify(d.params.exceptionDetails.exception?.description ?? d.params.exceptionDetails).slice(0, 500));
  if (d.method === 'Page.screencastFrame') { frames.push([d.params.metadata.timestamp, d.params.data]); ws.send(JSON.stringify({ id: ++id, method: 'Page.screencastFrameAck', params: { sessionId: d.params.sessionId } })); }
};
const cmd = (method, params = {}) => new Promise((r) => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
await cmd('Runtime.enable'); await cmd('Page.enable');
await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: D, mobile: true });
const p = new Promise((r) => (ready = r));
await cmd('Page.navigate', { url: `http://127.0.0.1:${process.env.PORT ?? 8090}/#${frag}` });
const ok = await Promise.race([p.then(() => true), sleep(30000).then(() => false)]);
await sleep(+start);
await cmd('Page.startScreencast', { format: 'jpeg', quality: 88, maxWidth: Math.round(W * D), maxHeight: Math.round(H * D) });
await sleep(+secs * 1000);
await cmd('Page.stopScreencast');
const t0 = frames[0]?.[0] ?? 0; let n = 0, next = 0;
for (const [t, data] of frames) if (t - t0 >= next) { writeFileSync(join(out, `f${String(n++).padStart(4, '0')}.jpg`), Buffer.from(data, 'base64')); next = n / +fps; }
console.log(ok ? 'ready' : 'TIMEOUT', 'captured', frames.length, 'raw,', n, 'kept,', (frames.length / +secs).toFixed(1), 'fps');
console.log([...new Set(logs)].filter((l) => !l.includes('READY')).slice(0, 20).join('\n').slice(0, 3000));
ws.close(); proc.kill();
