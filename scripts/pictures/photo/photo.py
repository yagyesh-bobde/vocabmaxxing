"""Photo effects on one reference picture (reference.jpg), one real effect per term.

Run:  python photo.py            all pictures that changed since last time
      python photo.py 1/2        first half (run 2/2 next to it to go faster)
      python photo.py bloom ...  only these
Needs numpy, scipy, pillow. Writes to /tmp/vocab/pics/photo. Then run type.py, color.py and make_list.py.
"""
import hashlib, inspect, io, sys, time
from PIL import ImageFont, ImageFilter
from scipy.spatial import Delaunay, cKDTree
from base import *

PICS = {}   # slug -> function
TERMS = []  # (names, slug, before): names are other spellings of one or more terms, split by ;


def pic(slug, terms="", before="plain"):
    def add(f):
        PICS[slug] = f
        if terms: TERMS.append((terms, slug, before))
        return f
    return add


def also(terms, slug, before): TERMS.append((terms, slug, before))
def rng(s=1): return np.random.default_rng(s)
def scurve(c, k=6):
    f = lambda v: 1 / (1 + np.exp(-k * (v - .5)))
    return (f(c) - f(0)) / (f(1) - f(0))
def gmap(l, *stops):
    p = np.linspace(0, 1, len(stops)); s = np.array([rgb(h) for h in stops])
    return np.dstack([np.interp(l, p, s[:, i]) for i in range(3)])
def lum_stretch(c): return np.clip((luma(c) - .06) / .84, 0, 1)
def big(small, b): return np.repeat(np.repeat(small, b, 0), b, 1)[:H, :W]
def small(c, w, h, f=Image.BOX): return from_img(to_img(c).resize((w, h), f))
def draw(c, fn, s=2):
    """Draw smooth lines on top of picture c. fn gets a pen that works in frame pixels."""
    im = Image.new("RGBA", (W * s, H * s)); fn(ImageDraw.Draw(im), s)
    a = np.asarray(im.resize((W, H), Image.LANCZOS)) / 255.0
    sh = blur(a[..., 3], 5) * .45
    return mix(c * (1 - sh[..., None]), a[..., :3] / 1, a[..., 3])


@pic("plain")
def _(): return photo


# ---------------------------------------------------------------- night version, for lights
def night():
    """Linear light. The window is far brighter than the screen can show, like in real life."""
    c = lin(sat(photo, .55)) * np.array([.13, .21, .38])
    c = mix(c, c * .55, M["sky"])
    win = poly([(1362, 474), (1427, 470), (1427, 562), (1362, 565)], 1) * smooth(.3, .5, photo[..., 0])
    glow = lin(photo) * np.array([1.0, .62, .25]) * 5
    return mix(c, glow, win), win


@pic("night")
def _(): return srgb(night()[0])

@pic("day-for-night", "day for night")
def _():
    c = lin(sat(photo, .5)) * np.array([.14, .23, .43])
    return srgb(mix(c, c * .5, M["sky"]))

@pic("bloom", "bloom; glow effect", "night")
def _():
    c, win = night(); src = c * smooth(.6, 1.2, luma(c))[..., None]
    return srgb(c + blur(src, 14) * .55 + blur(src, 45) * .9 + blur(src, 120) * 1.3)

@pic("halation", "halation", "night")
def _():
    c, win = night(); src = luma(c * win[..., None])[..., None]
    return srgb(c + (blur(src, 16) * 1.2 + blur(src, 34) * 1.5) * np.array([1, .10, .02]))

@pic("anamorphic-flare", "anamorphic flare; anamorphic lens flare", "night")
def _():
    c, win = night(); d = np.hypot((xx - 1395 * K), (yy - 520 * K) * 1.0); core = np.exp(-(d / 34) ** 2)
    streak = np.exp(-(abs(yy - 520 * K) / 5) ** 1.3 - abs(xx - 1395 * K) / 620) * 2.6 + np.exp(-(abs(yy - 520 * K) / 24) ** 1.2 - abs(xx - 1395 * K) / 380) * .35
    return srgb(c + streak[..., None] * np.array([.12, .38, 1.0]) + (core * 2 + np.exp(-d / 60) * .5)[..., None] * np.array([.8, .8, 1]))
def lamps():
    c, _ = night(); r = rng(4); pts = []
    for i in range(64):
        x, y = r.uniform(0, 1536), 577 - abs(r.normal(0, 26)); pts.append((x * K, y * K, r.integers(0, 4), r.uniform(.6, 1.3)))
    L = np.zeros_like(c); cols = np.array([[1, .55, .15], [1, .8, .5], [1, .3, .15], [.5, .75, 1]])
    for x, y, k, p in pts:
        L += (np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / 9) * p * 6)[..., None] * cols[k]
    return c, L

@pic("night-lamps")
def _():
    c, L = lamps(); f = np.maximum(near, np.maximum(M["cabin"], M["tree"]))
    return srgb(c + L * (1 - f)[..., None])

@pic("bokeh", "bokeh; bokeh effect", "night-lamps")
def _():
    c, L = lamps(); far = c + 1.9 * L * (1 - np.maximum(M["cabin"], M["tree"]))[..., None]; r = 27
    bg = disc(far * (1 - near)[..., None], r) / np.maximum(disc(1 - near, r), .15)[..., None]   # only light that is not hidden by the fox
    return srgb(mix(bg, c, near))
# ---------------------------------------------------------------- lens and blur
@pic("vignette", "vignette; vignetting")
def _():
    d = np.hypot((xx - W / 2) / W, (yy - H / 2) / H / 1.1)
    return srgb(lin(photo) * (1 - .97 * smooth(.26, .70, d))[..., None])

@pic("film-grain", "film grain; grain; grainy")
def _():
    n = blur(rng().normal(size=(H, W)), 1.5); n /= n.std()
    c = sat(photo, .85); l = luma(c)
    return c + (n * .085 * (.35 + 1.3 * np.sqrt(np.clip(l * (1 - l), 0, 1))))[..., None]

@pic("chromatic-aberration", "chromatic aberration; color fringing")
def _():
    dx, dy = xx - W / 2, yy - H / 2; k = .022 * (np.hypot(dx, dy) / 865) ** 1.0
    ch = [nd.map_coordinates(photo[..., i], [yy - dy * k * s, xx - dx * k * s], order=1, mode="nearest") for i, s in enumerate((1, 0, -1))]
    return np.dstack(ch)

def line_blur(c, n, ang=0):
    x, y = np.cos(np.radians(ang)), np.sin(np.radians(ang)); out = 0
    if ang == 0: return nd.uniform_filter1d(c, n, axis=1, mode="nearest")
    ts = np.linspace(-n / 2, n / 2, 32)
    for t in ts: out = out + sample(c, xx + x * t, yy + y * t)
    return out / len(ts)

@pic("motion-blur", "motion blur; directional blur; camera shake")
def _(): return srgb(line_blur(lin(photo), 90))

def without(c, m, r=(8, 24, 70, 200)):
    """The scene with layer m gone, filled sideways so the shore stays straight."""
    keep = 1 - np.clip(nd.maximum_filter(m, 13), 0, 1); out = c * keep[..., None]; done = keep
    for s in r:
        w = nd.gaussian_filter(keep, (3, s), mode="nearest")
        e = nd.gaussian_filter(c * keep[..., None], (3, s, 0), mode="nearest") / np.maximum(w, 1e-5)[..., None]
        a = (1 - done) * smooth(.02, .2, w); out = out + e * a[..., None]; done = done + a
    return out / np.maximum(done, 1e-3)[..., None]

@pic("panning", "panning shot; panning; panning photography; pan shot blur")
def _():
    bg = line_blur(without(lin(photo), near), 150)
    return srgb(mix(bg, lin(photo), near))

@pic("gaussian-blur", "Gaussian blur; blur; CSS filter")
def _(): return srgb(blur(lin(photo), 13))

@pic("radial-blur", "radial blur; spin blur")
def _():
    dx, dy = xx - 640 * K, yy - 470 * K; out = 0; c = lin(photo)
    for a in np.radians(np.linspace(-6, 6, 30)):
        out = out + sample(c, 640 * K + dx * np.cos(a) - dy * np.sin(a), 470 * K + dx * np.sin(a) + dy * np.cos(a))
    return srgb(out / 30)

