"""Color pictures: one shared poster, a color wheel, a room, pencils, swatches. Run: python color.py  (needs Google Chrome)."""
import colorsys, math
import numpy as np
from PIL import Image
from shots import scene, also, run

CSS = """.s{background:#f5f1e8;color:#1c1d22;font-family:'Avenir Next'} svg{position:absolute;inset:0;width:1440px;height:960px}
.c{position:absolute;inset:0;display:flex;align-items:center;justify-content:center}"""
svg = lambda s: f'<svg viewBox="0 0 1440 960">{s}</svg>'
def hsl(h, s, l): return "#%02x%02x%02x" % tuple(round(v * 255) for v in colorsys.hls_to_rgb(h % 360 / 360, l / 100, s / 100))
def hx(c): return [int(c[i:i + 2], 16) for i in (1, 3, 5)]
def mixc(a, b, t): return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(hx(a), hx(b)))
def gray(c): r, g, b = hx(c); v = round((.2126 * (r / 255) ** 2.2 + .7152 * (g / 255) ** 2.2 + .0722 * (b / 255) ** 2.2) ** (1 / 2.2) * 255); return "#%02x%02x%02x" % (v, v, v)

# ---- the poster: sky, sun, three hills, a boat
def poster(sky, sun, h1, h2, h3, boat, extra=""):
    return svg(f'<rect width=1440 height=960 fill="{sky}"/><circle cx=960 cy=330 r=190 fill="{sun}"/>'
        f'<path d="M0 560 C 160 380 300 330 430 400 S 700 640 860 560 S 1200 390 1440 520 V960 H0Z" fill="{h1}"/>'
        f'<path d="M0 700 C 240 560 420 620 640 690 S 1120 730 1440 600 V960 H0Z" fill="{h2}"/><path d="M0 830 C 300 750 620 800 860 830 S 1240 850 1440 790 V960 H0Z" fill="{h3}"/>'
        f'<path d="M330 742 H590 L545 806 H375Z M452 480 V722 H330Z M472 530 V722 H575Z" fill="{boat}"/>{extra}')
def wheel(cx, cy, r, hues, on=True):
    s = f'<circle cx={cx} cy={cy} r={r + 26} fill="#fffdf8"/>'
    for k in range(12):
        a, b = [math.radians(k * 30 + d - 90) for d in (-15, 15)]; c = hsl(k * 30, 78, 54) if on else "#c4c0b8"
        s += f'<path d="M{cx} {cy} L{cx + r * math.cos(a):.1f} {cy + r * math.sin(a):.1f} A{r} {r} 0 0 1 {cx + r * math.cos(b):.1f} {cy + r * math.sin(b):.1f}Z" fill="{c}" stroke="#fffdf8" stroke-width=3 />'
    s += f'<circle cx={cx} cy={cy} r={r * .42} fill="#fffdf8"/>'; pts = [(cx + r * .74 * math.cos(math.radians(h - 90)), cy + r * .74 * math.sin(math.radians(h - 90))) for h in hues]
    if len(pts) > 1: s += f'<polygon points="{" ".join(f"{x:.1f},{y:.1f}" for x, y in pts)}" fill="none" stroke="#1c1d22" stroke-width=7 stroke-linejoin=round />'
    return s + "".join(f'<circle cx="{x:.1f}" cy="{y:.1f}" r=17 fill="#fff" stroke="#1c1d22" stroke-width=8 />' for x, y in pts)
WX, WY, WR = 1210, 735, 160
def scheme(a, b, c, d): return [hsl(a, 62, 86), hsl(b, 88, 56), hsl(a, 50, 66), hsl(c, 62, 46), hsl(a, 62, 24), hsl(d, 88, 52)]
G0 = [gray(c) for c in scheme(210, 30, 210, 30)]
scene("poster-gray", poster(*G0, wheel(WX, WY, WR, [], False)))
for slug, terms, cols, hues in (
    ("complementary", "complementary colors; complementary", (210, 30, 210, 30), (210, 30)), ("analogous", "analogous colors; analogous", (210, 180, 240, 180), (180, 210, 240)),
    ("triadic", "triadic scheme; triadic colors; triadic", (270, 30, 150, 30), (30, 150, 270)), ("split-complementary", "split complementary; split-complementary; split complementary scheme", (210, 60, 210, 0), (210, 0, 60)),
    ("tetradic", "tetradic scheme; double complementary; tetradic", (210, 30, 270, 90), (30, 90, 210, 270)), ("square-scheme", "square color scheme", (210, 30, 120, 300), (30, 120, 210, 300)),
    ("near-complementary", "near complementary", (210, 60, 210, 60), (210, 60)), ("accented-analogous", "accented analogous", (210, 30, 240, 30), (180, 210, 240, 30))):
    p = scheme(*cols)
    if slug == "accented-analogous": p[2] = hsl(180, 50, 62)
    scene("color-" + slug, poster(*p, wheel(WX, WY, WR, sorted(hues))), terms, "poster-gray")
