"""Turn Godot's web export (index.html + .js + .wasm + .pck + worklets + images) into ONE
standalone HTML file that opens straight from disk (double-click) in a modern browser.

The engine (.wasm) and game data (.pck) are gzip-compressed and embedded as base64; a small
script serves them to the engine in place of network requests and decompresses them in the
browser. Usage:  python3 make_single_html.py <export/web folder> <output.html>
"""
import base64, gzip, re, sys
from pathlib import Path

src = Path(sys.argv[1])
out = Path(sys.argv[2])
TOOLS = Path(__file__).resolve().parent
settings_path = TOOLS.parent / "settings.json"          # the game's settings (external JSON)
tuner_html = (TOOLS / "tuner.html").read_text(encoding="utf-8")
html = (src / "index.html").read_text(encoding="utf-8")
engine_js = (src / "index.js").read_text(encoding="utf-8")


def b64(data: bytes) -> str:
    return base64.b64encode(data).decode("ascii")


def gz_b64(name: str) -> str:
    return b64(gzip.compress((src / name).read_bytes(), compresslevel=9))


def data_uri(name: str, mime: str) -> str:
    return f"data:{mime};base64," + b64((src / name).read_bytes())


blobs = {
    "index.wasm": ("application/wasm", gz_b64("index.wasm")),
    "index.pck": ("application/octet-stream", gz_b64("index.pck")),
}
worklets = {}
for name in ("index.audio.worklet.js", "index.audio.position.worklet.js"):
    if (src / name).exists():
        worklets[name] = (src / name).read_text(encoding="utf-8")

prelude = """
<script>
// ---- Standalone loader: serve the embedded engine and game data instead of fetching files ----
(function () {
  const EMBED = %s;
  const WORKLETS = %s;
  function bytes(b64) {
    const bin = atob(b64);
    const arr = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) arr[i] = bin.charCodeAt(i);
    return arr;
  }
  function match(url) {
    const u = String(url && url.url ? url.url : url).split('?')[0];
    for (const name in EMBED) { if (u.endsWith(name)) return name; }
    return null;
  }
  const realFetch = window.fetch.bind(window);
  window.fetch = function (url, init) {
    const name = match(url);
    if (!name) return realFetch(url, init);
    const [mime, data] = EMBED[name];
    const stream = new Blob([bytes(data)]).stream().pipeThrough(new DecompressionStream('gzip'));
    return Promise.resolve(new Response(stream, { status: 200, headers: { 'Content-Type': mime } }));
  };
  const workletUrls = {};
  for (const name in WORKLETS) {
    workletUrls[name] = URL.createObjectURL(new Blob([WORKLETS[name]], { type: 'text/javascript' }));
  }
  if (window.AudioWorklet && AudioWorklet.prototype.addModule) {
    const realAdd = AudioWorklet.prototype.addModule;
    AudioWorklet.prototype.addModule = function (url, opts) {
      const u = String(url);
      for (const name in workletUrls) { if (u.endsWith(name)) return realAdd.call(this, workletUrls[name], opts); }
      return realAdd.call(this, url, opts);
    };
  }
})();
</script>
""" % (
    "{" + ",".join(f'"{k}":["{m}","{d}"]' for k, (m, d) in blobs.items()) + "}",
    "{" + ",".join(f'"{k}":{js_str}' for k, js_str in ((k, __import__("json").dumps(v)) for k, v in worklets.items())) + "}",
)

