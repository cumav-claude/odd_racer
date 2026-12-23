#!/usr/bin/env python3
"""Turns build/web into build/page: the same game, but gzipped in pieces that small web hosts accept.
Run after exporting the Web preset."""
import gzip, json, os, re, shutil
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build")
W, P = f"{R}/web", f"{R}/page"
shutil.rmtree(P, ignore_errors=True); os.makedirs(P)
parts = {}
for f in ("index.wasm", "index.pck"):
    z = gzip.compress(open(f"{W}/{f}", "rb").read(), 9); parts[f] = []
    for i in range(0, len(z), 12 << 20):
        n = f"{f.split('.')[1]}{i >> 20}.bin"; open(f"{P}/{n}", "wb").write(z[i:i+(12 << 20)]); parts[f].append(n)
    print(f, len(z) >> 20, "MB", parts[f])
for f in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"): shutil.copy(f"{W}/{f}", P)
shutil.copy(f"{R}/../crew_items/icons/driver_monkey.png", f"{P}/monkey.png")
src = open(f"{W}/index.html").read()
cfg = re.search(r"const GODOT_CONFIG = (\{.*?\});", src).group(1)
sizes = sum(os.path.getsize(f"{P}/{n}") for l in parts.values() for n in l)
html = '''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>Odd Racer</title>
<meta name="claude:search" content="Odd Racer is a playable 3D cartoon kart racing game made in Godot. Pick a selfie bird, a crying monkey or a boxing banana, drift, throw silly items and race five computer rivals with keyboard, gamepad or thumbs on a phone on four tracks: a sock meadow, a burping volcano, an icy peak and a midnight carnival. Bright flat colours with thick ink outlines, in the style of a party kart racer.">
<meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
<style>
html,body{margin:0;height:100%;background:#ffcf4d;overflow:hidden;position:fixed;inset:0;overscroll-behavior:none;touch-action:none;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent;color:#2b1d45;font:700 20px/1.4 system-ui,sans-serif}
canvas{display:block;outline:none}
#load{position:fixed;inset:0;display:grid;place-content:center;justify-items:center;gap:18px;background:#ffcf4d;text-align:center;padding:24px}
#load img{width:min(220px,45vmin)}
#bar{width:min(420px,80vw);height:26px;border:5px solid #2b1d45;border-radius:20px;background:#fff6df;overflow:hidden}
#bar i{display:block;height:100%;width:0;background:#e8394a}
@media(prefers-reduced-motion:no-preference){#load img{animation:b 1s ease-in-out infinite alternate}@keyframes b{to{transform:translateY(-10px) rotate(4deg)}}}
</style></head><body>
<canvas id="canvas" tabindex="0">This game needs a browser with canvas support.</canvas>
<div id="load"><img src="monkey.png" alt="Sad Monkey in a beanie"><div id="msg">Lacing up the sneakers...</div><div id="bar"><i></i></div></div>
<script src="index.js"></script>
<script>
{
const PARTS = @PARTS, TOTAL = @TOTAL, CONFIG = @CONFIG;
const msg = document.getElementById('msg'), fill = document.querySelector('#bar i'), load = document.getElementById('load');
let got = 0;
const real = window.fetch.bind(window);
// The engine asks for index.wasm and index.pck: hand it the unpacked pieces.
async function unpack(name) {
  const bufs = await Promise.all(PARTS[name].map(async n => {
    const r = await real(n); if (!r.ok) throw new Error(n + ': ' + r.status);
    const rd = r.body.getReader(), out = [];
    for (;;) { const {done, value} = await rd.read(); if (done) break; out.push(value); got += value.length; fill.style.width = Math.min(100, got / TOTAL * 100) + '%'; }
    return new Blob(out);
  }));
  const s = new Blob(bufs).stream().pipeThrough(new DecompressionStream('gzip'));
  return new Response(s, {headers: {'Content-Type': name.endsWith('wasm') ? 'application/wasm' : 'application/octet-stream'}});
}
window.fetch = (u, o) => { const n = String(u.url || u).split('/').pop(); return PARTS[n] ? unpack(n) : real(u, o); };
const missing = Engine.getMissingFeatures({threads: false});
const fail = e => { console.error(e); msg.textContent = 'The game could not start: ' + (e.message || e); };
if (missing.length) fail('this browser lacks ' + missing.join(', '));
else new Engine(CONFIG).startGame({}).then(() => { load.remove(); document.getElementById('canvas').focus(); }, fail);
}
</script></body></html>
'''
for k, v in (("@PARTS", json.dumps(parts)), ("@TOTAL", str(sizes)), ("@CONFIG", cfg)): html = html.replace(k, v)
open(f"{P}/index.html", "w").write(html)