mono = [hsl(210, 60, 90), hsl(210, 70, 97), hsl(210, 55, 70), hsl(210, 58, 50), hsl(210, 64, 25), hsl(210, 70, 14)]
scene("color-monochromatic", poster(*mono, wheel(WX, WY, WR, [210])), "monochromatic; monochromatic scheme; monochrome tint", "poster-gray")

BASE = ["#8ecae6", "#ffb703", "#6bbf7b", "#2a8f62", "#1d4e4f", "#e63946"]
scene("poster", poster(*BASE))
def pal(slug, cols, terms, before="poster"): scene("palette-" + slug, poster(*cols), terms, before)
each = lambda f: [f(c) for c in BASE]
def shift(c, dh=0, ks=1, dl=0): r, g, b = [v / 255 for v in hx(c)]; h, l, s = colorsys.rgb_to_hls(r, g, b); return hsl(h * 360 + dh, min(100, s * ks * 100), max(0, min(100, l * 100 + dl)))
pal("tint", each(lambda c: mixc(c, "#ffffff", .55)), "tint"); pal("shade", each(lambda c: mixc(c, "#000000", .52)), "shade"); pal("tone", each(lambda c: mixc(c, "#808080", .55)), "tone")
pal("discord", ["#ff2fa0", "#7dff00", "#ff6a00", "#7a00ff", "#00a890", "#ffe600"], "color discord", "palette-harmony"); pal("harmony", ["#f3dfc1", "#ee9b4b", "#9db5b2", "#5b8a8a", "#2c4a52", "#c8553d"], "color harmony", "palette-discord")
pal("pastel", ["#d8ecf8", "#fff0bf", "#cdebd0", "#b7d9ea", "#c9bfe8", "#f9c3cf"], "pastel palette; pastel colors; pastel")
pal("neon", ["#0d0630", "#f9ff21", "#ff1fb4", "#00f0ff", "#2b0a6b", "#39ff14"], "neon palette; neon colors; fluorescent color; neon")
pal("earth", ["#ead9bd", "#cf8a3a", "#b08a5b", "#7d6a3a", "#4a3a26", "#a2452c"], "earth tones"); pal("jewel", ["#1b3a8a", "#e0a21b", "#6a1f8a", "#0b7a55", "#0a2a4a", "#a8123e"], "jewel tones")
pal("autumn", ["#f6e2bd", "#e8a02c", "#cf6a2a", "#96391f", "#4e2517", "#7f1d1d"], "autumnal palette; autumn colors")
pal("nautical", ["#f4f1e8", "#d9b36a", "#5f86ad", "#24508a", "#10264d", "#c8202f"], "nautical palette"); pal("candy", ["#ffd6ec", "#ffe45e", "#ff8fc7", "#7fd8ff", "#b18cff", "#ff4f8b"], "candy colors")
pal("synthwave", ["#24104f", "#ff7a3d", "#8a1f9e", "#e0218a", "#120733", "#21e6ff"], "synthwave palette"); pal("vaporwave", ["#ffc9f0", "#fff6a8", "#8fe8f0", "#b69cff", "#6a5acd", "#ff71ce"], "vaporwave palette")
pal("game-boy", ["#9bbc0f", "#8bac0f", "#8bac0f", "#306230", "#0f380f", "#0f380f"], "Game Boy palette"); pal("cga", ["#55ffff", "#ffffff", "#ff55ff", "#000000", "#ff55ff", "#ffffff"], "CGA palette")
pal("warm", ["#ffe2b8", "#ffb703", "#fb8a3c", "#e2552c", "#8a2318", "#c1121f"], "warm colors; warm palette", "palette-cool"); pal("cool", ["#d3ecf7", "#e9fbff", "#7cc3dc", "#3a86c0", "#1b3f73", "#5a4fb0"], "cool colors; cool palette", "palette-warm")
pal("warm-cool", ["#2f6fa8", "#ff9d2e", "#5b9ac4", "#215a8c", "#0f2f52", "#ff5a2a"], "warm cool contrast; color temperature contrast", "palette-cool")
pal("high-contrast", ["#ffffff", "#ffd400", "#111111", "#ffffff", "#111111", "#e10600"], "high contrast palette", "palette-low-contrast"); pal("low-contrast", ["#cfd3d6", "#dcdad2", "#c2c9cb", "#b7c0c2", "#aab4b7", "#c9bdb9"], "low contrast palette", "palette-high-contrast")
pal("hue-shift", each(lambda c: shift(c, 120)), "hue; hue rotate"); pal("light", each(lambda c: shift(c, dl=22)), "lightness"); pal("gray", each(gray), "color value; achromatic; luminance")
pal("dull", each(lambda c: shift(c, ks=.22)), "desaturated look"); also("chroma; colorfulness; vivid colors", "poster", "palette-dull")
pal("dark-mode", ["#14181f", "#f2c14e", "#2a3340", "#1f2630", "#0d1015", "#ef6f6c"], "dark mode palette")

