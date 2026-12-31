"""The camera side: exposure, tone curve and screen effects. Pictures are float arrays, height x width x 3."""
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw, ImageFont
LW = np.array([.2126, .7152, .0722], np.float32)
def lum(c): return (c * LW).sum(-1, keepdims=True)
def srgb(x): x = np.clip(x, 0, 1); return np.where(x <= .0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - .055)
def lin(x): return np.where(x <= .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4)
def aces(x): x = np.maximum(x, 0); return np.clip(x * (2.51 * x + .03) / (x * (2.43 * x + .59) + .14), 0, 1)
def curve(c, ev=0.):
    """Filmic curve, half per channel and half by brightness so colours stay rich."""
    c = np.maximum(c, 0) * .62 * 2 ** ev; m = np.maximum(c.max(-1, keepdims=True), 1e-5); return .45 * aces(c) + .55 * np.clip(c / m * aces(m), 0, 1)
def tone(c, ev=0.): return srgb(curve(c, ev))
def out8(x): return (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def grid(c):  # x -1.5..1.5, y -1..1 (up)
    h, w = c.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); return (x - w / 2 + .5) / (h / 2), (h / 2 - y - .5) / (h / 2)
def px(c, n): return n * c.shape[1] / 1440.                     # sizes are written for 1440 wide
def gauss(c, s): return nd.gaussian_filter(c, (px(c, s), px(c, s), 0), mode='nearest')
def sample(c, x, y):
    h, w = c.shape[:2]; co = [h / 2 - y * h / 2 - .5, x * h / 2 + w / 2 - .5]
    return np.stack([nd.map_coordinates(c[..., k], co, order=1, mode='nearest') for k in range(3)], -1)
def bloom(c, k=.22, th=1.0): b = np.maximum(c - th, 0); return c + k * sum(gauss(b, s) * w for s, w in ((8, 1.2), (24, 1.2), (70, 1.0), (160, .8)))
def edges(b, wpx=5, col=(.02, .02, .05), depth=.03, nrm=.6, ids=True):
    """How strongly each pixel sits on an outline: jumps in depth, direction or material."""
    n, d = b['nd'][..., :3], np.minimum(b['nd'][..., 3], 200); r = max(1, int(round(px(n, wpx) / 2)))
    e = np.zeros(d.shape, bool)
    for a in (0, 1):
        s, t = np.roll(d, -1, a), np.roll(d, 1, a); e |= np.abs(s + t - 2 * d) > depth * np.minimum(np.minimum(s, t), d) + .02
        q = np.roll(n, -1, a); e |= ((q * n).sum(-1) < 1 - nrm) & ((q * q).sum(-1) > .5) & ((n * n).sum(-1) > .5)
        if ids: e |= np.roll(b['pos'][..., 3], -1, a) != b['pos'][..., 3]
    lab, k = nd.label(e, np.ones((3, 3))); e &= (np.bincount(lab.ravel()) > px(n, 40))[lab]   # no loose specks
    e &= nd.minimum_filter(d, 3) < 24                      # no lines far out at sea
    y, x = np.mgrid[-r:r + 1, -r:r + 1]; e[0] = e[-1] = False; e[:, 0] = e[:, -1] = False
    return nd.gaussian_filter(nd.binary_dilation(e, x * x + y * y <= r * r + .5).astype(np.float32), .7)[..., None]