@pic("zoom-blur", "zoom blur; zoom burst")
def _():
    dx, dy = xx - 640 * K, yy - 470 * K; out = 0; c = lin(photo)
    for s in np.linspace(.76, 1.0, 34): out = out + sample(c, 640 * K + dx * s, 470 * K + dy * s)
    return srgb(out / 34)

def levels_blur(c, amount, radii):
    """Blur by amount (0..1): blends between a few ready-blurred copies."""
    st = [c] + [disc(c, r) for r in radii]; t = np.clip(amount, 0, 1) * len(radii); out = 0
    for i, s in enumerate(st): out = out + s * np.clip(1 - abs(t - i), 0, 1)[..., None]
    return out

@pic("tilt-shift", "tilt-shift look; tilt-shift; tilt shift; tilt blur; tilt-shift effect; miniature effect; tilt-shift photography")
def _():
    d = abs(yy - 560 * K) / H
    return srgb(levels_blur(lin(sat(scurve(photo, 3), 1.35)), smooth(.10, .42, d), (6, 13, 24)))

@pic("depth-of-field", "depth of field; shallow depth of field; selective focus; background blur; portrait mode; focus")
def _():
    c = lin(photo); bg = without(c, near); y = yy / K
    a = np.where(y < 760, 1, 1 - .75 * smooth(760, 1000, y))
    return srgb(mix(levels_blur(bg, a, (8, 17, 27)), c, near))
also("deep focus; deep depth of field", "plain", "depth-of-field")

@pic("lens-distortion", "lens distortion; barrel distortion")
def _():
    x, y = (xx - W / 2) / 865, (yy - H / 2) / 865; k = (1 + .62 * (x * x + y * y)) * .93
    return sample(photo, W / 2 + x * k * 865, H / 2 + y * k * 865, "constant")
@pic("pincushion-distortion", "pincushion distortion")
def _():
    x, y = (xx - W / 2) / 865, (yy - H / 2) / 865; k = (1 - .30 * (x * x + y * y)) * 1.36
    return sample(photo, W / 2 + x * k * 865, H / 2 + y * k * 865, "constant")
@pic("fisheye", "fisheye effect; fisheye; fisheye lens")
def _():
    x, y = (xx - W / 2) / 478, (yy - H / 2) / 478; r = np.hypot(x, y); th = np.arcsin(np.clip(r, 0, 1))
    k = np.where(r > 1e-6, (th / (np.pi / 2)) ** 1.25 / np.maximum(r, 1e-6), 0)
    c = sample(photo, W / 2 + x * k * 720, H / 2 + y * k * 480 * 1.0)
    return c * (smooth(1.0, .985, r) * (1 - .45 * smooth(.75, 1, r)))[..., None]

@pic("lens-flare", "lens flare; lens flare effect")
def _():
    c = lin(photo) * .8; sx, sy = 1130, 60; out = c.copy()
    r = np.hypot(xx - sx, yy - sy); a = np.arctan2(yy - sy, xx - sx)
    star = np.exp(-r / 260) * (abs(np.cos(a * 4 + .3)) ** 60) * 1.6
    out += (np.exp(-(r / 42) ** 2) * 6 + np.exp(-r / 120) * 1.1 + star)[..., None] * np.array([1, .9, .7])
    for t, R, col, p in ((.45, 34, (.3, .9, .5), .30), (.8, 62, (.9, .6, .2), .22), (1.15, 26, (.4, .6, 1), .4), (1.45, 100, (.4, .8, .5), .16), (1.8, 150, (.8, .35, .6), .16), (2.0, 48, (.3, .6, 1), .3)):
        q = np.hypot(xx - (sx + (W / 2 - sx) * t), yy - (sy + (H / 2 - sy) * t))
        out += (smooth(R + 3, R - 3, q) * (.45 + .55 * (q / R) ** 3) * p)[..., None] * np.array(col)
    return srgb(out)

@pic("god-rays", "god rays; light shafts; crepuscular rays; volumetric light")
def _():
    c = lin(photo) * .62; sx, sy = 215 * K, 150 * K
    src = M["sky"] * np.exp(-((xx - sx) ** 2 + (yy - sy) ** 2) / 210 ** 2); out = 0
    s2 = src[::2, ::2]; X, Y = xx[::2, ::2], yy[::2, ::2]
    for t in np.linspace(0, .86, 60): out = out + sample(s2, (sx + (X - sx) * (1 - t)) / 2, (sy + (Y - sy) * (1 - t)) / 2) * (1 - t * .5)
    out = nd.zoom(out / 60, 2, order=1)
    return srgb(c + (out * 1.9 + src * .8)[..., None] * np.array([1, .86, .58]))

@pic("light-leak", "light leak effect; light leak; light leaks")
def _():
    n = blur(rng(3).normal(size=(H, W)), 90); n /= n.std(); x = xx / W + n * .05
    a = smooth(.62, 1.05, x) + .55 * smooth(.16, -.06, x + .10 * yy / H)
    c = lin(photo); add = a[..., None] * np.array([1, .20, .03]) * 1.1 + (smooth(.86, 1.08, x) ** 1.5)[..., None] * np.array([1, .75, .2]) * 1.2
    return srgb(1 - (1 - np.clip(c, 0, 1)) * (1 - np.clip(add, 0, 1)))


# ---------------------------------------------------------------- sharp and soft, up close
def close(): return crop(photo, 470, 370, 330)

@pic("close-soft")
def _(): return blur(close(), 5)

@pic("sharpening", "sharpening; unsharp mask; contrast adaptive sharpening; image sharpening", "close-soft")
def _():
    c = blur(close(), 5)
    for s, k in ((6, 1.6), (3.5, 1.2)): c = np.clip(c + (c - blur(c, s)) * k, 0, 1)
    return c

@pic("oversharpened", "sharpening halo; oversharpening; oversharpened; halo artifact", "close-plain")
def _():
    c = close(); return c + (c - blur(c, 9)) * 2.6

@pic("close-plain")
def _(): return close()

LOW = (72, 48)
@pic("nearest-neighbor", "nearest-neighbor filtering; nearest neighbor interpolation; image rendering pixelated; nearest-neighbor interpolation; nearest-neighbor scaling", "bilinear")
def _(): return big(small(close(), *LOW), 20)
@pic("bilinear", "bilinear filtering; bilinear interpolation; image smoothing; texture filtering; image interpolation", "nearest-neighbor")
def _(): return from_img(to_img(small(close(), *LOW)).resize((W, H), Image.BILINEAR))
also("super resolution; image upscaling; AI upscaling; super-resolution", "close-plain", "bilinear")
@pic("downsampling", "downsampling; low resolution", "close-plain")
def _(): return big(small(close(), 120, 80), 12)

@pic("noisy")
def _():
    r = rng(5); c = lin(photo) * .16
    n = np.dstack([blur(r.normal(size=(H, W)), 1.3) * 3.6 for _ in range(3)])
    return srgb(np.clip(c + n * (.012 + .06 * np.sqrt(c)), 0, None) / .16)
also("image noise; ISO noise; digital noise; high ISO; render noise; noise", "noisy", "plain")
@pic("denoised", "noise reduction; denoising; denoise", "noisy")
def _():
    a = PICS["noisy"](); g = blur(a, 1.5); out = 0; ws = 0   # a small non-local style filter
    for dy in range(-8, 9, 2):
        for dx in range(-8, 9, 2):
            b, gb = np.roll(a, (dy, dx), (0, 1)), np.roll(g, (dy, dx), (0, 1))
            w = np.exp(-((g - gb) ** 2).sum(2) / .035)[..., None]; out = out + b * w; ws = ws + w
    return mix(out / ws, photo, .35)

