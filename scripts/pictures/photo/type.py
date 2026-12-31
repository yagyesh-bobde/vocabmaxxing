"""Type pictures: one shared word, one shared paragraph. Run: python type.py  (needs Google Chrome)."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd
from shots import scene, also, run, W, H

PAPER, INK, RED, SOFT = "#f5f1e8", "#1c1d22", "#e4502e", "#b9b3a6"
CSS = f"""
.s{{background:{PAPER};color:{INK};font-kerning:normal;-webkit-font-smoothing:antialiased}}
.c{{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;white-space:nowrap;line-height:1.1}}
.p{{position:absolute;left:130px;top:50%;transform:translateY(-50%);width:1190px;font:68px/98px Georgia;margin:0}}
.p p{{margin:0}} b{{color:{RED};font-weight:inherit}} svg{{position:absolute;inset:0}}
i.g{{position:absolute;background:{RED};display:block}}
"""
def word(style, text="Rhapsody", size=290, more=""): return f'<div class=c style="font-size:{size}px;{style}"><span>{text}{more}</span></div>'

# ---- classes of typeface: always the same word
scene("type-serif", word("font-family:'Times New Roman'", size=330), "serif; transitional serif; typeface; roman type", "type-sans")
scene("type-sans", word("font-family:'Helvetica Neue'"), "sans serif; neo-grotesque; grotesque sans", "type-serif")
FACES = [("slab", "'Rockwell'", 262, "slab serif", "sans"), 
    ("script", "'Snell Roundhand'", 330, "script typeface; copperplate script; script font", "serif"), ("display", "'Phosphate'", 268, "display typeface; decorative typeface; inline lettering", "sans"),
    ("didone", "'Didot'", 300, "didone; stroke contrast; modern serif; hairline serif", "slab"), ("old-style", "'Hoefler Text'", 320, "old style serif; humanist serif", "didone"),
    ("geometric", "'Futura'", 290, "geometric sans", "serif"), ("humanist", "'Gill Sans'", 320, "humanist sans", "sans"),
    ("rounded", "'Arial Rounded MT Bold'", 280, "rounded typeface; rounded sans", "sans-bold"), ("condensed", "'DIN Condensed'", 420, "condensed typeface; condensed type", "sans-bold"),
    ("typewriter", "'American Typewriter'", 285, "typewriter face", "sans"), ("chancery", "'Apple Chancery'", 320, "chancery script; italic hand; calligraphy", "serif"),
    ("brush", "'Brush Script MT'", 360, "brush lettering; brush script", "serif"), ("clarendon", "'Superclarendon'", 245, "clarendon", "sans"),
    ("hand", "'Bradley Hand'", 320, "hand lettering; handwriting font; handwritten font", "sans"), ("glyphic", "'Copperplate'", 270, "glyphic typeface", "sans"),
    ("chalk", "'Chalkduster'", 260, "chalk lettering", "sans")]
two_words = lambda f: word(f"font-family:{f};line-height:1.25;white-space:pre", "<span style='display:block;width:1060px'>lilli<br>mommy</span>", 290)
scene("widths-sans", two_words("'Helvetica Neue'"))
scene("type-mono", two_words("Menlo"), "monospace; monospace font; monospaced font", "widths-sans")
for k, fam, size, terms, b in FACES: scene("type-" + k, word(f"font-family:{fam}", size=size), terms, "type-" + b)
frak = {"R": "ℜ", "h": "𝔥", "a": "𝔞", "p": "𝔭", "s": "𝔰", "o": "𝔬", "d": "𝔡", "y": "𝔶"}
scene("type-blackletter", word("font-family:'STIX Two Math'", "".join(frak[c] for c in "Rhapsody"), 305), "blackletter; Fraktur", "type-serif")
HN = "font-family:'Helvetica Neue';"
scene("type-sans-bold", word(HN + "font-weight:700"), "font weight; bold; semibold; stroke weight", "type-thin")
scene("type-thin", word(HN + "font-weight:100"), "hairline weight; light weight; thin weight", "type-sans-bold")
scene("type-black", word("font-family:'Avenir Next';font-weight:900", size=270), "black weight; heavy weight", "type-avenir")
scene("type-avenir", word("font-family:'Avenir Next';font-weight:400", size=270))
scene("type-extended", word("font-family:system-ui;font-weight:700;font-variation-settings:'wdth' 150", size=200), "extended typeface; wide typeface", "type-normal-width")
scene("type-normal-width", word("font-family:system-ui;font-weight:700", size=200))
BK = "font-family:Baskerville;"
scene("type-roman", word(BK, size=320)); scene("type-italic", word(BK + "font-style:italic", size=320), "italic; emphasis", "type-roman")
scene("type-oblique", word(HN + "font-style:oblique 14deg"), "oblique; slanted type", "type-sans")
scene("type-faux-bold", word(BK + f"-webkit-text-stroke:13px {INK};paint-order:stroke", size=280), "faux bold; synthetic bold", "type-true-bold")
scene("type-true-bold", word(BK + "font-weight:700", size=280))
scene("type-outline", word(HN + f"font-weight:700;color:transparent;-webkit-text-stroke:7px {INK}"), "outline type; text outline stroke; outline text; outlined text", "type-sans-bold")
CARD = '<div style="position:absolute;left:420px;top:230px;width:600px;height:500px;border-radius:44px;background:#fff;%s"></div>'
scene("card-flat", CARD % ""); scene("drop-shadow", CARD % "box-shadow:0 34px 70px rgba(20,20,30,.42)", "drop shadow", "card-flat")
scene("type-shadow", word(HN + f"font-weight:700;color:{RED};text-shadow:16px 16px 0 {INK}"), "drop shadow lettering; text shadow", "type-red-bold")
scene("type-red-bold", word(HN + f"font-weight:700;color:{RED}"))
scene("type-block-shade", word(HN + f"font-weight:700;color:{RED};text-shadow:" + ",".join(f"{i}px {i}px 0 {INK}" for i in range(1, 27))), "block shade; extruded lettering; 3D text; long shadow", "type-red-bold")
scene("type-reversed", f'<div class=c style="background:{INK};color:{PAPER};{HN}font-weight:700;font-size:290px">Rhapsody</div>', "reversed type; reverse type; inverted text", "type-sans-bold")
PIC = Path(__file__).with_name("reference.jpg").resolve().as_uri()
scene("type-knockout", f'<div class=c style="{HN}font-weight:900;font-size:300px;letter-spacing:-8px;background:url({PIC}) 50% 40%/1500px;-webkit-background-clip:text;color:transparent">Rhapsody</div>', "knockout text; image-filled text; clipping mask text", "type-sans-bold")
scene("type-neon", f'<div class=c style="background:#14121f;font-family:\'Snell Roundhand\';font-weight:700;font-size:320px;color:#fff;text-shadow:0 0 8px #ff5fc8,0 0 22px #ff2bb0,0 0 60px #ff2bb0,0 0 120px #c0148c">Rhapsody</div>', "neon lettering; neon sign lettering", "type-neon-off")
scene("type-neon-off", f'<div class=c style="background:#14121f;font-family:\'Snell Roundhand\';font-weight:700;font-size:320px;color:#8d7f95">Rhapsody</div>')
scene("type-emboss", f'<div class=c style="background:#d9d4c8;{HN}font-weight:700;font-size:290px;color:#d9d4c8;text-shadow:-5px -5px 7px #fffdf6,6px 7px 9px #8d8778">Rhapsody</div>', "emboss lettering effect; embossed text", "type-flat-gray")
scene("type-engraved", f'<div class=c style="{HN}font-weight:700;font-size:290px;background:#d9d4c8;"><span style="color:#a39d8f;text-shadow:3px 5px 2px #fffdf6,-3px -4px 4px #4d493f">Rhapsody</span></div>', "engraved lettering; debossed text; letterpress effect", "type-flat-gray")
scene("type-flat-gray", f'<div class=c style="background:#d9d4c8;{HN}font-weight:700;font-size:290px;color:#a39d8f">Rhapsody</div>')
arc = lambda d, a="": f'<svg viewBox="0 0 1440 960"><path id=a{a} d="{d}" fill=none /><text font-family="Avenir Next" font-weight=700 font-size=128 fill="{INK}" text-anchor=middle><textPath href="#a{a}" startOffset=50%>Rhapsody by the lake</textPath></text></svg>'
scene("text-straight", arc("M0 520H1440", "s")); scene("text-on-path", arc("M60 420 C 380 40 600 180 760 460 S 1160 860 1400 420", "p"), "text on a path; curved text", "text-straight")
scene("text-arched", arc("M130 760 A 590 520 0 0 1 1310 760", "c"), "arched text; text arc", "text-straight")

# ---- letter anatomy: Georgia, drawn with exact measures (units are tenths of the type size)
F = "/System/Library/Fonts/Supplemental/Georgia.ttf"
def setup(w, size, dx=0):
    f = ImageFont.truetype(F, 1000); xs = [0.]
    for c in w: xs.append(xs[-1] + f.getlength(c) / 1000 * size)
    x0 = (W - xs[-1]) / 2 + dx; return [x0 + x for x in xs]
BASE = 590
def letters(w, size, base=BASE, fill=INK, extra=""):
    xs = setup(w, size); return "".join(f'<text x="{x:.1f}" y="{base}" font-family="Georgia" font-size="{size}" fill="{fill}" {extra}>{c}</text>' for x, c in zip(xs, w))
def svg(s): return f'<svg viewBox="0 0 1440 960">{s}</svg>'
SIZES = {"Rhapsody": 300, "Action": 430, "Eagle": 480}
def anatomy(slug, w, parts, terms):
    """parts: (letter number, polygon in tenths of the size, x from the letter's left, y up from the baseline)"""
    z = SIZES[w]; xs = setup(w, z); out = letters(w, z)
    for n, (k, pts) in enumerate(parts):
        if len(pts) == 4 and not isinstance(pts[0], tuple): a, b, c, d = pts; pts = [(a, b), (c, b), (c, d), (a, d)]
        q = " ".join(f"{xs[k] + x * z / 10:.1f},{BASE - y * z / 10:.1f}" for x, y in pts)
        out += f'<clipPath id="{slug}{n}"><polygon points="{q}"/></clipPath><text x="{xs[k]:.1f}" y="{BASE}" font-family="Georgia" font-size="{z}" fill="{RED}" clip-path="url(#{slug}{n})">{w[k]}</text>'
    scene("letter-" + slug, svg(out), terms, "letters-" + w.lower())
for w, z in SIZES.items(): scene("letters-" + w.lower(), svg(letters(w, z)))
R, A, E = "Rhapsody", "Action", "Eagle"
anatomy("ascender", R, [(1, (-1, 4.93, 2.2, 9)), (6, (2, 4.93, 5.2, 9))], "ascender")
anatomy("descender", R, [(3, (0, -.0, 4, -4)), (7, (-1, 0, 5, -4))], "descender")
anatomy("stem", R, [(0, (1.38, -1, 2.44, 8)), (1, (1.0, -1, 1.88, 9)), (3, (1.0, -3, 1.88, 6)), (6, (3.87, -1, 4.78, 9))], "letter stem; stem; main stroke")
anatomy("bowl", R, [(0, (2.44, 3.1, 7, 8)), (3, (1.88, -1, 6, 6)), (6, (0, -1, 3.87, 5.2))], "bowl")
anatomy("shoulder", R, [(1, (1.88, 2.6, 5, 5.2))], "type shoulder; letter shoulder")
anatomy("leg", R, [(0, [(3.1, 3.14), (4.2, 3.44), (7.6, .6), (7.6, -.2), (4.8, -.2)])], "letter leg; leg")
anatomy("spine", R, [(4, [(.3, 4.2), (1.25, 4.2), (1.25, 3.6), (4.2, 2.6), (4.2, .8), (3.15, .8), (3.0, 1.5), (.3, 2.6)])], "letter spine; spine")
anatomy("terminal", A, [(1, (3.0, 2.9, 4.5, 4.7))], "ball terminal; letter terminal")
anatomy("tail", R, [(7, (-1, 0, 2.6, -4))], "letter tail; tail")
anatomy("crossbar", A, [(0, (1.75, 2.38, 4.6, 2.86)), (2, (-.2, 4.3, 3.4, 4.85))], "crossbar")
anatomy("apex", A, [(0, (2.6, 5.9, 4.4, 8))], "type apex; apex")
anatomy("tittle", A, [(3, (0, 5.6, 3, 8))], "tittle")
anatomy("ear", E, [(2, [(3.0, 4.9), (3.0, 4.75), (3.75, 4.3), (5.2, 4.2), (5.2, 5)])], "letter ear; ear")
anatomy("link", E, [(2, [(.5, 2.0), (1.4, 2.05), (1.9, 1.78), (1.75, .98), (1.6, .2), (.5, .3)])], "letter link; link")
anatomy("arm", E, [(0, (2.44, 6.4, 6, 7.1)), (0, (2.44, 5.2, 6, 6.6)), (0, (2.44, 2.2, 5, 5)), (0, (2.44, -.1, 7, 2.2))], "letter arm; arm")

def fill_holes(im):
    """Counter: every pocket of paper fully closed in by a letter turns red."""
    a = np.asarray(im).astype(float); g = a.mean(2) / 243.; lab, n = nd.label(g > .5); edge = set(np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    m = nd.grey_dilation(nd.binary_dilation(np.isin(lab, [k for k in range(1, n + 1) if k not in edge]), iterations=2).astype(float), size=1)
    return Image.fromarray((a * (1 - m[..., None]) + m[..., None] * np.array([0xe4, 0x50, 0x2e]) * np.clip(g, .12, 1)[..., None]).astype("uint8"))
scene("letter-counter", svg(letters(R, 300)) + "<!--fill-->", "counter", "letters-rhapsody", fill_holes)
scene("letter-aperture", svg(letters(A, 430) + "".join(f'<circle cx="{setup(A, 430)[1] + 3.85 * 43}" cy="{BASE - 2.05 * 43}" r=52 fill=none stroke="{RED}" stroke-width=13 />' for _ in [0])), "aperture", "letters-action")
def guide(slug, ys, terms, band=None):
    z = 300; s = "" if not band else f'<rect x=0 width=1440 y="{BASE - band[1] * z}" height="{(band[1] - band[0]) * z}" fill="{RED}" opacity=.20 />'
    s += letters(R, z) + "".join(f'<rect x=0 width=1440 y="{BASE - y * z - 4}" height=8 fill="{RED}"/>' for y in ys); scene("line-" + slug, svg(s), terms, "letters-rhapsody")
guide("baseline", [-.012], "baseline"); guide("x-height", [0, .481], "x-height", (0, .481)); guide("cap-height", [0, .692], "cap height", (0, .692))
guide("ascender", [.757], "ascender line"); guide("descender", [-.219], "descender line")
scene("small-word", svg(letters(R, 110, 560)))
also("point size; font size", "letters-rhapsody", "small-word")
scene("double-storey", word("font-family:Georgia", "a g", 620), "double-storey letter", "single-storey"); scene("single-storey", word("font-family:Futura", "a g", 560), "single-storey letter", "double-storey")

# ---- spacing between letters, words and lines
big = "font-family:'Helvetica Neue';font-weight:700;"
scene("kerning-off", word(big + "font-kerning:none", "AVATAR", 330)); scene("kerning", word(big + "letter-spacing:-.012em", "AVATAR", 330).replace("AVATAR", '<span>A<span style="margin-left:-.09em">V</span><span style="margin-left:-.09em">A</span><span style="margin-left:-.075em">T</span><span style="margin-left:-.075em">A</span><span style="margin-left:-.01em">R</span></span>'), "kerning; kerning pair; optical kerning; metric kerning", "kerning-off")
scene("tracking", word("font-family:'Avenir Next';font-weight:600;letter-spacing:.32em;padding-left:.32em", "RHAPSODY", 150), "tracking; letter spacing; letterspaced capitals; letterfit", "tracking-none")
scene("tracking-none", word("font-family:'Avenir Next';font-weight:600", "RHAPSODY", 150))
scene("tight-setting", word(big + "letter-spacing:-.075em", "Rhapsody", 290), "tight setting; tight tracking; negative tracking", "type-sans-bold")
TXT = "The fox sat on the warm rock and looked out across the lake. Behind it stood three old pines, and far away the mountain was still white with snow. A small light burned in the cabin window."
def para(style="", text=TXT, extra=""): return f'<div class=p style="{style}">{text}</div>{extra}'
scene("para", para(), "flush left; ragged right; rag; left-aligned text; left alignment; body copy; running text", "para-justified")
scene("para-right", para("text-align:right"), "flush right; right-aligned text; ragged left", "para"); scene("para-center", para("text-align:center"), "centred text; centered text; center alignment; centered alignment", "para")
scene("para-justified", para("text-align:justify"), "justified text; justification", "para")
scene("para-tight", para("line-height:66px")); scene("leading", para("line-height:136px", TXT), "leading; line height; line spacing; half leading", "para-tight")
scene("para-wide", para("left:60px;width:1320px;font-size:37px;line-height:56px", TXT + " Nobody spoke, and nothing moved on the water. Then a fish jumped, and the ring it made grew wider until it touched the shore.")); scene("para-narrow", para("left:390px;width:660px;font-size:37px;line-height:56px", TXT + " Nobody spoke, and nothing moved on the water. Then a fish jumped, and the ring it made grew wider until it touched the shore."), "measure; line length; characters per line", "para-wide")
RIV = [(300, "The fox sat", "on the warm rock"), (335, "and it looked", "across the lake"), (372, "which was silver", "while behind it"), (345, "three old pines", "stood together"), (300, "and far away", "the mountain was"), (262, "white with", "snow and a small"), (292, "light burned", "in the window of"), (330, "the old cabin", "until morning")]
river = '<div style="position:absolute;left:340px;top:88px;width:760px;font:46px/98px Georgia">' + "".join(f'<div style="display:flex;justify-content:space-between;height:98px;"><span style="width:{w}px;text-align:justify;text-align-last:justify">{a}</span><span style="width:{760 - w - 62}px;text-align:justify;text-align-last:justify">{b}</span></div>' for w, a, b in RIV) + "</div>"
path = " ".join(f"{340 + w + 31},{88 + 98 * i + 49}" for i, (w, a, b) in enumerate(RIV))
scene("river", svg(f'<polyline points="{path}" fill="none" stroke="{RED}" stroke-opacity=".32" stroke-width="50" stroke-linecap="round" stroke-linejoin="round"/>') + river.replace("width:760px;", "width:760px;z-index:1;"), "river; rivers; rivers of white", "river-none")
scene("river-none", '<div style="position:absolute;left:340px;top:88px;width:800px;font:46px/98px Georgia;white-space:nowrap">' + "".join(f"<div>{a} {b}</div>" for w, a, b in RIV) + "</div>")
NAR = "left:360px;width:720px;text-align:justify;font-size:56px;line-height:78px;"
LONG = "Extraordinary reflections transformed the mountain wilderness, surrounding everything with uninterrupted tranquility and unforgettable colors."
scene("para-gappy", para(NAR, LONG)); scene("para-hyphen", para(NAR, "Extraordinary reflec&shy;tions trans&shy;formed the moun&shy;tain wil&shy;der&shy;ness, surround&shy;ing every&shy;thing with un&shy;inter&shy;rupted tran&shy;quil&shy;ity and unfor&shy;get&shy;table colors."), "hyphenation; soft hyphen; auto hyphenation", "para-gappy")
def page(l, r): return f'<div style="position:absolute;inset:70px 70px;display:flex;gap:60px;font:41px/60px Georgia">' + "".join(f'<div style="flex:1;background:#fffdf8;box-shadow:0 6px 30px rgba(0,0,0,.14);padding:62px 52px;white-space:nowrap">{x}</div>' for x in (l, r)) + "</div>"
L = ["The fox sat on the warm", "rock and looked across", "the lake. Behind it stood", "three old pines, and far", "away the mountain was", "still white with snow. A", "small light burned in the", "cabin window. Nobody", "spoke. The water was so", "still that it held the sky,", "the pines and one small", "cloud."]
M2 = ["Then a fish jumped, and", "the ring it made grew", "wider until it touched", "the shore. The fox took", "one step, then waited."]
J = "<br>".join; HL = lambda t: f'<b style="background:rgba(228,80,46,.16);box-shadow:0 0 0 8px rgba(228,80,46,.16)">{t}</b>'
scene("page-good", page(J(L[:10]), J(L[10:] + [""] + M2))); scene("page-widow", page(J(L[:11]), J([HL(L[11]), ""] + M2 + ["", "The light in the window", "went out."])), "widow", "page-good")
scene("page-orphan", page(J(["", "The light in the window", "went out, and then there", "was only the moon. The", "lake turned from blue to", "silver, and the snow was", "bright.", "", ""] [1:] + ["" ,HL("The fox sat on the warm")][0:2]), J(["rock and looked across"] + L[2:10])), "orphan", "page-good")
also("widows and orphans", "page-widow", "page-good")
RL = ["The fox sat on the warm rock", "and looked out across the lake.", "Behind it stood three old", "pines, and far away was"]
scene("runt", para("", "<br>".join(RL + [HL("snow.")])), "runt", "text-balanced")
scene("text-balanced", para("", "The fox sat on the warm<br>rock and looked out across<br>the lake. Behind it stood<br>three old pines, and far<br>away was snow."))
HEAD = "A small light burned in the cabin window all night"
hs = "white-space:normal;width:1180px;text-align:center;font:700 104px/122px 'Avenir Next';"
scene("head-unbalanced", f'<div class=c><div style="{hs}">{HEAD}</div></div>'); scene("head-balanced", f'<div class=c><div style="{hs}text-wrap:balance">{HEAD}</div></div>', "text balancing; text-wrap balance; balanced headline", "head-unbalanced")
def hang(out):
    rows = ["“The water was", "so still,” it said,", "“that the sky", "lay down in it.”"]
    return '<div class=c style="align-items:flex-start;padding-left:250px;font:112px/150px Georgia">' + "".join(f'<div style="margin-left:{"-.41em" if out and t[0] == "“" else 0}">{t}</div>' for t in rows) + '<i class=g style="left:243px;top:165px;width:4px;height:630px;opacity:.6"></i></div>'
scene("punctuation-inside", hang(0)); scene("hanging-punctuation", hang(1), "hanging punctuation; optical margin alignment; optical alignment", "punctuation-inside")
cap = lambda s: f'<style>.{s[0]}::first-letter{{{s[1]}}}</style>'
scene("drop-cap", cap(("dc", f"font:700 330px/250px Georgia;float:left;padding:26px 24px 0 0;color:{RED}")) + f'<div class="p dc">{TXT}</div>', "drop cap; versal; initial letter; initial cap", "para")
scene("raised-cap", cap(("rc", f"font:700 230px/98px Georgia;color:{RED}")) + f'<div class="p rc">{TXT}</div>', "raised cap", "para")
scene("illuminated", f'<div class=p><span style="float:left;width:296px;height:282px;margin:8px 26px 0 0;background:#1f3f7a;border:9px solid #c99a2e;outline:4px solid #7a1f1f;color:#f0c95a;font:700 270px/256px \'Apple Chancery\';text-align:center;background-image:radial-gradient(circle at 22% 24%,#b03a2e 0 13px,transparent 14px),radial-gradient(circle at 80% 78%,#b03a2e 0 13px,transparent 14px),radial-gradient(circle at 80% 22%,#3f8f5a 0 13px,transparent 14px),radial-gradient(circle at 20% 80%,#3f8f5a 0 13px,transparent 14px)">T</span>{TXT[1:]}</div>', "illuminated letter; ornamental capital; historiated initial", "para")
two = lambda st, gap=0: f'<div class=p style="font-size:56px;line-height:80px"><p style="{st}">The fox sat on the warm rock and looked out across the lake. Behind it stood three old pines, and far away was snow.</p><p style="{st};margin-top:{gap}px">A small light burned in the cabin window. Nobody spoke, and nothing moved on the water until a fish jumped and the ring it made grew wide.</p></div>'
scene("two-paragraphs", two("")); scene("first-line-indent", two("text-indent:150px"), "first-line indent; paragraph indent; indentation", "two-paragraphs")
scene("hanging-indent", two("padding-left:130px;text-indent:-130px"), "hanging indent", "two-paragraphs"); scene("paragraph-spacing", two("", 90), "paragraph spacing; space between paragraphs", "two-paragraphs")
scene("block-quote", f'<div class=p style="font-size:56px;line-height:80px">The fox sat on the rock and looked across the lake.<div style="margin:46px 0;padding:6px 0 6px 50px;border-left:12px solid {RED};margin-left:90px;font-style:italic">The water was so still that the sky lay down in it and slept.</div>Behind it stood three old pines, and far away the mountain was still white.</div>', "block quote; blockquote", "quote-plain")
scene("quote-plain", f'<div class=p style="font-size:56px;line-height:80px">The fox sat on the rock and looked across the lake.<br><br>The water was so still that the sky lay down in it and slept.<br><br>Behind it stood three old pines, and far away the mountain was still white.</div>')
scene("pull-quote", f'<div class=p style="font-size:46px;line-height:68px;left:110px;width:1220px"><div style="float:right;width:560px;margin:14px 0 20px 56px;font:700 70px/82px Georgia;color:{RED};border-top:8px solid;border-bottom:8px solid;padding:30px 0">The sky lay down in the lake and slept</div>{TXT} Nobody spoke, and nothing moved on the water. Then a fish jumped, and the ring it made grew wider until it touched the shore.</div>', "pull quote", "pull-plain")
scene("pull-plain", f'<div class=p style="font-size:46px;line-height:68px;left:110px;width:1220px">{TXT} Nobody spoke, and nothing moved on the water. Then a fish jumped, and the ring it made grew wider until it touched the shore.</div>')
scene("text-wrap-around", f'<div class=p style="font-size:46px;line-height:68px;left:110px;width:1220px"><div style="float:left;width:470px;height:470px;margin:10px 40px 10px 0;border-radius:50%;shape-outside:circle(265px);background:url({PIC}) 36% 72%/1150px"></div>{TXT} Nobody spoke, and nothing moved on the water. Then a fish jumped, and the ring it made grew wider until it touched the shore.</div>', "text wrap around; text wrapping; shape-outside", "text-no-wrap")
scene("text-no-wrap", f'<div class=p style="font-size:46px;line-height:68px;left:110px;width:1220px"><div style="width:470px;height:400px;margin:0 0 20px;border-radius:50%;background:url({PIC}) 36% 72%/1150px"></div>{TXT}</div>')
scene("line-clamp", para("display:-webkit-box;-webkit-box-orient:vertical;-webkit-line-clamp:3;overflow:hidden"), "line clamping; line clamp", "para")
scene("truncation-off", f'<div class=c style="font:600 92px \'Avenir Next\'"><div style="width:1000px;border:5px solid {SOFT};border-radius:32px;padding:44px 50px;background:#fffdf8">A light in the cabin window</div></div>'); scene("truncation", f'<div class=c style="font:600 92px \'Avenir Next\'"><div style="width:1000px;border:5px solid {SOFT};border-radius:32px;padding:44px 50px;background:#fffdf8;overflow:hidden;text-overflow:ellipsis">A light in the cabin window</div></div>', "text truncation; truncation; ellipsis truncation", "truncation-off")
ws = lambda x: f'<div class=c style="font:88px/130px Georgia;word-spacing:{x}"><div>The fox sat on the</div><div>warm rock and saw</div><div>a light far away</div></div>'
scene("word-spacing-off", ws("-.06em")); scene("word-spacing", ws(".42em"), "word spacing", "word-spacing-off")

# ---- hierarchy and pairing
def article(a, b, c, k=""): return f'<div style="position:absolute;left:150px;top:0;height:960px;width:1140px;display:flex;flex-direction:column;justify-content:center"><div style="{k}">Field notes</div><div style="{a}">The quiet lake</div><div style="{b}">A fox, three pines and one small light</div><div style="{c}">The fox sat on the warm rock and looked out across the lake. Far away the mountain was still white with snow.</div></div>'
fl = "font:52px/76px 'Avenir Next';margin-bottom:22px;"
KK, HH, DD, BB = f"font:700 38px/1 'Avenir Next';letter-spacing:.16em;text-transform:uppercase;color:{RED};margin-bottom:26px;", "font:800 168px/1.02 'Avenir Next';letter-spacing:-.03em;margin:0 0 26px -8px;", "font:500 62px/1.25 'Avenir Next';color:#6b675e;margin-bottom:44px;", "font:40px/62px 'Avenir Next';width:980px;"
scene("hierarchy-flat", article(fl, fl, fl, fl)); scene("hierarchy", article(HH, DD, BB, KK), "type hierarchy; text hierarchy; typographic hierarchy; visual hierarchy; typographic scale", "hierarchy-flat")
dim = "opacity:.2;"
for s, t, hot in (("kicker", "kicker; eyebrow; eyebrow text; overline", 0), ("headline", "headline", 1), ("deck", "deck; standfirst; subheading; subheadline", 2)):
    st = [KK, HH, DD, BB]; st = [x + ("" if i == hot else dim) for i, x in enumerate(st)]; scene("part-" + s, article(st[1], st[2], st[3], st[0]), t, "hierarchy")
fam = lambda a, b: article(HH.replace("'Avenir Next'", a).replace("800", "700"), DD.replace("'Avenir Next'", b), BB.replace("'Avenir Next'", b), KK.replace("'Avenir Next'", b))
scene("pair-one", fam("'Avenir Next'", "'Avenir Next'")); scene("type-pairing", fam("Didot", "'Avenir Next'").replace("168px", "176px"), "type pairing; font pairing", "pair-one")
sc = lambda r: '<div class=c style="align-items:flex-start;padding-left:150px;font-family:\'Avenir Next\';font-weight:700;line-height:1.16">' + "".join(f'<div style="font-size:{z}px">The quiet lake</div>' for z in r) + "</div>"
scene("type-scale-random", sc((84, 78, 88, 80, 74))); scene("type-scale", sc((180, 120, 80, 53, 36)), "type scale; modular scale", "type-scale-random")

# ---- letters with special shapes
lig = lambda t: word("font-family:Baskerville;font-variant-ligatures:none", t, 700)
scene("ligature-off", lig("fi&thinsp;fl")); scene("ligature", lig("ﬁ&thinsp;ﬂ"), "ligature", "ligature-off")
scene("disc-ligature-off", word("font-family:'Hoefler Text';font-variant-ligatures:none", "active st", 280)); scene("discretionary-ligature", word("font-family:'Hoefler Text';font-variant-ligatures:common-ligatures discretionary-ligatures historical-ligatures;font-feature-settings:'dlig','hlig'", "active st", 280), "discretionary ligature", "disc-ligature-off")
scene("zapfino", word("font-family:Zapfino", "Rhapsody", 170), "flourishing; swash; flourish", "type-italic")
SMC = "font-family:'Hoefler Text';"
scene("small-caps", word(SMC + "font-variant-caps:small-caps", size=290), "small caps", "type-old-style"); scene("all-caps", word(SMC, "RHAPSODY", 225), "all caps; uppercase; capitals", "type-old-style")
Tt = lambda t: f'<div class=c style="font:700 130px/170px \'Avenir Next\'">{t}</div>'
scene("sentence-case", Tt("The quiet lake<br>at night"), "sentence case", "title-case"); scene("title-case", Tt("The Quiet Lake<br>at Night"), "title case; headline case", "sentence-case")
num = lambda v, fam="Georgia", t="1846 – 2097": word(f"font-family:{fam};font-variant-numeric:{v}", t, 230)
scene("lining-figures", num("lining-nums", "'Hoefler Text'"), "lining figures", "oldstyle-figures"); scene("oldstyle-figures", num("oldstyle-nums", "'Hoefler Text'"), "oldstyle figures; old-style figures; old style figures", "lining-figures")
tab = lambda v: f'<div class=c style="align-items:center"><div style="font:500 190px/1.28 system-ui;font-variant-numeric:{v}"><div>$1,117.41</div><div>$2,840.96</div><div>$7,111.17</div></div></div>'
scene("proportional-figures", tab("proportional-nums"), "proportional figures", "tabular-figures"); scene("tabular-figures", tab("tabular-nums"), "tabular figures", "proportional-figures")
dec = lambda al: f'<div class=c><div style="font:500 150px/1.35 \'Avenir Next\';font-variant-numeric:tabular-nums;text-align:{al};width:820px">' + ("".join(f'<div style="display:flex"><span style="width:56%;text-align:right">{a}</span><span>.{b}</span></div>' for a, b in (("1,204", "5"), ("86", "25"), ("7", "125"))) if al == "x" else "<div>1,204.5</div><div>86.25</div><div>7.125</div>") + "</div></div>"
scene("decimal-off", dec("left")); scene("decimal-alignment", dec("x"), "decimal alignment", "decimal-off")
ZERO = "font-family:system-ui;font-weight:600;"
scene("zero-plain", word(ZERO, "O0 2000", 300)); O = '<b style="position:relative;font-weight:inherit;color:{INK}">0<b style="position:absolute;left:50%;top:50%;width:.075em;height:.6em;margin:-.275em 0 0 -.0375em;background:currentColor;transform:rotate(24deg)"></b></b>'
scene("slashed-zero", word(ZERO, f"O{O} 2{O*3}", 300), "slashed zero", "zero-plain")
scene("fraction-off", word(SMC, "1/2 &nbsp;3/4", 300)); scene("fraction", word(SMC, "½ &nbsp;¾", 400), "true fraction; fraction", "fraction-off")
scene("straight-quotes", word("font-family:Georgia", '"It\'s late"', 250), "straight quotes; dumb quotes", "curly-quotes"); scene("curly-quotes", word("font-family:Georgia", "“It’s late”", 250), "curly quotes; smart quotes", "straight-quotes")
scene("super-off", word(HN + "font-weight:500", "E = mc2", 270)); scene("superscript", word(HN + "font-weight:500", "E = mc<sup style='font-size:.58em;line-height:0'>2</sup>", 270), "superscript", "super-off")
scene("sub-off", word(HN + "font-weight:500", "H2O", 400)); scene("subscript", word(HN + "font-weight:500", "H<sub style='font-size:.58em;line-height:0'>2</sub>O", 400), "subscript", "sub-off")
DEC = lambda s: word(BK + f"text-decoration:{s}", "Rhapsody", 310)
scene("underline", DEC(f"underline {RED} 14px;text-underline-offset:.10em;text-decoration-skip-ink:none"), "underline", "type-roman-310"); scene("type-roman-310", word(BK, "Rhapsody", 310)); scene("skip-ink", DEC(f"underline {RED} 14px;text-underline-offset:.10em;text-decoration-skip-ink:auto"), "skip ink", "underline")
scene("strikethrough", DEC(f"line-through {RED} 14px"), "strikethrough", "type-roman-310")
scene("hyphen-range", word("font-family:Georgia", "9-5", 480)); scene("en-dash", word("font-family:Georgia", "9–5", 480), "en dash", "hyphen-range")
scene("hyphen-pause", word("font-family:Georgia", "wait-stop", 280)); scene("em-dash", word("font-family:Georgia", "wait—stop", 280), "em dash", "hyphen-pause")
lead = lambda d: '<div class=c><div style="width:1140px;font:64px/112px Georgia">' + "".join(f'<div style="display:flex;gap:18px"><span>{a}</span><span style="flex:1;{"border-bottom:9px dotted " + INK + ";margin-bottom:34px;opacity:.7" if d else ""}"></span><span>{b}</span></div>' for a, b in (("The fox", 3), ("Three pines", 14), ("A small light", 27), ("The cabin", 41), ("Snow", 58))) + "</div></div>"
scene("leader-off", lead(0)); scene("dot-leader", lead(1), "dot leader; leader dots", "leader-off")
MOJI = "Café, naïve, déjà vu"
scene("text-good", word(HN + "font-weight:500", MOJI, 145)); scene("mojibake", word(HN + "font-weight:500", MOJI.encode().decode("cp1252", "replace"), 116), "mojibake", "text-good")
scene("tofu-good", word(HN + "font-weight:500", "Hello, 你好 नमस्ते", 150)); box = '<span style="display:inline-block;width:.62em;height:.86em;border:9px solid;margin:0 .06em;vertical-align:-.10em"></span>'
scene("tofu", word(HN + "font-weight:500", f"Hello, {box * 2} {box * 4}", 150), "tofu; missing glyph", "tofu-good")
scene("greeking", '<div class=p>' + "".join(f'<div style="height:52px;margin:42px 0;width:{w}%;background:{SOFT}"></div>' for w in (96, 100, 91, 98, 94, 46)) + "</div>", "greeking", "para")
scene("lorem-ipsum", para("", "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip."), "lorem ipsum; placeholder copy; dummy text", "para")
scene("dingbat", word("font-family:'Zapf Dingbats'", "✂ ✎ ❀ ☎ ✈", 230), "dingbat font; dingbat", "dingbat-off"); scene("dingbat-off", word(HN + "font-weight:500", "c p f t a", 230))

def lowres(mode):
    """Small text blown up 16 times, so the pixels at the letter edges can be seen."""
    def f(im):
        t = Image.new("L", (90 * (3 if mode == "sub" else 1), 60), 255); d = ImageDraw.Draw(t)
        if mode == "off": d.fontmode = "1"
        if mode == "sub":
            wide = Image.new("L", (270, 180), 255); ImageDraw.Draw(wide).text((15, 129), "Rap", font=ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 126), fill=0, anchor="ls")
            a = nd.uniform_filter1d(np.asarray(wide.resize((270, 60), Image.BOX)).astype(float), 3, axis=1).reshape(60, 90, 3)
        else:
            d.text((5, 43), "Rap", font=ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", 42), fill=0, anchor="ls"); a = np.repeat(np.asarray(t).astype(float)[..., None], 3, 2)
        lo, hi = np.array([0x1c, 0x1d, 0x22]), np.array([0xf5, 0xf1, 0xe8]); a = lo + (hi - lo) * a / 255
        return Image.fromarray(a.astype("uint8")).resize((W, H), Image.NEAREST)
    f.__name__ = "lowres2_" + mode; return f
scene("text-aliased", "<!--a-->", "aliasing; stair-stepping; jaggies; bitmap font", "text-anti-aliased", lowres("off")); scene("text-anti-aliased", "<!--b-->", "anti-aliasing for type; anti-aliasing; font smoothing; antialiasing", "text-aliased", lowres("gray"))
scene("text-subpixel", "<!--c-->", "subpixel rendering", "text-anti-aliased", lowres("sub"))

if __name__ == "__main__": run(CSS, "type")
