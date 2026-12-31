#!/usr/bin/env python3
"""Turns the finished PNGs into small AVIF files in Resources/Pictures, and writes Resources/Pictures.csv.

Each kit leaves its pictures and a list.txt ("word | after | before") in <folder>/<kit>. Needs Pillow 11.3 or newer.
  python3 scripts/pictures/pack.py [folder]      the folder is /tmp/vocab/pics if you leave it out
"""
import csv, glob, os, sys
from concurrent.futures import ProcessPoolExecutor
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
RESOURCES = os.path.join(HERE, '../../Resources')
FOLDER = sys.argv[1] if len(sys.argv) > 1 else '/tmp/vocab/pics'
KITS = ['style', 'camera', 'render', 'screen', 'photo']  # the first kit that shows a word wins


def pack(job):
    name, source = job
    out = f'{RESOURCES}/Pictures/{name}.avif'
    if os.path.exists(out) and os.path.getmtime(out) > os.path.getmtime(source): return
    image = Image.open(source).convert('RGB')
    w, h = image.size
    if w * 2 > h * 3: cut = (w - h * 3 // 2) // 2; image = image.crop((cut, 0, w - cut, h))
    elif w * 2 < h * 3: cut = (h - w * 2 // 3) // 2; image = image.crop((0, cut, w, h - cut))
    image.resize((720, 480), Image.LANCZOS).save(out, quality=50, speed=6)


def main():
    words = {row['word'].lower(): row['word'] for file in glob.glob(RESOURCES + '/Topics/*.csv') for row in csv.DictReader(open(file))}
    # Other spellings that the kits use.
    names = dict(line.strip().lower().split('|') for line in open(HERE + '/names.txt'))
    # Too small a change to see, or the word means something else here.
    skip = set(open(HERE + '/skip.txt').read().lower().splitlines())
    rows, jobs, unknown = {}, {}, []
    for kit in KITS:
        for line in open(f'{FOLDER}/{kit}/list.txt'):
            if '|' not in line: continue
            term, after, before = ([part.strip() for part in line.split('|')] + [''])[:3]
            term = term.lower()
            if term in skip: continue
            if term not in words: term = names.get(term, term)
            if term not in words: unknown.append(term); continue
            files = {f'{kit}-{part}': f'{FOLDER}/{kit}/{part}.png' for part in (after, before) if part}
            if term in rows or not all(map(os.path.exists, files.values())): continue
            rows[term] = [words[term], f'{kit}-{after}', f'{kit}-{before}' if before else '']
            jobs.update(files)
    os.makedirs(RESOURCES + '/Pictures', exist_ok=True)
    with ProcessPoolExecutor(3) as pool: list(pool.map(pack, jobs.items()))
    for file in glob.glob(RESOURCES + '/Pictures/*.avif'):
        if os.path.basename(file)[:-5] not in jobs: os.remove(file)
    with open(RESOURCES + '/Pictures.csv', 'w', newline='') as out:
        csv.writer(out, lineterminator='\n').writerows([['word', 'picture', 'before'], *rows.values()])
    size = sum(map(os.path.getsize, glob.glob(RESOURCES + '/Pictures/*.avif')))
    print(f'{len(rows)} words with pictures, {len(jobs)} files, {size // 1024} KB. Not in any topic: {", ".join(unknown)}')


if __name__ == '__main__': main()