# ---- big color wheel (painter's: red, yellow, blue)
RYB = ["#e4261f", "#ee5a24", "#f58a1f", "#fbb11c", "#fbe324", "#a5cc3a", "#2f9e48", "#1c8f93", "#1f5fbf", "#4b3fae", "#7a2f9e", "#b3246b"]
def big(on):
    s = ""
    for k, c in enumerate(RYB):
        a, b = [math.radians(k * 30 + d - 90) for d in (-15, 15)]; r = 420 if k in on else 385; q = c if k in on else mixc(gray(c), "#e4dfd4", .72)
        s += f'<path d="M720 480 L{720 + r * math.cos(a):.1f} {480 + r * math.sin(a):.1f} A{r} {r} 0 0 1 {720 + r * math.cos(b):.1f} {480 + r * math.sin(b):.1f}Z" fill="{q}" stroke="#f5f1e8" stroke-width=8 />'
    return svg(s + '<circle cx=720 cy=480 r=130 fill="#f5f1e8"/>')
scene("wheel-gray", big([])); scene("wheel", big(range(12)), "color wheel", "wheel-gray")
for n, t, on in (("primary", "primary colors", (0, 4, 8)), ("secondary", "secondary colors", (2, 6, 10)), ("tertiary", "tertiary colors", (1, 3, 5, 7, 9, 11))): scene("wheel-" + n, big(on), t, "wheel")

# ---- mixing
def circles(d, cols, bg, mode): return f'<div style="position:absolute;inset:0;background:{bg};isolation:isolate">' + "".join(f'<div style="position:absolute;width:400px;height:400px;border-radius:50%;left:{520 + d * math.cos(a):.0f}px;top:{(300 if d < 300 else 345) + d * math.sin(a) * (1 if d < 300 else .78):.0f}px;background:{c};mix-blend-mode:{mode}"></div>' for c, a in zip(cols, (-math.pi / 2, math.pi / 6, math.pi * 5 / 6))) + "</div>"
L, I = ("#ff0000", "#00ff00", "#0000ff"), ("#00aeef", "#ec008c", "#fff200")
scene("light-apart", circles(330, L, "#08080a", "screen").replace("width:400px;height:400px", "width:330px;height:330px")); scene("additive-mixing", circles(135, L, "#08080a", "screen"), "additive mixing; RGB; additive color", "light-apart")
scene("ink-apart", circles(330, I, "#fdfcf8", "multiply").replace("width:400px;height:400px", "width:330px;height:330px")); scene("subtractive-mixing", circles(135, I, "#fdfcf8", "multiply"), "subtractive mixing; subtractive color; CMY", "ink-apart")
def inks(mode): return f'<div style="position:absolute;inset:0;background:#fdfcf8;isolation:isolate"><div style="position:absolute;left:250px;top:180px;width:600px;height:600px;border-radius:50%;background:#ffd400"></div><div style="position:absolute;left:620px;top:240px;width:560px;height:480px;background:#1fa3dc;mix-blend-mode:{mode}"></div></div>'
scene("ink-knockout", inks("normal"), "knockout", "ink-overprint"); scene("ink-overprint", inks("multiply"), "overprint", "ink-knockout")