def ink(c, b, w=5, col=(.02, .025, .06), **k): e = edges(b, w, **k); return c * (1 - e) + np.array(col) * e
def hatch(c, b, cross=True):
    v = lum(c)[..., 0]; v = nd.gaussian_filter(v, px(c, 2)); h, w = v.shape; y, x = np.mgrid[0:h, 0:w] * 1440. / w; p = np.ones_like(v)
    def line(a, per, th, wd): u = x * np.cos(a) + y * np.sin(a) + 2 * np.sin((x * np.sin(a) - y * np.cos(a)) / 60); s = np.abs((u / per) % 1 - .5) * per; k = np.clip((th - v) / .3, 0, 1); return 1 - np.clip(wd * k ** .5 - s + .5, 0, 1) * (k > 0)
    p *= line(.8, 15, .80, 3.4)
    if cross: p *= line(-.8, 15, .52, 3.4)
    p *= line(.8 if not cross else .1, 15 if cross else 7.5, .32, 3.2); q = p[..., None]; paper = np.array([.96, .94, .89]); inkc = np.array([.10, .12, .20]); r = paper * q + inkc * (1 - q); return ink(r, b, 4, inkc)
def cells(c, s): h, w = c.shape[:2]; s = max(2, int(round(px(c, s)))); return np.asarray(Image.fromarray(out8(c)).resize((w // s, h // s), Image.BOX), np.float32) / 255
def up(a, c, how=Image.NEAREST): return np.asarray(Image.fromarray(out8(a)).resize((c.shape[1], c.shape[0]), how), np.float32) / 255
def stipple(c, b):
    v = nd.gaussian_filter(lum(c)[..., 0], px(c, 2)); h, w = v.shape; r = np.random.default_rng(3); im = Image.new('L', (w, h), 255); d = ImageDraw.Draw(im); k = w / 1440.; g = 9.5
    for j in range(int(960 / g) + 1):
        for i in range(int(1440 / g) + 1):
            x, y = (i + .5 * (j % 2) + r.uniform(-.38, .38)) * g * k, (j + r.uniform(-.38, .38)) * g * k; a = v[min(h - 1, max(0, int(y))), min(w - 1, max(0, int(x)))]; s = 5.6 * max(0, .92 - a) ** .8 * k
            if s > .8 * k: d.ellipse((x - s, y - s, x + s, y + s), fill=0)
    p = np.asarray(im, np.float32)[..., None] / 255; return ink(np.array([.96, .94, .89]) * p + np.array([.10, .12, .20]) * (1 - p), b, 4, (.1, .12, .2))
def halftone(c, per=17):
    h, w = c.shape[:2]; y, x = np.mgrid[0:h, 0:w] * 1440. / w; r = np.ones_like(c)
    for k, a in enumerate((.26, 1.31, 0.)):
        u, v = x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a); cu, cv = (np.floor(u / per) + .5) * per, (np.floor(v / per) + .5) * per; X, Y = cu * np.cos(a) - cv * np.sin(a), cu * np.sin(a) + cv * np.cos(a)
        t = nd.gaussian_filter(c[..., k], px(c, per / 3)); s = nd.map_coordinates(t, [Y * w / 1440., X * w / 1440.], order=1, mode='nearest'); rad = per * .56 * np.sqrt(np.clip(1 - s, 0, 1)); r[..., k] = np.clip(np.hypot(u - cu, v - cv) - rad + .5, 0, 1)
    return r * np.array([.97, .95, .90])
def kuwahara(c, r=11):
    r = max(2, int(px(c, r))); f = lambda a: nd.uniform_filter(a, (r, r, 1), mode='nearest'); m, m2 = f(c), f(c * c); v = np.maximum(m2 - m * m, 0).sum(-1); best = None; o = r // 2
    for dy in (-o, o):
        for dx in (-o, o):
            M, V = np.roll(m, (dy, dx), (0, 1)), np.roll(v, (dy, dx), (0, 1))
            if best is None: best, bv = M.copy(), V.copy()
            else: k = V < bv; best[k] = M[k]; bv = np.where(k, V, bv)
    return best
def ascii_art(c):
    s = 18; a = cells(c, s); h, w = a.shape[:2]; k = c.shape[1] / 1440.; im = Image.new('RGB', (c.shape[1], c.shape[0]), (8, 10, 14)); d = ImageDraw.Draw(im); f = ImageFont.truetype('/System/Library/Fonts/Menlo.ttc', max(5, int(22 * k)), index=1); ramp = ' .:-=+*#%@'
    for y in range(h):
        for x in range(w): p = a[y, x]; v = float((p * LW).sum()); q = np.clip(p / max(p.max(), .01) * .55 + p * .6, 0, 1); d.text((x * s * k + s * k / 2, y * s * k + s * k / 2), ramp[min(9, int(v ** .75 * 10.5))], font=f, fill=tuple(out8(q)), anchor='mm')
    return np.asarray(im, np.float32) / 255
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.
def tealorange(c):   # warm colours go to orange, all the others to teal
    m = np.clip((c[..., :1] - c[..., 2:]) * 6 + .3, 0, 1); g = c.mean(-1, keepdims=True)
    return np.clip(sat(c, .55) * .35 + .65 * (m * g * np.array([1.38, .98, .60]) + (1 - m) * g * np.array([.50, 1.08, 1.22])), 0, 1)
def bands(c, n): l = np.maximum(gauss(lum(c), 2), .02); return np.clip(c * (np.round(l * n) / n / l), 0, 1)   # too few brightness steps, colours kept
def dither(c, n=2, on=True, s=6): a = cells(c, s); h, w = a.shape[:2]; t = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w, None] - .47 if on else 0; return up(np.clip(np.floor(a * n + .5 + t), 0, n) / n, c)
def lineblur(c, vx, vy, n=40): return sum(sample(c, *(lambda g, t: (g[0] + (vx(g) if callable(vx) else vx) * t, g[1] + (vy(g) if callable(vy) else vy) * t))(grid(c), i / n - .5)) for i in range(n)) / n
def zoomblur(c, k=.22, cx=.38, cy=0., n=40): x, y = grid(c); return sum(sample(c, cx + (x - cx) * (1 - k * i / n), cy + (y - cy) * (1 - k * i / n)) for i in range(n)) / n
def spinblur(c, k=.25, cx=.38, cy=0., n=40):
    x, y = grid(c); r = 0
    for i in range(n): a = k * (i / n - .5); r = r + sample(c, cx + (x - cx) * np.cos(a) - (y - cy) * np.sin(a), cy + (x - cx) * np.sin(a) + (y - cy) * np.cos(a))
    return r / n
def disc(c, r): r = max(1, int(px(c, r))); y, x = np.mgrid[-r:r + 1, -r:r + 1]; k = (x * x + y * y <= r * r).astype(np.float32); k /= k.sum(); from scipy.signal import fftconvolve; p = np.pad(c, ((r, r), (r, r), (0, 0)), 'edge'); return np.stack([fftconvolve(p[..., i], k, 'valid') for i in range(3)], -1)
def tiltshift(c):
    x, y = grid(c); d = np.clip((np.abs(y + .08) - .26) / .6, 0, 1)[..., None] * 3; L = [c, disc(c, 7), disc(c, 15), disc(c, 26)]; r = np.zeros_like(c)
    for i in range(4): r += L[i] * np.clip(1 - np.abs(d - i), 0, 1)
    return r
def vignette(c, k=.80): x, y = grid(c); r = np.sqrt((x / 1.5) ** 2 + y ** 2) / 1.414; return c * (1 - k * smooth(.28, 1.0, r))[..., None]
def aberr(c, k=.022): x, y = grid(c); return np.stack([sample(c, x * (1 + s * k), y * (1 + s * k))[..., i] for i, s in enumerate((-1, 0, 1))], -1)
def grain(c, k=.085, seed=1): g = np.random.default_rng(seed).normal(size=(640, 960)); g = nd.gaussian_filter(g, .55); g /= g.std(); g = np.asarray(Image.fromarray(g.astype(np.float32)).resize((c.shape[1], c.shape[0]), Image.BICUBIC)); v = lum(c)[..., 0]; return c + (g * k * (1.15 - .7 * v))[..., None]
def distort(c, k): x, y = grid(c); r2 = (x * x + y * y) / 3.25; f = (1 + k * r2) / (1 + max(k, 0)); return sample(c, x * f, y * f)
def flare(c, sx, sy, k=1.):
    x, y = grid(c); r = np.zeros_like(c); d = np.hypot(x - sx, y - sy); r += (.55 * np.exp(-d * 3.2) + 1.6 * np.exp(-(d * 9) ** 2))[..., None] * np.array([1, .85, .6]); a = np.arctan2(y - sy, x - sx); r += (np.exp(-d * 2.4) * .5 * np.maximum(0, np.cos(a * 3 + .5)) ** 40)[..., None] * np.array([1, .9, .7])
    for t, s, col, a in ((.45, .07, (.3, .8, .5), .20), (.72, .035, (1, .5, .2), .38), (1.05, .13, (.3, .5, 1), .15), (1.38, .055, (.9, .4, .8), .26), (1.62, .20, (.3, .9, .7), .10), (1.86, .09, (1, .7, .3), .16)):
        q = np.hypot(x - sx * (1 - t), y - sy * (1 - t)); r += (a * smooth(s, s * .93, q) * (.55 + .45 * smooth(s * .5, s, q)))[..., None] * np.array(col)
    return c + r * k
def streak(c, th=1.6, k=.07): b = np.maximum(c - th, 0).max(-1); s = nd.gaussian_filter(b, (px(c, 1.6), px(c, 140))) * 14 + nd.gaussian_filter(b, (px(c, 4), px(c, 260))) * 12; return c + k * s[..., None] * np.array([.18, .45, 1.])
def levels(s, lo, hi, g=1.): return np.clip((s - lo) / (hi - lo), 0, 1) ** g
def sat(s, k): l = lum(s); return np.clip(l + (s - l) * k, 0, 1)
def vibrance(s, k): m = s.max(-1, keepdims=True) - s.min(-1, keepdims=True); return sat(s, 1 + k * (1 - m) ** 2)
def hue(s, a): q = 3 ** -.5; c, d = np.cos(a), np.sin(a); M = c * np.eye(3) + (1 - c) / 3 + d * q * np.array([[0, -1, 1], [1, 0, -1], [-1, 1, 0]]); return np.clip(s @ M.T, 0, 1)
def scurve(s, k): return np.clip(s + k * (s - .5) * s * (1 - s) * 4 * .9, 0, 1)
def split(s): l = lum(s); return np.clip(s + (1 - l) ** 1.6 * np.array([-.10, .03, .16]) + l ** 1.6 * np.array([.14, .04, -.16]), 0, 1)
def gmap(s, cols): l = lum(s)[..., 0]; l = (l - l.min()) / np.ptp(l); t = np.linspace(0, 1, len(cols)); return np.stack([np.interp(l, t, [c[i] for c in cols]) for i in range(3)], -1)
def unsharp(s, r, k): return np.clip(s + k * (s - gauss(s, r)), 0, 1)
def median(s, r): r = max(3, int(px(s, r)) | 1); return np.stack([nd.median_filter(s[..., i], r) for i in range(3)], -1)
def bilateral(s, r=9, k=.09, it=2):
    r = max(2, int(px(s, r)))
    for _ in range(it):
        a = np.zeros_like(s); w = np.zeros(s.shape[:2] + (1,), np.float32); st = max(1, r // 3)
        for dy in range(-r, r + 1, st):
            for dx in range(-r, r + 1, st): q = np.roll(s, (dy, dx), (0, 1)); g = np.exp(-((q - s) ** 2).sum(-1, keepdims=True) / (2 * k * k) - (dx * dx + dy * dy) / (r * r)); a += q * g; w += g
        s = a / w
    return s
def frosted(s, x0, x1, y0, y1):
    x, y = grid(s); q = np.maximum(np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + .1, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + .1); dx, dy = np.maximum(np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 + .1, 0), np.maximum(np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + .1, 0); d = np.hypot(dx, dy) + np.minimum(q, 0) * (q < 0) - .1
    m = smooth(.002, -.002, d)[..., None]; b = gauss(s, 26); b = np.clip(sat(b, 1.25) * .78 + .20, 0, 1); rim = (smooth(.010, .004, np.abs(d + .004)) * .35)[..., None]; return s * (1 - m) + (b + rim * m) * m
def crt(s):
    c = distort(s, .10); x, y = grid(s); h, w = s.shape[:2]; line = .62 + .38 * np.cos((y * 80) * 2 * np.pi) ; tri = np.stack([.78 + .32 * np.cos(2 * np.pi * (x * 80 + k / 3)) for k in range(3)], -1); r = sat(gauss(c, 2.2), 1.35) * line[..., None] * tri * 1.55; r = r + gauss(r, 12) * .18; return vignette(r, .5)
def scan(s): x, y = grid(s); return s * (.55 + .45 * (np.cos(y * 60 * 2 * np.pi) > -.1))[..., None]
def depthview(b): d = b['nd'][..., 3]; k = np.clip((d - 6.2) / (14.5 - 6.2), 0, 1); return np.repeat(((1 - k) ** 1.1 * .95 + .02)[..., None], 3, -1)
def normalview(b): n = b['nd'][..., :3]; m = b['nd'][..., 3:] < 9e3; return np.where(m, n * .5 + .5, .06)
def strips(imgs):
    x, y = grid(imgs[0]); u = (x + .28 * y) / 3.0 + .5; k = np.clip((u * len(imgs)).astype(int), 0, len(imgs) - 1); r = sum(im * (k == i)[..., None] for i, im in enumerate(imgs)); f = np.abs((u * len(imgs)) % 1); g = (np.minimum(f, 1 - f) < .008) & (u * len(imgs) > .2) & (u * len(imgs) < len(imgs) - .2); r[g] = .02; return r
def ghost(cs): w = np.array([.42, .24, .15, .11, .08]); return sum(c * k for c, k in zip(cs, w))
def tear(a, b, ys=(.18,)): x, y = grid(a); return np.where((y > ys[0])[..., None], a, b)
def lensdirt(c, th=.9):
    r = np.random.default_rng(8); h, w = c.shape[:2]; x, y = grid(c); m = np.zeros((h, w), np.float32)
    for _ in range(70): X, Y, s = r.uniform(-1.5, 1.5), r.uniform(-1, 1), r.uniform(.015, .10); q = np.hypot(x - X, y - Y); m += r.uniform(.2, 1) * smooth(s, s * .8, q) * (.6 + .4 * smooth(s * .5, s, q))
    b = gauss(np.maximum(c - th, 0), 150) * 1.6 + gauss(np.maximum(c - th, 0), 60) * .7; return bloom(c, .15) + b * m[..., None] * 1.1
def halation(c, th=1.2): b = np.maximum(c - th, 0).max(-1, keepdims=True); return c + (gauss(b, 14) * .9 + gauss(b, 36) * .9) * np.array([1., .16, .03])
def poster(s, n=4): v = s.max(-1, keepdims=True); return s / np.maximum(v, .01) * (np.round(v * n) / n)
def solarize(s): v = np.abs(s * 2 - 1); return np.clip(1 - v, 0, 1)
def star(c, th=2.0):
    b = np.maximum(c - th, 0); r = c + gauss(b, 6) * .5; k = int(px(c, 12)); b = nd.minimum_filter(b, (k, k, 1)) * 5   # only the core throws spikes
    for a in range(4):
        t = np.pi * (a / 4 + .125); r = r + sum(sample(b, *(lambda g: (g[0] + np.cos(t) * k, g[1] + np.sin(t) * k))(grid(c))) * (1 - abs(k) / .34) ** 2 for k in np.linspace(-.34, .34, 61)) * .10
    return r