import json as _json
settings_obj = _json.loads(settings_path.read_text(encoding="utf-8"))
settings_js = """
<script>
// ---- Game settings: defaults embedded here; settings.json next to the page (when the page is
// served from a website) overrides them; the Settings window changes them while you play. ----
(function () {
  const DEFAULT = %s;
  window.GAME_SETTINGS_DEFAULT = JSON.parse(JSON.stringify(DEFAULT));
  window.GAME_SETTINGS = JSON.parse(JSON.stringify(DEFAULT));
  let pending = null;
  function valuesOf(cfg) { const v = {}; (cfg.settings || []).forEach(function (s) { v[s.key] = s.value; }); return v; }
  window.__applySettings = function (vals) {
    (window.GAME_SETTINGS.settings || []).forEach(function (s) { if (s.key in vals) s.value = vals[s.key]; });
    pending = Object.assign(pending || {}, vals);
  };
  window.__loadSettingsObject = function (cfg) {
    if (cfg && cfg.settings) window.__applySettings(valuesOf(cfg));
    else if (cfg) window.__applySettings(cfg);
  };
  window.__takePendingSettings = function () {
    if (!pending) return '';
    const s = JSON.stringify(pending);
    pending = null;
    return s;
  };
  if (location.protocol.indexOf('http') === 0) {
    fetch('settings.json', { cache: 'no-store' }).then(function (r) { return r.ok ? r.json() : null; })
      .then(function (j) { if (j) window.__loadSettingsObject(j); }).catch(function () {});
  }
  const TUNER = %s;
  window.openSettings = function () {
    const w = window.open('', 'night-out-settings', 'width=540,height=840');
    if (!w) { alert('Please allow pop-ups for this page to open the settings window.'); return; }
    w.document.open();
    w.document.write(TUNER);
    w.document.close();
    w.focus();
  };
  window.addEventListener('DOMContentLoaded', function () {
    const b = document.createElement('button');
    b.id = 'settings-button';
    b.textContent = 'Settings';
    b.title = 'Open the live settings window';
    b.style.cssText = 'position:fixed;left:8px;top:8px;z-index:10;' +
      'font:13px system-ui,sans-serif;color:#fff;background:rgba(40,55,100,.75);border:1px solid rgba(255,255,255,.5);' +
      'border-radius:9px;padding:5px 9px;min-height:44px;cursor:pointer';
    b.onclick = function () {
      window.openSettings();
      const c = document.getElementById('canvas');
      if (c) c.focus();
    };
    document.body.appendChild(b);
    if (navigator.maxTouchPoints || 'ontouchstart' in window) {
      const restart = b.cloneNode(false);
      restart.id = 'restart-button';
      restart.hidden = true;
      restart.title = restart.textContent = 'Restart';
      restart.style.left = 'auto';
      restart.style.right = 'max(8px, env(safe-area-inset-right))';
      const style = document.createElement('style');
      style.textContent = 'canvas { -webkit-touch-callout:none; -webkit-user-select:none; user-select:none; touch-action:none } @media (orientation: portrait) { #settings-button, #restart-button { display:none } }';
      document.head.appendChild(style);
      let pendingRestart = false;
      window.takeRestart = function () {
        const requested = pendingRestart;
        pendingRestart = false;
        return requested;
      };
      restart.onclick = function () {
        pendingRestart = confirm('Restart this night and return to the title screen?');
        document.getElementById('canvas').focus();
      };
      document.body.appendChild(restart);
    }
  });
})();
</script>
""" % (_json.dumps(settings_obj), _json.dumps(tuner_html).replace("</", "<\\/"))
prelude = prelude + settings_js
safe_engine_js = engine_js.replace("</script", "<\\/script")
html = html.replace('<script src="index.js"></script>', prelude + "<script>\n" + safe_engine_js + "\n</script>")
html = html.replace('href="index.icon.png"', 'href="' + data_uri("index.icon.png", "image/png") + '"')
html = html.replace('href="index.apple-touch-icon.png"', 'href="' + data_uri("index.apple-touch-icon.png", "image/png") + '"')
html = html.replace('src="index.png"', 'src="' + data_uri("index.png", "image/png") + '"')

leftover = re.findall(r'(?:src|href)="index\.[^"]+"', html)
if leftover:
    raise SystemExit("still references external files: %s" % leftover)
out.write_text(html, encoding="utf-8")
(out.parent / "settings.json").write_text(settings_path.read_text(encoding="utf-8"), encoding="utf-8")
print("wrote", out.parent / "settings.json")
print("wrote", out, round(out.stat().st_size / 1e6, 1), "MB")
