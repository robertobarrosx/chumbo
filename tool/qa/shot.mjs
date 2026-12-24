// Drives the web build in headless Edge: node shot.mjs <outDir> <WxH@dpr> <name=fragment[:waitMs]>...
import { spawn } from 'node:child_process';
import { writeFileSync, mkdirSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
const [out, dim, ...jobs] = process.argv.slice(2);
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
let id = 0; const wait = new Map(); const logs = []; let ready;
ws.onmessage = (m) => {
  const d = JSON.parse(m.data);
  if (d.id) { wait.get(d.id)?.(d.result ?? d.error); wait.delete(d.id); }
  if (d.method === 'Runtime.consoleAPICalled') {
    const t = d.params.args.map((a) => a.value ?? a.description).join(' '); logs.push(t);
    if (t.includes('CHUMBO READY')) ready?.();
  }
  if (d.method === 'Runtime.exceptionThrown') logs.push('EXC ' + JSON.stringify(d.params.exceptionDetails).slice(0, 600));
};
const cmd = (method, params = {}) => new Promise((r) => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
await cmd('Runtime.enable'); await cmd('Page.enable');
await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: D, mobile: true });
await cmd('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
for (const j of jobs) {
  const [name, rest = ''] = j.split('='); const [frag, ms = '700'] = rest.split(':');
  const p = new Promise((r) => (ready = r));
  await cmd('Page.navigate', { url: 'about:blank' });
  await cmd('Page.navigate', { url: `http://127.0.0.1:${process.env.PORT ?? 8090}/#${frag}` });
  const ok = await Promise.race([p.then(() => true), sleep(25000).then(() => false)]);
  await sleep(+ms);
  const s = await cmd('Page.captureScreenshot', { format: 'png' });
  writeFileSync(join(out, name + '.png'), Buffer.from(s.data, 'base64'));
  console.log(name, ok ? 'ready' : 'TIMEOUT');
}
console.log([...new Set(logs)].filter((l) => !l.includes('READY')).slice(0, 25).join('\n'));
ws.close(); proc.kill();
