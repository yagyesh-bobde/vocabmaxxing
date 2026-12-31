"""Draws small HTML scenes (1440 by 960) with headless Chrome, eight at a time, and saves each as a PNG."""
import hashlib, os, signal, subprocess, sys, time
from pathlib import Path
from PIL import Image

W, H, N = 1440, 960, 8
OUT = Path("/tmp/vocab/pics/photo"); WORK = Path("/tmp/vocab/photo_work/shots")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SCENES, TERMS, POST = {}, [], {}


def scene(slug, html, terms="", before="", post=None):
    SCENES[slug] = html
    if post: POST[slug] = post
    if terms: TERMS.append((terms, slug, before))
def also(terms, slug, before): TERMS.append((terms, slug, before))


def shoot(html, png, height):
    f = WORK / (png.stem + ".html"); f.write_text(html); png.unlink(missing_ok=True)
    p = subprocess.Popen([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run", "--allow-file-access-from-files",
        "--force-color-profile=srgb", "--force-device-scale-factor=1", f"--user-data-dir={WORK / ('profile-' + png.stem)}",
        f"--window-size={W},{height}", f"--screenshot={png}", f.as_uri()], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    for _ in range(200):   # Chrome sometimes writes the picture but does not quit
        time.sleep(.15)
        if p.poll() is not None or (png.exists() and png.stat().st_size and time.time() - png.stat().st_mtime > .6): break
    if p.poll() is None: os.killpg(p.pid, signal.SIGTERM); p.wait()   # only the Chrome started above


def run(css, tag):
    WORK.mkdir(parents=True, exist_ok=True); OUT.mkdir(parents=True, exist_ok=True); only = sys.argv[1:]; todo = []
    for s, h in SCENES.items():
        key = hashlib.md5((css + h + str(POST.get(s) and POST[s].__name__)).encode()).hexdigest()
        if (s in only) or (not only and not ((OUT / f"{s}.png").exists() and (WORK / s).exists() and (WORK / s).read_text() == key)): todo.append((s, key))
    for i in range(0, len(todo), N):
        part = todo[i:i + N]; png = WORK / f"{tag}.png"
        body = "".join(f'<section class="s">{SCENES[s]}</section>' for s, _ in part)
        shoot(f"<!doctype html><html lang=en><meta charset=utf-8><style>*{{box-sizing:border-box}}body{{margin:0}}.s{{width:{W}px;height:{H}px;position:relative;overflow:hidden;contain:strict}}{css}</style>{body}", png, H * len(part))
        im = Image.open(png).convert("RGB"); assert im.size == (W, H * len(part)), im.size
        for k, (s, key) in enumerate(part):
            a = im.crop((0, k * H, W, (k + 1) * H))
            if s in POST: a = POST[s](a)
            a.save(OUT / f"{s}.png"); (WORK / s).write_text(key)
    print(tag, "drew", len(todo), "of", len(SCENES))