# ---- the room: how much of each color
def room(wall, floor, sofa, rug, acc, acc2=None, sofa2=None, frame=None):
    acc2 = acc2 or acc; sofa2 = sofa2 or sofa; frame = frame or rug
    return svg(f'<rect width=1440 height=960 fill="{wall}"/><rect y=730 width=1440 height=230 fill="{floor}"/><ellipse cx=720 cy=850 rx=520 ry=72 fill="{rug}"/>'
        f'<rect x=300 y=430 width=760 height=250 rx=50 fill="{sofa}"/><rect x=250 y=540 width=140 height=240 rx=46 fill="{sofa2}"/><rect x=970 y=540 width=140 height=240 rx=46 fill="{sofa2}"/><rect x=350 y=600 width=660 height=170 rx=30 fill="{sofa2}"/>'
        f'<path d="M300 780h30v46h-30zM1030 780h30v46h-30z" fill="#3a2f28"/><rect x=440 y=490 width=140 height=130 rx=26 transform="rotate(-8 510 555)" fill="{acc}"/><rect x=790 y=490 width=140 height=130 rx=26 transform="rotate(9 860 555)" fill="{acc2}"/>'
        f'<rect x=520 y=130 width=320 height=220 fill="{frame}"/><circle cx=680 cy=240 r=62 fill="{acc}"/><rect x=1235 y=430 width=12 height=370 fill="#3a2f28"/><path d="M1180 290h122l48 160h-218z" fill="{acc2}"/><ellipse cx=1241 cy=806 rx=72 ry=14 fill="#3a2f28"/>')
N = ("#ece5d8", "#d8cdb9", "#44707a", "#5b8a92")
scene("room-60-30-10", room(*N, "#ee7b30", None, "#3b636c"), "60-30-10 rule; color hierarchy; color proportion", "room-busy")
scene("room-busy", room("#f2c14e", "#7b4b94", "#d1495b", "#2e8b57", "#1f78c8", "#ff8fab", "#edae49", "#00798c"))
NN = ("#e9e6e0", "#d6d1c8", "#b9b4aa", "#c6c1b7"); scene("room-neutral", room(*NN, "#9c978d", None, "#aaa59b"), "neutral color; neutral palette; neutral colors", "room-busy")
scene("room-accent", room(*NN, "#e4502e", None, "#aaa59b"), "accent color; key color; pop of color; accent", "room-neutral"); scene("room-dominant", room("#2f7d72", "#27665d", "#bfe0d8", "#4f9d91", "#f2e8cf", None, "#a9d3ca"), "dominant color", "room-busy")

# ---- seeing color: pencils, and what people with color blindness see (Machado 2009, full strength)
PEN = ["#d62828", "#f77f00", "#f6c915", "#4caf50", "#1b9aaa", "#2f5fd0", "#7b3fb5", "#e667a5"]
pencil = svg('<rect width=1440 height=960 fill="#f5f1e8"/>' + "".join(f'<g transform="translate({96 + k * 159} {[70, 130, 40, 110][k % 4]})"><path d="M0 230 L67 0 L134 230Z" fill="#ecd0a4"/><path d="M45 76 L67 0 L89 76Z" fill="{c}"/><path d="M0 230 q22 -34 45 0 q22 -34 45 0 q22 -34 44 0 V960 H0Z" fill="{c}"/><path d="M0 230 q22 -34 45 0 V960 H0Z" fill="#fff" opacity=".22"/><path d="M90 230 q22 -34 44 0 V960 H90Z" fill="#000" opacity=".16"/></g>' for k, c in enumerate(PEN)))
CVD = {"protanopia": [[.152286, 1.052583, -.204868], [.114503, .786281, .099216], [-.003882, -.048116, 1.051998]], "deuteranopia": [[.367322, .860646, -.227968], [.280085, .672501, .047413], [-.01182, .04294, .968881]],
       "tritanopia": [[1.255528, -.076749, -.178779], [-.078411, .930809, .147602], [.004733, .691367, .3039]], "achromatopsia": [[.2126, .7152, .0722]] * 3}
def see(m):
    def f(im):
        a = np.asarray(im) / 255; l = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); l = np.clip(l @ np.array(CVD[m]).T, 0, 1)
        return Image.fromarray((np.where(l <= .0031308, l * 12.92, 1.055 * l ** (1 / 2.4) - .055) * 255 + .5).astype("uint8"))
    f.__name__ = m; return f
