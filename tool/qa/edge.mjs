// One headless Edge with a profile of its own, thrown away at the end, driven over its debugging port.
// It is nobody's: left to itself, a new profile signs in with the account of Windows, and brings
// the extensions and whatever else its owner keeps there.
import { spawn } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** "375x834@2" */
export const size = (dim) => { const [, W, H, D] = dim.match(/(\d+)x(\d+)@([\d.]+)/).map(Number); return { W, H, D }; };
export const page = (fragment, port) => `http://127.0.0.1:${process.env.PORT ?? port}/#${fragment}`;

/** [on] hears every event of the browser. */
export async function edge({ W, H, D }, { on } = {}) {
  const port = 9300 + Math.floor(Math.random() * 1000), profile = mkdtempSync(join(tmpdir(), 'chumbo-edge-'));
  const proc = spawn('C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', ['--headless=new', `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`,
    '--inprivate', '--allow-browser-signin=false', '--disable-sync', '--disable-extensions', '--disable-background-networking', '--disable-component-update',
    '--no-first-run', '--no-default-browser-check', '--autoplay-policy=no-user-gesture-required', '--mute-audio', '--ignore-gpu-blocklist', '--use-angle=d3d11',
    // A page that Edge takes for hidden gets no frames, and looks like a frozen game.
    '--disable-backgrounding-occluded-windows', '--disable-renderer-backgrounding', '--disable-background-timer-throttling', 'about:blank'], { stdio: 'ignore' });
  const gone = new Promise((r) => proc.once('exit', r));
  let tabs;
  for (let i = 0; i < 50 && !tabs; i++) { try { tabs = await (await fetch(`http://127.0.0.1:${port}/json`)).json(); } catch { await sleep(200); } }
  const ws = new WebSocket(tabs.find((t) => t.type === 'page').webSocketDebuggerUrl);
  await new Promise((r) => (ws.onopen = r));
  let id = 0, ready;
  const wait = new Map(), logs = [];
  const cmd = (method, params = {}) => new Promise((r) => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
  ws.onmessage = (m) => {
    const d = JSON.parse(m.data);
    if (d.id) { wait.get(d.id)?.(d.result ?? d.error); wait.delete(d.id); return; }
    if (d.method === 'Runtime.consoleAPICalled') {
      const t = d.params.args.map((a) => a.value ?? a.description).join(' ');
      logs.push(t);
      if (t.includes('CHUMBO READY')) ready?.();
    }
    if (d.method === 'Runtime.exceptionThrown') logs.push('EXC ' + JSON.stringify(d.params.exceptionDetails.exception?.description ?? d.params.exceptionDetails).slice(0, 900));
    if (d.method === 'Log.entryAdded') logs.push('LOG ' + d.params.entry.text);
    if (d.method === 'Inspector.targetCrashed') logs.push('CRASHED');
    on?.(d.method, d.params, cmd);
  };
  await cmd('Runtime.enable'); await cmd('Page.enable');
  await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: D, mobile: true });
  await cmd('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
  // A window that loses the focus gets no frames, and the match seems to hang.
  await cmd('Emulation.setFocusEmulationEnabled', { enabled: true });
  return {
    cmd, logs,
    /** Goes to [url]; true once the game says it is ready, false after [patience] ms. */
    async open(url, patience = 25000) {
      const up = new Promise((r) => (ready = () => r(true)));
      await cmd('Page.navigate', { url });
      return Promise.race([up, sleep(patience).then(() => false)]);
    },
    async shot(file) { writeFileSync(file, Buffer.from((await cmd('Page.captureScreenshot', { format: 'png' })).data, 'base64')); },
    /** What the page had to say, once each. */
    said: (skip = /READY/) => [...new Set(logs)].filter((l) => !skip.test(l)).slice(0, 25).join('\n').slice(0, 4000),
    /** Closes the browser and deletes the profile it was given. */
    async close() {
      cmd('Browser.close');
      if (!(await Promise.race([gone.then(() => true), sleep(3000).then(() => false)]))) { proc.kill(); await gone; }
      ws.close();
      try { rmSync(profile, { recursive: true, force: true, maxRetries: 20, retryDelay: 150 }); } catch (e) { console.log('profile left behind:', profile, e.code); }
    },
  };
}
