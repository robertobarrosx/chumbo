// Opens the web build and checks that it never stops drawing.
// node pulse.mjs <WxH@dpr> <fragment> <seconds>   prints frames asked for in each half second, and every message.
import { spawn } from 'node:child_process';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
const [dim, frag, secs, shot] = process.argv.slice(2);
const [, W, H, D] = dim.match(/(\d+)x(\d+)@([\d.]+)/).map(Number);
const port = 9300 + Math.floor(Math.random() * 600);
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
  if (d.method === 'Runtime.exceptionThrown') logs.push('EXC ' + JSON.stringify(d.params.exceptionDetails).slice(0, 900));
  if (d.method === 'Log.entryAdded') logs.push('LOG ' + d.params.entry.text);
  if (d.method === 'Inspector.targetCrashed') logs.push('CRASHED');
};
const cmd = (method, params = {}) => new Promise((r) => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
await cmd('Runtime.enable'); await cmd('Page.enable'); await cmd('Log.enable'); await cmd('Inspector.enable');
await cmd('Page.addScriptToEvaluateOnNewDocument', { source: `
  window.__asked = 0; window.__ran = 0; const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (f) => { window.__asked++; return raf((t) => { window.__ran++; return f(t); }); };
  const get = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function (...a) { this.addEventListener?.('webglcontextlost', () => console.log('WEBGL CONTEXT LOST')); return get.apply(this, a); };` });
await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: D, mobile: true });
const up = new Promise((r) => (ready = r));
await cmd('Page.navigate', { url: `http://127.0.0.1:${process.env.PORT ?? 8091}/#${frag}` });
const ok = await Promise.race([up.then(() => true), sleep(30000).then(() => false)]);
let was = null; const row = [];
for (let i = 0; i <= secs * 2; i++) {
  const v = JSON.parse((await cmd('Runtime.evaluate', { expression: 'JSON.stringify([window.__asked, window.__ran])' })).result.value);
  if (was) row.push(v[1] - was[1]);
  was = v; await sleep(500);
}
const dead = row.slice(-4).every((n) => n === 0);
console.log(ok ? 'ready' : 'TIMEOUT', dead ? 'FROZEN' : 'alive', row.join(' '));
if (dead || !ok) {
  console.log([...new Set(logs)].slice(0, 30).join('\n'));
  if (shot) { const s = await cmd('Page.captureScreenshot', { format: 'png' }); writeFileSync(shot, Buffer.from(s.data, 'base64')); }
}
ws.close(); proc.kill();