scene("pencils", pencil)
for m, t in (("deuteranopia", "deuteranopia; color blindness; red-green color blindness"), ("protanopia", "protanopia"), ("tritanopia", "tritanopia"), ("achromatopsia", "achromatopsia")): scene("sees-" + m, pencil, t, "pencils", see(m))
sq = lambda a, b, c="#8a8a8a": svg(f'<rect width=720 height=960 fill="{a}"/><rect x=720 width=720 height=960 fill="{b}"/><rect x=235 y=355 width=250 height=250 fill="{c}"/><rect x=955 y=355 width=250 height=250 fill="{c}"/>')
scene("same-background", sq("#c9c5bd", "#c9c5bd")); scene("simultaneous-contrast", sq("#1b1b1e", "#f3f0e8"), "simultaneous contrast", "same-background")
rings = lambda a, b: svg(f'<rect width=1440 height=960 fill="{a}"/>' + "".join(f'<circle cx=720 cy=480 r={r} fill="none" stroke="{b}" stroke-width=34 />' for r in range(50, 900, 68)))
scene("calm-boundary", rings("#23406b", "#e9e2d0")); scene("vibrating-boundary", rings("#f01818", "#0a8a2c"), "vibrating boundary", "calm-boundary")
bricks = lambda m: svg(f'<rect width=1440 height=960 fill="{m}"/>' + "".join(f'<rect x={x * 180 - (90 if y % 2 else 0) + 14} y={y * 96 + 14} width=152 height=68 fill="#d2502f"/>' for y in range(10) for x in range(9)))
scene("bricks-light", bricks("#fbf6ea")); scene("bricks-dark", bricks("#17130f"), "Bezold effect", "bricks-light")
txt = lambda bg, fg: f'<div class=c style="background:{bg};color:{fg};font-size:190px;font-weight:700;line-height:1.1"><div>The quiet<br>lake</div></div>'
scene("text-low-contrast", txt("#e9e6df", "#cfcac0"), "low contrast text", "text-high-contrast"); scene("text-high-contrast", txt("#f5f1e8", "#1c1d22"), "luminance contrast; color contrast; contrast ratio; legibility", "text-low-contrast")

# ---- gradients and scales
flat = lambda b: f'<div style="position:absolute;inset:0;background:{b}"></div>'
scene("flat-color", flat("#e4502e")); A, B, C = "#ffb703", "#e4308a", "#4a2fd0"
for n, t, b in (("linear", "linear gradient; gradient; color interpolation", f"linear-gradient(90deg,{A},{B},{C})"), ("radial", "radial gradient", f"radial-gradient(circle at 50% 50%,{A},{B} 45%,{C} 90%)"), ("conic", "conic gradient; angular gradient; sweep gradient", f"conic-gradient({A},{B},{C},{A})"),
    ("mesh", "mesh gradient", "radial-gradient(60% 70% at 15% 15%,#ffb703,transparent),radial-gradient(60% 70% at 85% 10%,#ff6fa8,transparent),radial-gradient(70% 80% at 80% 90%,#3a6bff,transparent),radial-gradient(60% 80% at 10% 95%,#18c9b0,transparent),#b06be0")): scene("gradient-" + n, flat(b), t, "flat-color")
scene("gradient-stops", flat("linear-gradient(90deg,#ffb703 0 25%,#e4308a 25% 50%,#4a2fd0 50% 75%,#18b9a0 75%)"), "hard stop gradient; hard color stop", "gradient-linear")
bars = lambda cs: svg("".join(f'<rect x="{90 + k * 160}" y=150 width=140 height=660 rx=22 fill="{c}"/>' for k, c in enumerate(cs)))
ramp = [mixc("#ffffff", "#1f6fc4", t) for t in (.12, .30, .50, .72, 1)] + [mixc("#1f6fc4", "#06142b", t) for t in (.35, .62, .86)]
scene("ramp-one", bars(["#1f6fc4"] * 8)); scene("ramp", bars(ramp), "color ramp; tonal palette; sequential palette", "ramp-one"); scene("ramp-neutral", bars(["#f4f4f5", "#dddee1", "#c0c2c7", "#9c9fa6", "#777b83", "#555961", "#363940", "#1c1e23"]), "neutral ramp; gray scale; gray ramp", "ramp-one")
scene("ramp-diverging", bars(["#8c2d04", "#d9632a", "#f5a66c", "#f7ddc6", "#cfe1f0", "#7fb4dc", "#3579b9", "#0b3f7a"]), "diverging palette", "ramp"); scene("ramp-categorical", bars(["#4269d0", "#efb118", "#ff725c", "#6cc5b0", "#3ca951", "#ff8ab7", "#a463f2", "#97705a"]), "categorical palette; qualitative palette", "ramp")

