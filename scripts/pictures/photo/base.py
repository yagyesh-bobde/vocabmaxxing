"""Shared parts for the photo pictures: the reference, hand-made masks, small helpers."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

HERE = Path(__file__).parent
OUT = Path("/tmp/vocab/pics/photo")
W, H = 1440, 960
K = W / 1536  # shapes below are in reference pixels (1536 wide)

photo = np.asarray(Image.open(HERE / "reference.jpg").convert("RGB").resize((W, H), Image.LANCZOS)) / 255.0
yy, xx = np.mgrid[0:H, 0:W].astype(float)


def lin(c): return np.where(c <= .04045, c / 12.92, ((np.maximum(c, 0) + .055) / 1.055) ** 2.4)
def srgb(c):
    c = np.maximum(c, 0)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
def luma(c): return c @ np.array([.2126, .7152, .0722])
def gray(c): return np.repeat(luma(c)[..., None], 3, 2)
def blur(c, s): return nd.gaussian_filter(c, (s, s, 0) if c.ndim == 3 else s, mode="nearest")
def mix(a, b, m): return a + (b - a) * (m[..., None] if np.ndim(m) == 2 and max(np.ndim(a), np.ndim(b)) == 3 else m)
def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255
def sat(c, k): return gray(c) + (c - gray(c)) * k


def sample(c, x, y, mode="nearest", order=1):
    """Read picture c at positions x, y."""
    if c.ndim == 2: return nd.map_coordinates(c, [y, x], order=order, mode=mode)
    return np.dstack([nd.map_coordinates(c[..., i], [y, x], order=order, mode=mode) for i in range(3)])


def to_img(c): return Image.fromarray((np.clip(c, 0, 1) * 255 + .5).astype(np.uint8))
def from_img(im): return np.asarray(im.convert("RGB")) / 255.0


def crop(c, x0, y0, w):
    """A 3:2 crop in reference pixels, blown up to the full frame."""
    b = [v * K for v in (x0, y0, x0 + w, y0 + w / 1.5)]
    return from_img(to_img(c).resize((W, H), Image.LANCZOS, box=b))


def poly(pts, soft=0):
    im = Image.new("L", (W * 2, H * 2))
    ImageDraw.Draw(im).polygon([(x * K * 2, y * K * 2) for x, y in pts], fill=255)
    m = np.asarray(im.resize((W, H), Image.LANCZOS)) / 255.0
    return blur(m, soft) if soft else m


def guided(m, r=9, eps=1e-4):
    """Guided filter: snaps a rough mask to the real edges (fur, needles) in the photo."""
    box = lambda a: nd.uniform_filter(a, (r * 2 + 1, r * 2 + 1) + (0,) * (a.ndim - 2))
    I, mi, mp = photo, box(photo), box(m)
    cov = box(I * m[..., None]) - mi * mp[..., None]
    S = box(I[..., :, None] * I[..., None, :]) - mi[..., :, None] * mi[..., None, :] + eps * np.eye(3)
    a = np.linalg.solve(S, cov[..., None])[..., 0]
    b = mp - (a * mi).sum(-1)
    return np.clip((box(a) * I).sum(-1) + box(b), 0, 1)


FOX = [(200,890),(198,862),(206,828),(222,795),(240,770),(262,752),(290,738),(330,727),(370,724),(404,729),(406,700),
       (410,665),(422,632),(436,600),(458,573),(484,552),(508,535),(524,505),(536,470),(552,445),(575,425),(585,410),
       (598,391),(615,383),(624,390),(631,412),(650,404),(669,394),(670,408),(663,432),(673,447),(677,470),(690,485),
       (707,500),(709,510),(702,520),(688,526),(668,524),(652,521),(650,545),(650,570),(645,598),(630,626),(607,650),
       (601,665),(600,700),(605,740),(612,770),(630,780),(634,792),(622,797),(608,798),(606,803),(585,804),(566,795),
       (558,772),(545,775),(540,790),(520,796),(490,794),(478,786),(450,788),(415,790),(385,800),(350,815),(320,832),
       (295,858),(270,874),(235,888),(205,896)]
ROCK = [(0,1024),(0,985),(60,945),(120,905),(180,868),(215,845),(330,812),(430,786),(560,775),(640,758),(700,762),
        (770,778),(850,805),(930,830),(985,865),(1030,905),(1062,945),(1075,985),(1070,1024)]
CABIN = [(1114,472),(1235,398),(1345,330),(1373,325),(1373,275),(1367,262),(1400,247),(1433,247),(1462,262),(1457,310),
         (1536,293),(1536,660),(1250,650),(1150,655),(1150,490),(1122,487)]
MOUNT = [(430,378),(500,345),(600,315),(700,275),(800,236),(862,208),(945,222),(1010,253),(1100,264),(1180,295),
         (1330,333),(1345,345),(1235,400),(1140,455),(1140,470),(430,470)]
SHORE = 580  # y where the lake begins
GRASS = [(720,770),(800,745),(950,712),(1060,680),(1150,655),(1300,650),(1536,655),(1536,1024),(700,1024)]
GRASSL = [(0,800),(60,775),(130,768),(200,775),(270,740),(300,1024),(0,1024)]


def build():
    lum = luma(photo)
    fox0 = poly(FOX)
    core = poly(FOX, 0)
    # sure inside / sure outside, and let the guided filter decide the furry strip between
    inside = nd.binary_erosion(core > .5, iterations=7)
    outside = ~nd.binary_dilation(core > .5, iterations=9)
    fox = guided(fox0, 8, 2e-4)
    fox = np.where(inside, 1, np.where(outside, 0, smooth(.12, .88, fox)))
    rock = guided(poly(ROCK), 5, 1e-3)
    rock = np.maximum(rock * (nd.binary_dilation(poly(ROCK) > .5, iterations=6)), nd.binary_erosion(poly(ROCK) > .5, iterations=8, border_value=1))
    cabin = guided(poly(CABIN), 4, 1e-3)
    cabin = np.where(nd.binary_erosion(poly(CABIN) > .5, iterations=6, border_value=1), 1, cabin * nd.binary_dilation(poly(CABIN) > .5, iterations=6))
    # trees: the needles and trunks on the left are not blue, the sky, hills and lake behind them are
    x, y = xx / K, yy / K
    warm = photo[..., 0] - photo[..., 2] + .10
    region = (x < 485) & (y < 790) & ~((x > 345) & (y > 525))
    tree = smooth(.0, .12, warm) * region
    tree = tree * np.where(y > 480, smooth(10, 0, np.min([abs(x - 97 - (y - 600) * 0) - 18, abs(x - 188) - 14, abs(x - 312) - 20], 0)), 1)
    tree = np.maximum(tree, smooth(.42, .30, lum) * region * (y < 480))
    sky = np.clip(1 - np.maximum.reduce([tree, cabin, poly(MOUNT), fox]), 0, 1) * smooth(400, 330, y + np.maximum(0, x - 430) * 0)
    return dict(fox=fox, rock=np.clip(rock, 0, 1), cabin=cabin, tree=np.clip(tree, 0, 1), sky=sky,
                grass=np.clip(poly(GRASS, 2) + poly(GRASSL, 2), 0, 1), mount=poly(MOUNT, 1))


_cache = Path("/tmp/vocab/photo_work/masks.npz")
def masks():
    if not _cache.exists() or _cache.stat().st_mtime < Path(__file__).stat().st_mtime:
        _cache.parent.mkdir(parents=True, exist_ok=True)
        np.savez(_cache, **{k: v.astype(np.float32) for k, v in build().items()})
    z = np.load(_cache)
    return {k: z[k].astype(float) for k in z}


M = masks()
near = np.maximum(M["fox"], M["rock"])  # the subject layer


def fill(c, hole, s=(6, 14, 34, 80, 180)):
    """Paint over a hole with colors from around it (for clean backgrounds)."""
    keep, out, done = 1 - hole, c * (1 - hole)[..., None], 1 - hole
    for r in s:
        w = blur(keep, r)
        est = blur(c * keep[..., None], r) / np.maximum(w, 1e-4)[..., None]
        a = (1 - done) * smooth(.02, .25, w)
        out, done = out + est * a[..., None], done + a
    return out / np.maximum(done, 1e-3)[..., None]


def disc(c, r):
    """Round lens blur."""
    r = int(r); n = 2 * r + 1
    a, b = np.mgrid[-r:r + 1, -r:r + 1]
    k = (a * a + b * b <= r * r).astype(float); k /= k.sum()
    from scipy.signal import fftconvolve
    p = np.pad(c, ((r, r), (r, r), (0, 0))[:c.ndim], mode="edge")
    if c.ndim == 2: return fftconvolve(p, k, "valid")
    return np.dstack([fftconvolve(p[..., i], k, "valid") for i in range(3)])
