"""Writes list.txt (term | after | before) for the photo, type and color pictures.

Rebuild all: python photo.py 1/2 & python photo.py 2/2 (again until nothing stops early), python type.py, python color.py, python make_list.py
Each picture carries several names. Names found in the app's word lists are kept with the spelling used there;
if none is found, the first name is kept. Names in SKIP mean something else in the word lists.
"""
import csv, glob, sys
from pathlib import Path

SKIP = set("""noise reduction; dithering; dither; threshold; erosion; normalization; tritone; saturation; headroom; baseline;
tail; spine; indentation; flourish; fraction; gradient; accent; long shot; amber; jade; celadon; triangulation; hard edge; hard light;
displacement map; transparency; subheading; legibility; camera shake; luma matte;
portrait mode; feather; link; glitch; background blur""".replace("\n", " ").split("; "))
# More names for a picture (by its after slug). The ones in ALWAYS are kept even when the word lists don't have them.
MORE = {"frosted-glass": "background blur", "green-cast": "colour cast; green cast grade", "warm-cast": "warm grade; colour temperature", "cool-cast": "cool grade", "sepia": "sepia look",
        "grayscale": "monochrome grade; mono conversion", "tilt-shift": "miniature faking", "centered": "centre framing", "selective-color": "selective colour",
        "duotone": "duotone photo; duotone treatment", "solarize": "solarisation", "moire": "moire", "vignette": "lens vignetting", "dutch-angle": "canted horizon",
        "motion-blur": "camera shake blur", "depth-of-field": "portrait mode blur; subject isolation", "film-grain": "grain overlay", "high-contrast": "contrast boost",
        "low-contrast": "lifted blacks; milk blacks", "type-knockout": "knockout type", "type-outline": "outlined type", "scanlines": "scanline overlay",
        "light-leak": "light leak overlay", "gaussian-blur": "soft image", "lead-room": "eyeline room", "line-baseline": "type baseline", "tritone": "tritone image"}
MORE_PAIRS = [("dehaze", "plain", "atmospheric-perspective"), ("straightening", "plain", "dutch-angle"), ("white balance correction", "plain", "warm-cast")]
ALWAYS = set("""motion blur; blur; black and white; grayscale; overexposed; underexposed; desaturated; high contrast; low contrast; color grading;
vignetting; film grain; tilt-shift; drop shadow; accent color; line length; line spacing; old-style figures; smart quotes;
font size; body text; oversaturated; glitch effect; establishing shot; wide shot; color temperature; neutral colors; muted colors""".replace("\n", " ").split("; "))
OUT = Path("/tmp/vocab/pics/photo")

def words():
    w = {}
    for f in sorted(glob.glob("/tmp/vocab/words/*/*.txt")):
        if f.endswith("_families.txt"): continue
        for l in open(f):
            p = [x.strip() for x in l.split("|")]
            if len(p) > 2: w.setdefault(p[0].lower(), []).append((p[0], p[1], Path(f).stem))
    for f in glob.glob("/tmp/vocab/old/*.csv"):
        for r in csv.reader(open(f)): w.setdefault(r[0].lower(), []).append((r[0], r[1], Path(f).stem))
    return w

def lines(w):
    import photo, shots, type, color  # noqa: these fill the two TERMS lists
    seen = {}
    for names, after, before in photo.TERMS + shots.TERMS + MORE_PAIRS:
        names = [n.strip() for n in names.split(";") if n.strip().lower() not in SKIP]
        more = [n.strip() for n in MORE.get(after, "").split(";") if n]
        hit = [n for n in names if n.lower() in w]
        for n in (hit or names[:1]) + [n for n in names if n in ALWAYS] + more:
            seen.setdefault(n.lower(), (w[n.lower()][0][0] if n.lower() in w else n, after, before))
    return list(seen.values())

if __name__ == "__main__":
    w = words(); rows = lines(w)
    for t, a, b in rows:
        for s in (a, b): assert not s or (OUT / f"{s}.png").exists(), (t, s)
    (OUT / "list.txt").write_text("".join(f"{t} | {a} | {b}\n" for t, a, b in rows))
    used = {s for r in rows for s in r[1:] if s}; extra = {p.stem for p in OUT.glob("*.png")} - used
    print(len(rows), "terms,", len(used), "pictures,", sum(t.lower() in w for t, _, _ in rows), "in the word lists; not used:", sorted(extra))
    if "-v" in sys.argv:
        for t, a, b in rows: print(t, "|", a, "|", " // ".join(f"{m} [{f}]" for _, m, f in w.get(t.lower(), [("", "NOT IN LISTS", "")])))