# ---- named colors: a ball of paint in front of the same color; before is the plain color it is compared with
PLAIN = {"red": "#e02020", "pink": "#ff8fb8", "orange": "#ff8a1a", "yellow": "#ffdc1f", "green": "#35b83a", "blue": "#2563eb", "purple": "#8a2be2", "brown": "#7a4a24", "white": "#ffffff", "gray": "#8a8a8a"}
NAMED = """red: crimson #dc143c, scarlet #ff2400, vermilion #e34234, carmine #960018, burgundy #800020, maroon #800000, oxblood #4a0000, raspberry #e30b5c, cerise #de3163, brick red #b22a26, cherry red #d2042d, wine red #722f37, tomato red #ff6347, claret #7f1734, rust #b7410e
pink: coral #ff7f50, salmon #fa8072, magenta #ff00ff, fuchsia #e0218a, blush #f4c2c2, dusty rose #c9a0a0, rose #ff007f, shocking pink #fc0fc0
orange: apricot #fbceb1, peach #ffcba4, burnt orange #bf5700, safety orange #ff6700, pumpkin orange #ff7518
yellow: saffron #f4c430, ochre #cc7722, mustard #e1ad01, canary yellow #ffef00, goldenrod #daa520, lemon yellow #fff44f, marigold #eaa221, champagne #f7e7ce, lemon chiffon #fffacd, flax #eedc82, harvest gold #da9100
green: chartreuse #7fff00, sage #9caf88, olive #808000, emerald #50c878, mint #98ff98, forest green #228b22, teal #008080, viridian #40826d, lime #bfff00, pistachio #93c572, hunter green #355e3b, moss green #8a9a5b, seafoam #9fe2bf, Kelly green #4cbb17, fern green #4f7942, avocado green #568203, pine green #01796f
blue: navy #000080, cobalt blue #0047ab, ultramarine #120a8f, cerulean #007ba7, azure #007fff, cyan #00ffff, turquoise #40e0d0, aquamarine #7fffd4, periwinkle #ccccff, powder blue #b0e0e6, Prussian blue #003153, steel blue #4682b4, electric blue #7df9ff, midnight blue #191970, sky blue #87ceeb, cornflower blue #6495ed, denim blue #1560bd, baby blue #89cff0, duck egg blue #c3ded9, ice blue #d6ecef, cadet blue #5f9ea0
purple: lavender #e6e6fa, lilac #c8a2c8, mauve #e0b0ff, plum #8e4585, aubergine #472c4c, indigo #4b0082, violet #8f00ff, Tyrian purple #66023c, orchid #da70d6, heliotrope #df73ff, mulberry #c54b8c, thistle #d8bfd8, puce #cc8899, byzantium #702963
brown: umber #635147, sienna #a0522d, mahogany #c04000, tan #d2b48c, khaki #c3b091, chocolate brown #5c3317, camel #c19a6b, sand #c2b280, burnt sienna #e97451, raw umber #826644, fawn #e5aa70
white: beige #f5f5dc, ivory #fffff0, ecru #c2b280, oatmeal #d9cfbb, alabaster #f2f0e6, bone white #e3dac9
gray: taupe #8b7d6f, greige #beb6a8, charcoal #36454f, slate grey #708090, gunmetal #2a3439, ash grey #b2beb5"""
def ball(c): return f'<div style="position:absolute;inset:0;background:{c}"><div style="position:absolute;left:460px;top:200px;width:520px;height:520px;border-radius:50%;background:radial-gradient(circle at 36% 30%,rgba(255,255,255,.55),rgba(255,255,255,0) 42%),radial-gradient(circle at 42% 38%,rgba(0,0,0,0) 45%,rgba(0,0,0,.34) 100%),{c};box-shadow:0 60px 70px -20px rgba(0,0,0,.38)"></div></div>'
for k, c in PLAIN.items(): scene("paint-plain-" + k, ball(c))
for row in NAMED.splitlines():
    base, items = row.split(": ")
    for it in items.split(", "): n, c = it.rsplit(" ", 1); scene("paint-" + n.lower().replace(" ", "-"), ball(c), n, "paint-plain-" + base)

scene("paint-royal-blue", ball("#4169e1"), "royal blue", "paint-navy")

if __name__ == "__main__": run(CSS, "color")
