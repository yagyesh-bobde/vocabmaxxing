"""Makes the pictures of the `render` kit: one small 3D world, one thing changed per term.

Run (needs numpy, pillow, scipy and Google Chrome):
    python render.py                 make every missing picture, then list.txt
    python render.py --only fog,bloom   just these picture names
    python render.py --small         quick rough look into <out>/../render-small
    python render.py --sheet         contact sheets of all pairs
    python render.py --seconds 55 --part 0/2   work for about a minute on half of them (1/2 is the other half)
    python render.py --force fog     forget what is stored for these and make them again

How it fits together
    pictures.py  every term, and which picture is its before and its after
    scenes.js    the reference scenes; mesh.js the shapes and noise
    trace.glsl   the path tracer, run by trace.html in headless Chrome; gives raw light values
    post.py      the camera side: exposure, tone curve, and terms that are screen effects
Raw light values are kept in RENDER_CACHE (default /tmp/vocab/render-cache), so a changed screen effect is instant.
"""
import argparse, hashlib, json, os, queue, shutil, subprocess, sys, tempfile, threading, time, urllib.parse as up
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.dont_write_bytecode = True
CACHE = os.environ.get('RENDER_CACHE', '/tmp/vocab/render-cache')
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'


def job_id(job):
    return hashlib.sha1(json.dumps(job, sort_keys=True).encode()).hexdigest()[:16]


def load(jid, buf='col'):
    a = np.load(f'{CACHE}/{jid}-{buf}.npy').astype(np.float32)
    return a