@pic("salt-and-pepper")
def _():
    r = big(rng(6).random((H // 4, W // 4)), 4)
    return np.where(r[..., None] < .05, 0, np.where(r[..., None] > .95, 1, photo))
also("salt-and-pepper noise; salt and pepper noise; impulse noise", "salt-and-pepper", "plain")
@pic("median-filter", "median filter", "salt-and-pepper")
def _():
    a = PICS["salt-and-pepper"]()[::2, ::2]
    return from_img(to_img(np.dstack([nd.median_filter(a[..., i], 7) for i in range(3)])).resize((W, H), Image.BICUBIC))

@pic("bilateral-filter", "bilateral filter; edge-preserving smoothing; skin smoothing", "close-plain")
def _():
    c = close()[::2, ::2]
    for _ in range(3):
        out = ws = 0
        for dy in range(-6, 7, 2):
            for dx in range(-6, 7, 2):
                b = np.roll(c, (dy, dx), (0, 1)); w = np.exp(-((c - b) ** 2).sum(2) / .02 - (dx * dx + dy * dy) / 40)[..., None]
                out = out + b * w; ws = ws + w
        c = out / ws
    return from_img(to_img(c).resize((W, H), Image.BICUBIC))


# ---------------------------------------------------------------- fewer colors, dots and blocks
@pic("posterization", "posterization; posterize")
def _(): return np.round(blur(sat(photo, 1.1), 2.5) * 4) / 4
def palette():
    return np.array([rgb(h) for h in ("#8dbbf2", "#c4d9f6", "#f6f5f2", "#4d6a92", "#2c3f36", "#cf7430", "#7a3f1c", "#17130f", "#8b9444", "#8f8a7e")])
def nearest(c, p): return p[np.argmin(((c[:, :, None] - p) ** 2).sum(-1), -1)]
SM = lambda: small(sat(photo, 1.15), 360, 240)

@pic("few-colors", "color quantization; indexed color; limited palette art; palette reduction; limited palette")
def _(): return big(nearest(SM(), palette()), 4)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
@pic("ordered-dithering", "dithering; ordered dithering; Bayer dithering; Bayer matrix; dither", "few-colors")
def _(): return big(nearest(SM() + np.tile(BAYER, (60, 90))[..., None] * .34, palette()), 4)

def diffuse(c, p, kernel):
    c = np.pad(c.copy(), ((0, 3), (2, 3), (0, 0))); out = np.zeros((240, 360, 3))
    for y in range(240):
        for x in range(2, 362):
            o = c[y, x]; q = p[((p - o) ** 2).sum(1).argmin()]; out[y, x - 2] = q; e = o - q
            for dx, dy, w in kernel: c[y + dy, x + dx] += e * w
    return big(out, 4)
@pic("floyd-steinberg", "Floyd-Steinberg dithering; error diffusion; Floyd-Steinberg", "few-colors")
def _(): return diffuse(SM(), palette(), [(1, 0, 7 / 16), (-1, 1, 3 / 16), (0, 1, 5 / 16), (1, 1, 1 / 16)])
BW = np.array([[0, 0, 0], [1, 1, 1.]])
def mono(): return np.repeat(np.clip(scurve(lum_stretch(small(photo, 360, 240)), 4), 0, 1)[..., None], 3, 2)
@pic("atkinson", "Atkinson dithering; 1-bit dithering", "threshold")
def _(): return diffuse(mono(), BW, [(1, 0, 1 / 8), (2, 0, 1 / 8), (-1, 1, 1 / 8), (0, 1, 1 / 8), (1, 1, 1 / 8), (0, 2, 1 / 8)])
@pic("threshold", "image thresholding; threshold; thresholding; Otsu's method; binarization; bitmap image")
def _():
    l = luma(blur(photo, 1.2)); h, e = np.histogram(l, 256); m = (e[1:] + e[:-1]) / 2; w = h.cumsum(); mu = (h * m).cumsum()
    v = (mu[-1] * w / w[-1] - mu) ** 2 / np.maximum(w * (w[-1] - w), 1)   # Otsu picks the best cut
    return np.repeat(smooth(-.02, .02, l - m[v.argmax()])[..., None], 3, 2)

def smooth_sky():   # a clean evening sky, where steps are easy to see
    sky = gmap(np.clip(yy / (385 * K) + .10 * (xx / W - .5), 0, 1), "#23377e", "#6d62b4", "#d987a4", "#ffb98a", "#ffe2b0")
    return mix(scurve(photo * np.array([.80, .62, .74]), 3), sky, nd.gaussian_filter(np.maximum(M["sky"], M["sky"] > .3), .8))
@pic("evening")
def _(): return smooth_sky()
@pic("color-banding", "color banding; banding; bit depth; low bit depth", "evening")
def _():
    c = smooth_sky(); q = np.round(c * 8) / 8
    return mix(c, q, nd.gaussian_filter(M["sky"], 1))

def screen(v, cell, ang):
    a = np.radians(ang); u = (xx * np.cos(a) + yy * np.sin(a)) / cell; w = (-xx * np.sin(a) + yy * np.cos(a)) / cell
    d = np.hypot(u - np.round(u), w - np.round(w)) * cell; v = np.clip(v, 0, 1); r = cell * (.564 * np.sqrt(v) + .146 * v ** 5)
    return smooth(1, -1, d - r)
def cmyk(c):
    k = 1 - c.max(2); return [np.clip((1 - c[..., i] - k) / np.maximum(1 - k, 1e-3), 0, 1) for i in range(3)] + [k]
INK = [np.array([0, .62, .90]), np.array([.90, .05, .50]), np.array([1, .90, 0]), np.array([.08, .08, .10])]
def print_cmyk(c, cell, shift=0):
    out = np.ones_like(c) * np.array([.98, .97, .94])
    for v, ang, ink, s in zip(cmyk(c), (15, 75, 0, 45), INK, ((-1, 0), (1, 1), (0, -1), (0, 0))):
        v = nd.shift(blur(v, 3), (s[1] * shift, s[0] * shift), order=1, mode="nearest")
        m = screen(v, cell, ang) if cell else v
        out *= 1 - m[..., None] * (1 - ink)
    return out
@pic("halftone", "halftone; halftone comic look; halftone pattern; halftone dots; CMYK; process color; offset print look; screen angle; CMYK printing")
def _(): return print_cmyk(np.clip(sat(photo, 1.35) * 1.12 + .03, 0, 1), 15)
@pic("halftone-mono", "screentone; halftone screen; black and white halftone", "grayscale")
def _(): return np.repeat(1 - screen(1 - np.clip(scurve(lum_stretch(blur(photo, 3)), 4) * .95 + .03, 0, 1), 13, 45)[..., None] * .95, 3, 2)
@pic("in-register")
def _(): return print_cmyk(nearest(blur(sat(photo, 1.15), 3), palette()), 0)
@pic("misregistration", "misregistration; color misregistration", "in-register")
def _(): return print_cmyk(nearest(blur(sat(photo, 1.15), 3), palette()), 0, 15)
@pic("pixelation", "pixelation; pixelate; pixelated; mosaic blur; pixelate filter")
def _(): return big(small(photo, 60, 40), 24)

def cells(pts, grout=0):
    d, i = cKDTree(pts).query(np.c_[xx.ravel(), yy.ravel()], k=2 if grout else 1)
    j = (i[:, 0] if grout else i); n = len(pts); cnt = np.maximum(np.bincount(j, minlength=n), 1)
    col = np.c_[tuple(np.bincount(j, photo[..., k].ravel(), n) / cnt for k in range(3))]
    return col, j.reshape(H, W), (d[:, 1] - d[:, 0]).reshape(H, W) if grout else None
def edgy_points(n, seed):
    g = blur(nd.gaussian_gradient_magnitude(luma(photo), 2), 5) + .006; p = (g / g.sum()).ravel(); r = rng(seed)
    i = r.choice(W * H, n, replace=False, p=p); pts = np.c_[i % W, i // W].astype(float) + r.random((n, 2)); keep = []
    t = cKDTree(pts); gone = set()
    for k in range(n):
        if k in gone: continue
        keep.append(k); gone.update(t.query_ball_point(pts[k], 11))
    return pts[keep]
@pic("mosaic", "mosaic; mosaic filter; mosaic tiles")
def _():
    r = rng(2); g = 18; gy, gx = np.mgrid[g / 2:H:g, g / 2:W:g]; pts = np.c_[gx.ravel(), gy.ravel()] + r.uniform(-4, 4, (gx.size, 2))
    col, j, e = cells(pts, 1); c = (sat(col[None], 1.25)[0] * r.uniform(.86, 1.14, (len(col), 1)))[j]
    return mix(np.ones_like(c) * np.array([.17, .15, .14]), c * (.9 + .1 * smooth(2, 12, e))[..., None], smooth(1.6, 3.4, e))
@pic("voronoi", "Voronoi diagram; Voronoi mosaic; Voronoi pattern; Voronoi; crystallize")
def _():
    col, j, _ = cells(edgy_points(3500, 1)[:1000]); return sat(col[None], 1.1)[0][j]
@pic("triangulation", "Delaunay triangulation; low poly image; triangle mosaic; triangulation")
def _():
    pts = np.r_[edgy_points(3500, 1)[:1100], [[0, 0], [W, 0], [0, H], [W, H]], np.c_[np.linspace(0, W, 12), np.zeros(12)], np.c_[np.linspace(0, W, 12), np.full(12, H)], np.c_[np.zeros(9), np.linspace(0, H, 9)], np.c_[np.full(9, W), np.linspace(0, H, 9)]]
    im = Image.new("RGB", (W * 2, H * 2)); d = ImageDraw.Draw(im); s = blur(photo, 4)
    for t in Delaunay(pts).simplices:
        q = pts[t]; w = rng(0).dirichlet((2, 2, 2), 12) @ q; w = np.clip(w, 0, [W - 1, H - 1]).astype(int)
        c = np.median(s[w[:, 1], w[:, 0]], 0); d.polygon([tuple(v * 2) for v in q], fill=tuple(int(v * 255) for v in np.clip(sat(c[None, None], 1.1)[0, 0], 0, 1)))
    return from_img(im.resize((W, H), Image.LANCZOS))
@pic("kuwahara", "Kuwahara filter; oil paint filter; painterly filter")
def _():
    c = photo
    for r in (7, 5):
        best = np.full((H, W), 9.); out = c.copy(); m = nd.uniform_filter(c, (r + 1, r + 1, 0)); v = (nd.uniform_filter(c * c, (r + 1, r + 1, 0)) - m * m).sum(2); h = (r + 1) // 2
        for dy in (-h, h):
            for dx in (-h, h):
                vv, mm = np.roll(v, (dy, dx), (0, 1)), np.roll(m, (dy, dx), (0, 1)); k = vv < best; best = np.where(k, vv, best); out = np.where(k[..., None], mm, out)
        c = out
    return sat(c, 1.15)
@pic("ascii", "ASCII art; ASCII shader")
def _():
    cw, ch = 14, 18; f = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 24, index=1); a = small(sat(photo, 1.35), W // cw + 1, H // ch + 1)
    l = luma(a); lo, hi = np.percentile(l, (1, 97)); ramp = " .:;ioxXO8#@"; im = Image.new("RGB", (W, H), (5, 6, 8)); d = ImageDraw.Draw(im)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            t = np.clip((l[y, x] - lo) / (hi - lo), 0, 1) ** .75; c = np.clip(a[y, x] / max(a[y, x].max(), .01) * (.55 + .5 * t), 0, 1)
            d.text((x * cw, y * ch - 5), ramp[int(t * 11.99)], font=f, fill=tuple(int(v * 255) for v in c))
    return from_img(im)
# ---------------------------------------------------------------- screens and broken pictures
@pic("jpeg-artifacts", "compression artifacts; JPEG artifacts; lossy compression; JPEG; compression artifact; blocking artifacts; JPEG compression")
def _():
    b = io.BytesIO(); to_img(photo).resize((480, 320), Image.LANCZOS).save(b, "JPEG", quality=7, subsampling=2)
    return from_img(Image.open(b).resize((W, H), Image.NEAREST))
@pic("scanlines", "scanline effect; scanlines; scan lines")
def _(): return srgb(lin(photo) * 1.35 * (.16 + .84 * smooth(-.35, .55, np.sin(yy * 2 * np.pi / 10)))[..., None])
@pic("crt", "CRT filter; CRT effect; CRT shader; phosphor glow")
def _():
    x, y = (xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2); X, Y = x * (1 + .10 * y * y) * 1.03, y * (1 + .13 * x * x) * 1.03
    c = lin(sat(sample(blur(photo, 2.2), W / 2 + X * W / 2, H / 2 + Y * H / 2), 1.3)); inside = smooth(1, .985, abs(X)) * smooth(1, .98, abs(Y))
    c = c + blur(c, 18) * .35; v = (Y + 1) * H / 2
    c *= (.30 + .95 * smooth(-.6, .6, np.cos(v * 2 * np.pi / 10)))[..., None]
    c *= .55 + 1.3 * np.dstack([(xx // 3 % 3 == i) for i in range(3)])
    return srgb(c * 1.35 * (inside * (1 - .55 * smooth(.6, 1.35, np.hypot(X, Y))))[..., None])
@pic("vhs", "VHS effect; VHS look; VHS")
def _():
    r = rng(8); w = np.repeat(nd.gaussian_filter1d(r.normal(size=H // 4 + 1), 1.2), 4)[:H] * 5; band = np.exp(-((yy[:, 0] - 800) / 26) ** 2)
    c = sample(photo, xx + (w + band * 90 * np.sin(yy[:, 0] / 5))[:, None], yy); Y = blur(luma(c), 1.6)
    ch = nd.gaussian_filter(c - gray(c), (3, 16, 0)); ch = np.roll(ch, 16, 1) * 1.5
    out = Y[..., None] * .86 + .08 + ch; out[..., 0] += .04; out[..., 2] += .05
    n = nd.gaussian_filter(r.normal(size=(H // 3, W)), (0, 9))[np.arange(H) // 3]; out += (n * .32 * (1 + band[:, None] * 6))[..., None] * .35
    drop = nd.gaussian_filter1d((r.random((H // 4, W)) > .99985).astype(float), 26, axis=1)[np.arange(H) // 4] * 34
    return (out + np.clip(drop, 0, .6)[..., None]) * (.93 + .07 * np.sin(yy * np.pi / 3))[..., None]
@pic("glitch", "Glitch art; glitch effect; glitch; digital glitch")
def _():
    r = rng(12); c = photo.copy(); y = 0
    while y < H:
        h = int(r.integers(12, 90)); s = int(r.normal(0, 85)) if r.random() < .55 else 0; q = int(abs(r.normal(0, 26))) + 6
        for i, k in enumerate((q, 0, -q)): c[y:y + h, :, i] = np.roll(photo[y:y + h, :, i], s + k, 1)
        y += h
    for _ in range(16):
        x, y, w, h = r.integers(0, W - 200), r.integers(0, H - 40), r.integers(90, 420), r.integers(8, 34)
        b = c[y:y + h, x:x + w]; c[y:y + h, x:x + w] = [1 - b, b[..., ::-1], b * [0, 1.3, 1.3]][r.integers(0, 3)]
    return c
@pic("chromatic-split", "chromatic split; RGB split; RGB shift; channel shift")
def _(): return np.dstack([np.roll(photo[..., 0], -20, 1), photo[..., 1], np.roll(photo[..., 2], 20, 1)])
@pic("datamosh", "datamosh; Datamoshing")
def _():
    r = rng(21); b = 24; fy, fx = [nd.gaussian_filter(r.normal(size=(H // b, W // b)), 1.5) for _ in range(2)]
    fy, fx = fy / fy.std() * 13, fx / fx.std() * 26 + 20; amt = nd.gaussian_filter(r.random((H // b, W // b)), 2.2); amt = smooth(.47, .55, amt)
    c = photo
    for _ in range(5):   # the same block motion is applied again and again, as when key frames are gone
        c = sample(c, xx - big(fx * amt, b), yy - big(fy * amt, b), order=0)
    return mix(c, sat(c, 1.35), big(amt, b))
@pic("pixel-sorting", "pixel sorting; pixel sort")
def _():
    c = photo.copy(); l = luma(photo); m = (l > .30) & (l < .93) & (near < .5) & (M["cabin"] < .5)
    for x in range(0, W, 3):
        k = m[:, x]; e = np.flatnonzero(np.diff(np.r_[0, k.astype(int), 0]))
        for a, z in zip(e[::2], e[1::2]):
            for s in range(a, z, 330):
                t = min(s + 330, z)
                if t - s > 12: c[s:t, x:x + 3] = c[s:t, x][np.argsort(l[s:t, x])][:, None]
    return c
@pic("moire-one")
def _(): return photo * 1.3 * (.55 + .45 * smooth(-.3, .3, np.sin(xx * 2 * np.pi / 12)))[..., None]
@pic("moire", "moiré pattern; moire pattern; moiré", "moire-one")
def _():
    a = np.radians(3.2); u = xx * np.cos(a) + yy * np.sin(a)
    return PICS["moire-one"]() * (.40 + .60 * smooth(-.3, .3, np.sin(u * 2 * np.pi / 12.5)))[..., None] * 1.45


# ---------------------------------------------------------------- finding shapes
EDGE = luma(photo) + .45 * (photo[..., 0] - photo[..., 2])   # brightness plus warm/cool, so the fox stands out too
def sobel(l): return np.hypot(nd.sobel(l, 0), nd.sobel(l, 1))
@pic("edge-detection", "edge detection; Sobel operator; Sobel filter; Sobel edge detection; Sobel outline")
def _(): return np.repeat(np.clip(sobel(blur(EDGE, 2.2)) * 2.2, 0, 1)[..., None], 3, 2)
@pic("canny", "Canny edge detector; Canny edge detection")
def _():
    l = blur(EDGE, 3.4); gx, gy = nd.sobel(l, 1), nd.sobel(l, 0); g = np.hypot(gx, gy); n = np.maximum(g, 1e-6)
    a, b = [nd.map_coordinates(g, [yy + s * gy / n, xx + s * gx / n], order=1) for s in (1, -1)]
    thin = (g >= a) & (g >= b); lab, k = nd.label(thin & (g > .06), np.ones((3, 3))); strong = np.unique(lab[thin & (g > .17)])
    e = np.isin(lab, strong[strong > 0]); return np.repeat(np.clip(blur(nd.binary_dilation(e).astype(float), .7) * 1.2, 0, 1)[..., None], 3, 2)
@pic("laplacian", "Laplacian filter; Laplacian")
def _(): return np.repeat(np.clip(.5 + nd.gaussian_laplace(luma(photo), 2.4) * 22, 0, 1)[..., None], 3, 2)
@pic("emboss", "emboss filter; emboss; embossing effect")
def _():
    l = blur(luma(photo), 1.6); return np.repeat(np.clip(.5 + (l - np.roll(l, (-5, -5), (0, 1))) * -1.5, 0, 1)[..., None], 3, 2)
def shapes(): return ((np.maximum.reduce([M["fox"], M["tree"] * (yy < 790 * K), M["cabin"] * (photo.sum(2) < 1.55)]) > .5)).astype(float)
def bw(m): return np.repeat(blur(m, .8)[..., None], 3, 2)
BALL = np.hypot(*np.mgrid[-7:8, -7:8]) < 7.5
@pic("shapes")
def _(): return bw(shapes())
@pic("dilation", "morphological dilation; dilation", "shapes")
def _(): return bw(nd.binary_dilation(shapes() > 0, BALL) * 1.0)
@pic("erosion", "morphological erosion; erosion", "shapes")
def _(): return bw(nd.binary_erosion(shapes() > 0, BALL, border_value=1) * 1.0)

def regions():
    s = np.zeros((H, W), int); y = yy / K                                    # 0 forest
    s[y > SHORE] = 1; s[M["grass"] > .5] = 2; s[(M["mount"] > .5)] = 3; s[M["sky"] > .5] = 4
    s[(M["tree"] > .5)] = 5; s[M["cabin"] > .5] = 6; s[M["rock"] > .5] = 7; s[M["fox"] > .5] = 8
    return s
@pic("segmentation", "image segmentation; semantic segmentation; segmentation mask")
def _():
    col = np.array([rgb(h) for h in ("#2f8f6b", "#2f6fd6", "#9ccc4b", "#b9a5e8", "#8fd3ff", "#1f5f3f", "#c9577a", "#8c8f99", "#ff8a1f")])
    return mix(blur(col[regions()], .8), photo, .16)
@pic("object-detection", "object detection; bounding box")
def _():
    def f(d, s):
        for (a, b, c, e), col in (((192, 376, 716, 902), "#ff8a1f"), ((1108, 240, 1530, 664), "#38d1ff"), ((4, 4, 490, 786), "#7dff6b")):
            d.rounded_rectangle([a * K * s, b * K * s, c * K * s, e * K * s], 10 * s, outline=col, width=9 * s)
    return draw(photo * .8, f)
def depth():
    y = yy / K; d = np.where(y < SHORE, .62, np.interp(y, (SHORE, 780), (.60, .30)))
    d = mix(d, np.ones_like(d) * .80, M["mount"] * smooth(480, 380, y)); d = mix(d, np.ones_like(d), M["sky"])
    d = mix(d, np.interp(y, (650, 1024), (.42, .06)), M["grass"]); d = mix(d, np.full_like(d, .36), M["tree"] * (1 - M["fox"])); d = mix(d, np.full_like(d, .40), M["cabin"])
    d = mix(d, np.interp(y, (760, 1024), (.16, .04)), M["rock"]); return mix(d, np.full_like(d, .14), M["fox"])
@pic("depth-map", "depth map; depth texture; z-buffer; depth estimation; depth buffer; depth conditioning; monocular depth estimation")
def _(): return np.repeat(np.clip(1 - blur(depth(), .8), 0, 1)[..., None] ** 1.1, 3, 2)
@pic("atmospheric-perspective", "atmospheric perspective; aerial perspective; distance fog; fog effect; depth cueing; haze")
def _():
    d = blur(depth(), 1.2); a = 1 - np.exp(-np.maximum(d - .12, 0) * 3.4); a = np.where(d > .97, a * .93, a)
    return mix(photo, np.ones_like(photo) * np.array([.80, .86, .92]), a)


# ---------------------------------------------------------------- tone and color
@pic("invert", "color inversion; inverted colors; invert; negative image")
def _(): return 1 - photo
@pic("solarize", "solarization; solarize; Sabattier effect")
def _(): return scurve(np.where(photo > .5, 1 - photo, photo) * 2, 4)
@pic("sepia", "sepia tone; sepia")
def _(): return gmap(scurve(luma(photo), 3), "#1a0f06", "#6b4a2b", "#b98d5b", "#ecd2a4", "#fff3d8")
@pic("grayscale", "grayscale conversion; black and white; grayscale; monochrome style; achromatic; desaturation; monochrome photography; black and white photography; desaturated")
def _(): return gray(photo)
@pic("duotone", "duotone; duotone effect")
def _(): return gmap(scurve(lum_stretch(photo), 4), "#2a1170", "#ff9a6a")
@pic("tritone", "tritone")
def _(): return gmap(scurve(lum_stretch(photo), 4), "#062b3d", "#e2543a", "#fff1cf")
@pic("gradient-map", "gradient map; false color")
def _(): return gmap(lum_stretch(photo), "#0a0830", "#5a1a9a", "#e0356b", "#ff9a2a", "#fff7a0")
@pic("high-contrast", "contrast; high contrast; tonal contrast")
def _(): return scurve(photo, 11)
@pic("low-contrast", "low contrast; washed out; flat look; faded look; log footage; washed-out colors")
def _(): return sat(photo, .7) * .36 + .36
also("levels adjustment; curves adjustment; contrast stretching; levels; normalization; contrast stretch; histogram stretching", "plain", "low-contrast")
@pic("histogram-equalization", "histogram equalization", "low-contrast")
def _():
    c = PICS["low-contrast"](); l = luma(c); h, e = np.histogram(l, 512, (0, 1)); f = h.cumsum() / h.sum(); n = np.interp(l, e[1:], f)
    return np.clip(n[..., None] + (c - gray(c)) * 2.8, 0, 1)
@pic("blown-highlights", "highlight clipping; clipped highlights; blown highlights; blown-out highlights; blown out")
def _(): return np.clip(photo * np.interp(luma(photo), (0, .30, .62, 1), (1, 1.1, 1.75, 1.9))[..., None], 0, 1)
@pic("crushed-blacks", "crushed blacks; crushed shadows; shadow clipping")
def _(): return np.clip((photo - .34) / .62, 0, 1)
@pic("overexposed", "overexposed; overexposure; exposure; exposure value")
def _(): return srgb(lin(photo) * 5)
@pic("underexposed", "underexposed; underexposure")
def _(): return srgb(lin(photo) * .11)
also("auto exposure; exposure compensation", "plain", "underexposed")
def hdr(): l = luma(lin(photo)); return lin(photo) * (1 + 7 * smooth(.22, .95, l))[..., None] * np.interp(l, (0, .1), (.5, 1))[..., None]
@pic("clipped-scene")
def _(): return srgb(np.clip(hdr() * 1.55 - .02, 0, 1))
@pic("tone-mapping", "tone mapping; HDR tone mapping; ACES; HDR; high dynamic range; Reinhard tone mapping; HDR photography; bracketing; exposure bracketing", "clipped-scene")
def _():
    c = hdr() * .85; l = luma(c); b = blur(np.log(l + .01), 40); base = np.exp(b)
    m = l * (1 + l / 12) / (1 + l); m = m * (np.clip(l / base, .3, 3) ** .18)
    return sat(srgb(c / np.maximum(l, 1e-4)[..., None] * m[..., None]), 1.12)
@pic("saturation", "saturation; oversaturated; oversaturation; high saturation")
def _(): return sat(photo, 2.3)
@pic("muted", "muted colors; muted palette; muted; low saturation")
def _(): return sat(photo, .38)
@pic("dull")
def _(): return sat(photo, .62)
@pic("vibrance", "vibrance", "dull")
def _():
    c = PICS["dull"](); s = (c.max(2) - c.min(2)) / np.maximum(c.max(2), .01); k = 1 + 2.1 * (1 - s) ** 2
    return sat(c, 1) + (c - gray(c)) * (k - 1)[..., None]
@pic("selective-color", "selective color; color isolation; color splash; selective color effect")
def _(): return mix(gray(photo), sat(photo, 1.15), M["fox"])
def wb(r, g, b): return srgb(np.clip(lin(photo) * np.array([r, g, b]), 0, 1))
@pic("cool-cast", "cool white balance; cold white balance; cooling filter")
def _(): return wb(.48, .82, 1.45)
@pic("warm-cast", "warm white balance; warming filter; warm tone")
def _(): return wb(1.5, .95, .40)
also("white balance; color correction; auto white balance", "plain", "cool-cast")
also("color temperature", "warm-cast", "cool-cast")
@pic("green-cast", "color cast; tint shift")
def _(): return wb(.70, 1.18, .55)
@pic("hue-shift", "hue shift; hue rotation; hue; hue-rotate filter")
def _():
    a = np.asarray(to_img(photo).convert("HSV")).copy(); a[..., 0] = a[..., 0] + 100
    return from_img(Image.merge("HSV", [Image.fromarray(a[..., i]) for i in range(3)]).convert("RGB"))
@pic("teal-and-orange", "teal and orange; color grading; orange and teal; lookup table; LUT; color grade")
def _():
    c = scurve(photo, 4.5); l = luma(c); warm = smooth(-.02, .22, photo[..., 0] - photo[..., 2])
    t = mix(gmap(l, "#021d26", "#127c8c", "#c4f2ee"), gmap(l, "#1c0a02", "#d8702a", "#ffe6c4"), warm)
    return mix(c, t, .62)
@pic("bleach-bypass", "bleach bypass; skip bleach")
def _():
    l = gray(photo); c = sat(photo, .42); o = np.where(l < .5, 2 * l * c, 1 - 2 * (1 - l) * (1 - c)); return scurve(o, 3.5)
@pic("split-toning", "split toning; split tone")
def _():
    l = luma(photo); g = scurve(gray(photo) * .62 + photo * .38, 3.5)
    return np.clip(g + (1 - smooth(.15, .60, l))[..., None] * np.array([-.10, .02, .24]) + smooth(.42, .85, l)[..., None] * np.array([.16, .04, -.26]), 0, 1)
@pic("cross-processing", "cross processing; cross-processing; cross processed look")
def _():
    r = scurve(photo[..., 0], 8); g = scurve(photo[..., 1] ** .88, 6); b = .20 + .58 * photo[..., 2]; return sat(np.dstack([r, g, b]), 1.2)
@pic("infrared-look", "infrared photography; infrared film look; infrared; infrared style")
def _():
    veg = smooth(.02, .16, photo[..., 1] - photo[..., 2]) * smooth(.12, -.02, photo[..., 0] - photo[..., 1]) * (1 - M["fox"]); veg = np.maximum(veg, M["tree"] * smooth(500, 470, yy / K))
    l = luma(photo) * mix(np.ones((H, W)), np.full((H, W), .35), M["sky"] * smooth(.9, .6, luma(photo))); l = mix(l, np.clip(.45 + l * 1.25, 0, 1), veg)
    return gray(np.repeat(l[..., None], 3, 2)) + blur(veg, 14)[..., None] * .10
@pic("night-vision", "night vision; night vision effect")
def _():
    l = np.clip(luma(PICS["day-for-night"]()) * 3.0, 0, 1); l = l + blur(np.clip(l - .5, 0, 1), 20) + blur(rng(2).normal(size=(H, W)), 1.4) * .30; r = np.hypot(xx - W / 2, yy - H / 2)
    return np.clip(l, 0, 1)[..., None] * np.array([.25, 1, .35]) * (1 - .9 * smooth(380, 800, r))[..., None] * (.8 + .2 * np.sin(yy * np.pi / 4))[..., None]
@pic("sky-replacement", "sky replacement")
def _():
    s = gmap(np.clip(yy / (400 * K), 0, 1), "#38306f", "#8f4a8c", "#f07a5c", "#ffc27a"); n = sum(nd.gaussian_filter(rng(i).normal(size=(H, W)), (q, q * 7), mode="wrap") * q / 1.6 ** i for i, q in enumerate((26, 13, 7)))
    cl = smooth(-.3, 2.6, n / n.std()); s = s + cl[..., None] * np.array([.42, .20, .10])
    return mix(photo * np.array([1.03, .90, .92]), s, blur(np.maximum(M["sky"], (M["sky"] > .3)), .8))
# ---------------------------------------------------------------- layers, masks, blend modes
@pic("mirror", "horizontal flip; mirror effect; mirroring; flip; mirror image; sprite flip")
def _(): return photo[:, ::-1]
@pic("kaleidoscope", "kaleidoscope; kaleidoscope effect; radial symmetry; rotational symmetry")
def _():
    x, y = xx - W / 2, yy - H / 2; r = np.hypot(x, y); a = np.arctan2(y, x) + np.pi / 2; n = 2 * np.pi / 10; a = abs((a + n / 2) % n - n / 2)
    return sample(photo, 560 * K + r * np.sin(a + .15) * .95, 860 * K - r * np.cos(a + .15) * .80, mode="mirror")
@pic("symmetry", "symmetry; symmetrical balance; reflection symmetry; bilateral symmetry; symmetrical composition; formal balance")
def _():
    return sample(photo, 742 * K - abs(xx - W / 2) * .96, H - (H - yy) * .96)
@pic("swirl", "swirl; warp distortion; twirl distortion; swirl effect; twirl effect; image warping")
def _():
    x, y = xx - 720, yy - 480; r = np.hypot(x, y); a = 2.6 * smooth(560, 0, r)
    return sample(photo, 720 + x * np.cos(a) - y * np.sin(a), 480 + x * np.sin(a) + y * np.cos(a))
@pic("displacement", "displacement map effect; heat haze; distortion shader; displacement map; heat distortion; screen space distortion; wave distortion")
def _(): return sample(photo, xx + 17 * np.sin(yy / 21 + 1.6 * np.sin(xx / 130)), yy + 7 * np.sin(xx / 40 + yy / 60))
@pic("frost-off")
def _(): return panel(0)
def panel(b):
    im = Image.new("L", (W * 2, H * 2)); ImageDraw.Draw(im).rounded_rectangle([700, 330, 2180, 1590], 110, fill=255); m = np.asarray(im.resize((W, H), Image.LANCZOS)) / 255
    c = srgb(blur(lin(photo), b)) if b else photo; edge = np.clip(m - nd.grey_erosion(m, size=5), 0, 1); shade = photo * (1 - .35 * blur(m, 22) * (1 - m))[..., None]
    return mix(mix(shade, sat(c, 1.25 if b else 1) * .80 + .20, m), np.ones_like(photo), edge * .75)
@pic("frosted-glass", "frosted glass effect; glassmorphism; backdrop filter; backdrop blur; frosted glass; background blur effect", "frost-off")
def _(): return panel(26)
CHECK = np.where(((xx // 40 + yy // 40) % 2)[..., None] > 0, .82, .97) * np.ones(3)
@pic("background-removal", "background removal; transparent background; cutout; background remover; image cutout; alpha channel; clipping path; transparency")
def _(): return mix(CHECK, photo, M["fox"])
@pic("matte", "alpha mask; image mask; compositing matte; matte; mask; layer mask; alpha matte; luma matte; CSS mask; track matte")
def _(): return np.repeat(M["fox"][..., None], 3, 2)
OVAL = 1 - np.hypot((xx - 455 * K) / 400, (yy - 635 * K) / 330)
@pic("hard-mask", "hard edge; mask reveal; vector mask; clipping mask; clip-path")
def _(): return mix(np.ones_like(photo) * .95, photo, smooth(-.003, .003, OVAL))
@pic("feathering", "feathering; feather; feathered edge; soft edge", "hard-mask")
def _(): return mix(np.ones_like(photo) * .95, photo, smooth(-.30, .38, OVAL))

GREEN = np.array([.10, .72, .22])
def on_green(): return mix(np.ones_like(photo) * GREEN * (1.04 - .16 * np.hypot((xx - 720) / W, (yy - 480) / H))[..., None], photo, near)
@pic("green-screen")
def _(): return on_green()
@pic("chroma-key", "chroma key; green screen; keying; chroma keying; compositing; green screen compositing", "green-screen")
def _():
    c = on_green(); g = c[..., 1] - np.maximum(c[..., 0], c[..., 2]); a = 1 - smooth(.10, .34, g); c = c.copy(); c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) + .04)
    return mix(PICS["sky-replacement"](), c * np.array([1.02, .93, .92]), np.maximum(a * nd.maximum_filter(near, 5), near * (g < .1)))
@pic("spill")
def _():
    e = np.clip(blur(1 - M["fox"], 16) * 1.5, 0, 1) * M["fox"]; c = mix(photo, photo * .55 + GREEN * .50, e * .9)
    return mix(photo, c, M["fox"])
also("green spill; color spill; edge fringing", "spill", "plain"); also("spill suppression; despill", "plain", "spill")
@pic("ghosting", "ghosting effect; ghosting; ghost trail; motion trail; afterimage effect; multiple exposure; stroboscopic effect")
def _():
    out = photo.copy()
    for dx, a in ((560, .20), (420, .32), (280, .46), (140, .62)):
        m = np.roll(M["fox"], dx, 1); m[:, :dx] = 0; out = mix(out, np.roll(photo, dx, 1), m * a)
    return mix(out, photo, M["fox"])
@pic("double-exposure", "double exposure; double exposure effect")
def _():   # two shots on one piece of film: their light adds up
    m = np.clip(sample(M["fox"], (xx - 330) / 1.75 + 300, (yy - 960) / 1.75 + 880, "constant"), 0, 1); f = sample(photo, (xx - 330) / 1.75 + 300, (yy - 960) / 1.75 + 880)
    trees = sample(photo, xx * .35 - 4, yy * .35 + 60, "mirror"); return srgb(lin(sat(f, .8)) * .85 * m[..., None] + lin(sat(trees, .75)) * (.16 + .42 * m)[..., None])

@pic("picture-in-picture", "picture in picture; inset image; picture-in-picture")
def _():
    s = from_img(to_img(crop(photo, 500, 370, 270)).resize((504, 336), Image.LANCZOS)); im = Image.new("L", (1008, 672)); ImageDraw.Draw(im).rounded_rectangle([0, 0, 1007, 671], 56, fill=255)
    m = np.zeros((H, W)); m[H - 384:H - 48, W - 552:W - 48] = np.asarray(im.resize((504, 336), Image.LANCZOS)) / 255; c = photo * (1 - .5 * blur(m, 22))[..., None]; t = c.copy(); t[H - 384:H - 48, W - 552:W - 48] = s
    return mix(c, t, m)
@pic("split-screen", "split screen; diptych; split-screen")
def _():
    a, b = crop(photo, 380, 330, 540), crop(photo, 960, 215, 570); out = np.zeros_like(photo); out[:, :714] = a[:, 200:914]; out[:, 726:] = b[:, 363:1077]; return out

@pic("inpaint-hole")
def _(): return mix(photo, np.ones_like(photo) * .5, holes())
def holes(): return np.clip(sum(smooth(1.02, .98, np.hypot((xx - x * K) / a, (yy - y * K) / b)) for x, y, a, b in ((1200, 108, 118, 52), (1232, 240, 122, 52))), 0, 1)
@pic("inpainted", "inpainting; generative fill; image inpainting; masked editing; content-aware fill; object removal", "inpaint-hole")
def _():
    clean = (M["sky"] > .99) & (photo[..., 0] < .66) & (holes() < .01) & (xx > 480); u, v = xx / W, yy / H
    A = np.stack([np.ones_like(u), u, v, u * v, u * u, v * v], -1); m = nd.binary_dilation(holes() > .01, iterations=8)
    f = A @ np.linalg.lstsq(A[clean][::7], photo[clean][::7], rcond=None)[0]   # learn the smooth sky from the clean parts
    return mix(photo, f, np.clip(blur(m * 1.0, 4), 0, 1))
@pic("outpaint-start")
def _():
    m = np.zeros((H, W)); m[150:810, 225:1215] = 1; return mix(CHECK * .55, photo, m)
also("outpainting; image extension; uncrop", "plain", "outpaint-start")

DISCS = [(210, "#000000"), (550, "#808080"), (890, "#f07a1e"), (1230, "#ffffff")]
def blend(f):
    out = photo
    for x, h in DISCS: out = mix(out, np.clip(f(photo, np.ones_like(photo) * rgb(h)), 0, 1), smooth(1, -1, np.hypot(xx - x, yy - 480) - 160))
    return out
SOFT = lambda b, s: np.where(s <= .5, b - (1 - 2 * s) * b * (1 - b), b + (2 * s - 1) * (np.where(b <= .25, ((16 * b - 12) * b + 4) * b, np.sqrt(b)) - b))
HARD = lambda b, s: np.where(s <= .5, 2 * b * s, 1 - 2 * (1 - b) * (1 - s))
MODES = {
    "normal": ("", lambda b, s: s),
    "multiply": ("multiply blend; multiply blend mode; blend mode; multiply; CSS blend mode", lambda b, s: b * s),
    "screen": ("screen blend; screen blend mode; screen", lambda b, s: 1 - (1 - b) * (1 - s)),
    "overlay": ("overlay blend; overlay blend mode", lambda b, s: HARD(s, b)),
    "soft-light": ("soft light blend; soft light blend mode; soft light", SOFT),
    "hard-light": ("hard light blend; hard light blend mode; hard light", HARD),
    "difference": ("difference blend; difference blend mode", lambda b, s: abs(b - s)),
    "additive": ("additive blending; additive blend mode; linear dodge; additive blend", lambda b, s: b + s),
    "color-dodge": ("color dodge; color dodge blend; color dodge blend mode", lambda b, s: np.where(s >= 1, 1, b / np.maximum(1 - s, 1e-3))),
    "color-burn": ("color burn; color burn blend; color burn blend mode", lambda b, s: np.where(s <= 0, 0, 1 - (1 - b) / np.maximum(s, 1e-3))),
    "darken": ("darken blend; darken blend mode; darken", np.minimum),
    "lighten": ("lighten blend; lighten blend mode; lighten", np.maximum),
    "alpha-blending": ("alpha blending; opacity; semi-transparency", lambda b, s: (b + s) / 2),
}
for k, (t, f) in MODES.items():
    s = k if k == "alpha-blending" else "blend-" + k
    def g(f=f): return blend(f)
    pic(s, t, "blend-normal")(g)


# ---------------------------------------------------------------- composition
LINE = (255, 255, 255, 235)
def lines(c, segs, w=5, col=LINE):
    def f(d, s):
        for seg in segs: d.line([(x * s, y * s) for x, y in seg], fill=col, width=int(w * s), joint="curve")
    return draw(c, f)
@pic("centered", "centered composition; central composition; centred composition; symmetrical framing", "thirds-view")
def _(): return crop(photo, 0, 330, 1000)
@pic("thirds-view")
def _(): return crop(photo, 224, 192, 1248)
@pic("rule-of-thirds", "rule of thirds; rule of thirds grid; camera grid", "centered")
def _():
    c = lines(crop(photo, 224, 192, 1248), [[(W * k / 3, 0), (W * k / 3, H)] for k in (1, 2)] + [[(0, H * k / 3), (W, H * k / 3)] for k in (1, 2)])
    return draw(c, lambda d, s: d.ellipse([(W / 3 - 26) * s, (H / 3 - 26) * s, (W / 3 + 26) * s, (H / 3 + 26) * s], outline="#ff8a1f", width=9 * s))
G = (5 ** .5 - 1) / 2
def spiral():
    x, y, w, h = 0., 0., 1., 1.; segs, arc = [], []; t = np.linspace(0, np.pi / 2, 40)
    # squares are cut off right, bottom... of a golden rectangle, stretched to the frame; the eye ends up left of the middle, high
    for i in range(9):
        k = i % 4
        if k == 0:   # cut right
            s = w * G; cx, cy = x + w - s, y; segs.append([(x + w - s, y), (x + w - s, y + h)]); arc += [(cx + s * np.cos(a), cy + h * np.sin(a)) for a in t]; w -= s
        elif k == 1: # cut bottom
            s = h * G; cx, cy = x + w, y + h - s; segs.append([(x, y + h - s), (x + w, y + h - s)]); arc += [(cx - w * np.sin(a), cy + s * np.cos(a)) for a in t]; h -= s
        elif k == 2: # cut left
            s = w * G; cx, cy = x + s, y + h; segs.append([(x + s, y), (x + s, y + h)]); arc += [(cx - s * np.cos(a), cy - h * np.sin(a)) for a in t]; x += s; w -= s
        else:        # cut top
            s = h * G; cx, cy = x, y + s; segs.append([(x, y + s), (x + w, y + s)]); arc += [(cx + w * np.sin(a), cy - s * np.cos(a)) for a in t]; y += s; h -= s
    f = lambda q: [(a * W, b * H) for a, b in q]
    return [f(s) for s in segs], f(arc), (x + w / 2, y + h / 2)
@pic("golden-view")
def _():
    ex, ey = spiral()[2]; w = 1130; return crop(photo, 628 - ex * w, 478 - ey * w / 1.5, w)
@pic("golden-ratio", "golden ratio; golden spiral; golden rectangle; Fibonacci spiral; golden section", "golden-view")
def _():
    segs, arc, _ = spiral(); return lines(lines(PICS["golden-view"](), segs, 3, (255, 255, 255, 190)), [arc], 8, "#ffc53d")
@pic("leading-lines", "leading lines; leading line")
def _():
    c = photo * .72; c = mix(c, photo, blur(M["fox"], 5))
    segs = [[(1525, 420), (1114, 478), (745, 530)], [(1530, 650), (1150, 662), (930, 722), (655, 782)], [(1240, 581), (690, 581)]]
    def f(d, s):
        for g in segs:
            p = [(x * K * s, y * K * s) for x, y in g]; d.line(p, fill="#ffc53d", width=9 * s, joint="curve")
            (a, b), (x, y) = p[-2], p[-1]; t = np.arctan2(y - b, x - a); r = 34 * s
            d.polygon([(x + r * .5 * np.cos(t), y + r * .5 * np.sin(t))] + [(x - r * np.cos(t + q), y - r * np.sin(t + q)) for q in (.5, -.5)], fill="#ffc53d")
    return draw(c, f)
@pic("negative-space", "negative space; minimalist composition; minimalist photography")
def _():
    bg = gmap(np.clip(yy / H, 0, 1), "#b9cfdf", "#d3dfe6", "#e9ecea"); return mix(bg, photo, near)
@pic("tight-headroom")
def _(): return crop(photo, 330, 392, 640)
@pic("headroom", "headroom; head room", "tight-headroom")
def _():
    c = crop(photo, 330, 292, 640); s = W / 640; x = (615 - 330) * s; y = (383 - 292) * s
    return lines(c, [[(x - 90, 8), (x + 90, 8)], [(x - 90, y), (x + 90, y)], [(x, 8), (x, y)]], 7, "#ffc53d")
@pic("no-lead-room")
def _(): return crop(photo, 0, 330, 730)
@pic("lead-room", "lead room; nose room; looking room; looking space; lead space", "no-lead-room")
def _():
    c = crop(photo, 400, 330, 730); s = W / 730; y = (505 - 330) * s; a, b = (740 - 400) * s, W - 50
    return lines(c, [[(a, y), (b, y)], [(b - 34, y - 26), (b, y), (b - 34, y + 26)]], 8, "#ffc53d")
@pic("framing", "frame within a frame; framing; natural framing; natural frame; foreground framing")
def _():
    c = photo.copy(); r = np.where(yy < 420, np.hypot((xx - 700) / 610, (yy - 420) / 370), abs(xx - 700) / 610); m = smooth(1.0, 1.012, np.where(yy > 890, 2, r))
    n = nd.gaussian_filter(rng(3).normal(size=(H, W)), (60, 2)); n /= n.std()
    wall = np.array([.13, .085, .06]) * (1 + .13 * n)[..., None]; rim = np.exp(-((r - 1.02) / .022) ** 2) * (yy < 890)
    return mix(c, wall + rim[..., None] * np.array([.30, .20, .13]), m)
@pic("dutch-angle", "Dutch angle; canted angle; Dutch tilt")
def _():
    a = np.radians(15); x, y = (xx - 720) * .70, (yy - 480) * .70; return sample(photo, 640 + x * np.cos(a) - y * np.sin(a), 520 + x * np.sin(a) + y * np.cos(a))
def bars(x0, y0, x1, y1, dim=0.0):
    m = ((xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1)) * 1.0; return mix(photo * dim, photo, m)
@pic("letterboxing", "letterboxing; letterbox; widescreen; cinematic bars; cinematic aspect ratio; black bars")
def _(): return bars(0, 178, W, H - 178)
@pic("pillarboxing", "pillarboxing; pillarbox")
def _(): return bars(180, 0, W - 180, H)
@pic("aspect-ratio", "aspect ratio; square crop; 1:1 aspect ratio")
def _():
    x0, x1 = 60, 60 + 900; c = bars(x0, 30, x1, 930, .22); return lines(c, [[(x0, 30), (x1, 30), (x1, 930), (x0, 930), (x0, 30), (x1, 30)]], 7)
@pic("crop", "crop; cropping; image cropping; tight crop; reframing")
def _(): return crop(photo, 330, 330, 560)
@pic("crop-close", "close-up; close-up shot; close up")
def _():
    c = crop(photo, 500, 372, 250); return np.clip(c + (c - blur(c, 4)) * .8, 0, 1)
also("wide shot; establishing shot; long shot", "plain", "crop-close")
@pic("medium-shot", "medium shot; mid shot", "crop-close")
def _(): return crop(photo, 330, 335, 520)
@pic("foreground-layers", "foreground; foreground, midground and background; layering; depth layering; foreground midground background; planes of depth")
def _():
    s = regions(); g = np.select([(s >= 7), np.isin(s, (2, 5, 6))], [0, 1], 2); g = np.where((s == 5) | (s == 6) | (s == 2) | (s == 1), 1, g)
    col = np.array([rgb("#ff8a1f"), rgb("#3ecf8e"), rgb("#4b7bff")])[g]; return mix(gray(photo) * .55 + .1, blur(col, 1), .55) + (gray(photo) - .45) * .35


if __name__ == "__main__":
    args = sys.argv[1:]; todo = list(PICS); OUT.mkdir(parents=True, exist_ok=True)
    stamp = Path("/tmp/vocab/photo_work/done"); stamp.mkdir(parents=True, exist_ok=True)
    if args and "/" in args[0]: a, b = map(int, args[0].split("/")); todo = todo[a - 1::b]
    elif args: todo = args
    start = time.time()
    for s in todo:
        if time.time() - start > 50: print("stopped after 50 s, run again for the rest"); break
        f = PICS[s]; h = hashlib.md5((inspect.getsource(f) + repr(f.__defaults__ and s)).encode()).hexdigest(); p = OUT / f"{s}.png"
        if not args[0:1] == todo[0:1] and p.exists() and (stamp / s).exists() and (stamp / s).read_text() == h: continue
        try: im = to_img(f())
        except Exception as e: print("FAILED", s, repr(e)); continue
        assert im.size == (W, H), s
        im.save(p, compress_level=4); (stamp / s).write_text(h)
