// Records what would come out of the speaker while the web build plays by itself.
// node listen.mjs <out.wav> <fragment> <seconds>   needs ffmpeg; the fragment is usually demo-<mode>.
import { spawnSync } from 'node:child_process';
import { rmSync, writeFileSync } from 'node:fs';
import { edge, page, size, sleep } from './edge.mjs';
const [out, frag, secs] = process.argv.slice(2);
const b = await edge(size('250x556@1'));
await b.cmd('Page.addScriptToEvaluateOnNewDocument', { source: `
  const plug = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (to, ...a) {
    if (to instanceof AudioDestinationNode && !window.__tape) {
      const jack = new MediaStreamAudioDestinationNode(to.context);
      window.__tape = new MediaRecorder(jack.stream, { mimeType: 'audio/webm;codecs=opus', audioBitsPerSecond: 256000 });
      window.__reel = [];
      __tape.ondataavailable = (e) => __reel.push(e.data);
      plug.call(this, jack);
    }
    return plug.call(this, to, ...a);
  };` });
const ok = await b.open(page(frag, 8091), 40000);
await b.cmd('Runtime.evaluate', { expression: 'window.__tape?.start(1000)' });
await sleep(+secs * 1000);
const tape = (await b.cmd('Runtime.evaluate', { awaitPromise: true, returnByValue: true, expression: `new Promise((r) => {
  if (!window.__tape) return r('');
  __tape.onstop = () => { const f = new FileReader(); f.onload = () => r(f.result.split(',')[1]); f.readAsDataURL(new Blob(__reel)); };
  __tape.stop();
})` })).result.value;
console.log(ok ? 'ready' : 'TIMEOUT', tape ? `${(tape.length * .75 / 1e6).toFixed(1)} MB recorded` : 'NO SOUND');
console.log(b.said());
await b.close();
if (tape) {
  const raw = `${out}.webm`;
  writeFileSync(raw, Buffer.from(tape, 'base64'));
  const r = spawnSync('ffmpeg', ['-v', 'error', '-y', '-i', raw, '-ar', '44100', '-ac', '2', out]);
  if (r.status) console.log(String(r.stderr)); else rmSync(raw);
}