class Tracer:
    """Serves the page and hands jobs to one headless Chrome."""
    def __init__(self):
        self.jobs, self.evt, self.err = queue.Queue(), {}, {}
        me = self
        class H(BaseHTTPRequestHandler):
            def log_message(self, *a): pass
            def reply(self, b=b'ok', t='text/plain'):
                self.send_response(200); self.send_header('Content-Type', t); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
            def do_GET(self):
                u = up.urlparse(self.path); q = dict(up.parse_qsl(u.query)); name = u.path.strip('/') or 'trace.html'
                if name == 'job': return self.reply(json.dumps(me.jobs.get()).encode(), 'application/json')
                if name == 'done':
                    print(f"  traced {q['id']} {int(q['ms'])/1000:.1f}s {q['tris']} triangles" + ('' if q['err'] == '0' else ' GL ERROR ' + q['err']), flush=True)
                    me.evt[q['id']].set(); return self.reply()
                if name in ('trace.html', 'trace.glsl', 'mesh.js', 'scenes.js'):
                    return self.reply(open(f'{HERE}/{name}', 'rb').read(), 'text/html' if name.endswith('html') else 'text/javascript')
                self.send_error(404)
            def do_POST(self):
                u = up.urlparse(self.path); q = dict(up.parse_qsl(u.query)); b = self.rfile.read(int(self.headers['Content-Length']))
                if u.path == '/fail': me.err[q['id']] = b.decode(); me.evt[q['id']].set(); return self.reply()
                a = np.frombuffer(b, np.float32).reshape(int(q['h']), int(q['w']), 4)[::-1]
                if q['buf'] == 'col': a = (a[..., :3] / np.maximum(a[..., 3:], 1)).astype(np.float16)
                if q['buf'] == 'col' and not a.any(): me.err[q['id']] = 'the picture came back black, run again'
                else: np.save(f"{CACHE}/{q['id']}-{q['buf']}.npy", a.astype(np.float16))
                self.reply()
        self.srv = ThreadingHTTPServer(('127.0.0.1', 0), H); threading.Thread(target=self.srv.serve_forever, daemon=True).start()
        self.chrome = None
    def start(self):
        self.profile = tempfile.mkdtemp(prefix='render-chrome-')
        self.chrome = subprocess.Popen([CHROME, '--headless=new', '--use-angle=metal', '--no-first-run', '--no-default-browser-check', '--disable-extensions', '--mute-audio',
            f'--user-data-dir={self.profile}', f'http://127.0.0.1:{self.srv.server_port}/'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    def get(self, job):
        jid = job_id(job)
        need = ['col'] + (['nd', 'alb', 'pos'] if job.get('gbuf') else [])
        if all(os.path.exists(f'{CACHE}/{jid}-{b}.npy') for b in need): return jid
        for per in (job.get('per', 4), 1):   # a heavy scene can make Chrome lose the graphics card: start fresh, smaller steps
            if not self.chrome: self.start()
            self.err.pop(jid, None); self.evt[jid] = threading.Event(); self.jobs.put({**job, 'id': jid, 'per': per})
            if not self.evt[jid].wait(170): self.err[jid] = 'tracing took too long'
            if jid not in self.err: return jid
            self.stop(); self.chrome = None; self.jobs = queue.Queue()
        raise RuntimeError(self.err[jid][:1500])
    def stop(self):
        if self.chrome: self.jobs.put({'stop': 1}); self.chrome.terminate(); self.chrome.wait(); shutil.rmtree(self.profile, ignore_errors=True)


def sheet(pairs, out, folder, cols=2, w=372):
    h = w * 2 // 3; rows = (len(pairs) + cols - 1) // cols
    im = Image.new('RGB', (cols * (2 * w + 22), rows * (h + 26)), (24, 24, 24)); d = ImageDraw.Draw(im)
    for i, (term, a, b) in enumerate(pairs):
        x, y = (i % cols) * (2 * w + 22) + 6, (i // cols) * (h + 26) + 20
        d.text((x, y - 15), f'{term}   [{b} -> {a}]', fill=(255, 255, 255))
        for k, s in enumerate((b, a)):
            p = f'{folder}/{s}.png'
            if s and os.path.exists(p): im.paste(Image.open(p).convert('RGB').resize((w, h), Image.LANCZOS), (x + k * (w + 4), y))
    im.save(out)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--out', default='/tmp/vocab/pics/render'); ap.add_argument('--only'); ap.add_argument('--small', action='store_true')
    ap.add_argument('--sheet', action='store_true'); ap.add_argument('--force'); ap.add_argument('--part', default='', help='0/2 and 1/2 share the work between two runs'); ap.add_argument('--seconds', type=float, default=1e9); o = ap.parse_args()
    import pictures
    os.makedirs(CACHE, exist_ok=True)
    out = o.out + ('-small' if o.small else ''); os.makedirs(out, exist_ok=True)
    pics, terms = pictures.PICS, pictures.TERMS
    want = [s for s in dict.fromkeys(s for t in terms for s in (t[2], t[1]) if s)]
    miss = [s for s in want if s not in pics]
    if miss: sys.exit('no recipe for: ' + ', '.join(miss))
    force = set((o.force or '').split(',')) - {''}
    if o.only or force: k = set((o.only or '').split(',')) | force; want = [s for s in pics if s in k]
    if o.sheet:
        T = [t for t in terms if not (o.only or force) or t[1] in want or t[2] in want]
        G = {}
        for t, a, b in T: G.setdefault((a, b), []).append(t)
        T = [('; '.join(v)[:70], a, b) for (a, b), v in G.items()]
        for f in os.listdir(CACHE):
            if f.startswith('sheet-'): os.remove(f'{CACHE}/{f}')
        for i in range(0, len(T), 15): sheet(T[i:i+15], f'{CACHE}/sheet-{i//15:02d}.png', out, 3, 300)
        print('sheets:', (len(T) + 14) // 15, 'in', CACHE); return
    tr, t0, bad = Tracer(), time.time(), []
    # a picture is redone when its recipe changed
    log = {}; tag = '-small' if o.small else ''; log_path = f'{CACHE}/done{tag}{o.part[:1]}.json'
    for f in os.listdir(CACHE):
        if f in [f'done{tag}{k}.json' for k in ('', '0', '1')]: log.update(json.load(open(f'{CACHE}/{f}')))
    try:
        for s in want:
            if time.time() - t0 > o.seconds: print('time is up, run again for the rest'); break
            r = pics[s]; sig = r.signature()
            if o.part and int(job_id(r.j[0]), 16) % int(o.part[2:]) != int(o.part[0]): continue
            if not force and log.get(s) == sig and os.path.exists(f'{out}/{s}.png'): continue
            try:
                if s in force:
                    for j in r.jobs(o.small):
                        for b in ('col', 'nd', 'alb', 'pos'):
                            p = f'{CACHE}/{job_id(j)}-{b}.npy'; os.path.exists(p) and os.remove(p)
                print(s, flush=True); a = r.make(tr, o.small)
                im = Image.fromarray(a); want_size = (480, 320) if o.small else (1440, 960)
                if im.size != want_size: im = im.resize(want_size, {'nearest': Image.NEAREST, 'smooth': Image.BICUBIC}.get(r.note, Image.LANCZOS))
                im.save(f'{out}/{s}.png', optimize=False); log[s] = sig
            except Exception as e: bad.append(s); print('  FAILED', type(e).__name__, str(e)[:1200], flush=True)
    finally:
        tr.stop(); json.dump(log, open(log_path, 'w'))
    if not o.small: open(f'{out}/list.txt', 'w').write(''.join(f'{t} | {a} | {b}\n' for t, a, b in terms if os.path.exists(f'{out}/{a}.png')))
    print('done' + (', failed: ' + ', '.join(bad) if bad else ''))


if __name__ == '__main__': main()
