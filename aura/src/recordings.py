"""Writes roblox/SoundPack.shared.luau from recordings.txt (which recording is which sound) and recordings_measured.txt (where it starts, how loud it is).
python3 recordings.py"""
import pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent
rows = lambda name: [l.split() for l in (ROOT / 'src' / name).read_text().splitlines() if l and l[0] != '#']
measured = {r[0]: [float(x) for x in r[1:]] for r in rows('recordings_measured.txt')}
LOUD, TOP = -14, 3 # every recording is brought to the same loudness, a whisper at most TOP times louder

lines = []
for name, ids, longest in rows('recordings.txt'):
    longest, layers = float(longest), []
    for one in ids.split('+'):
        whole, on, top, end, loud = measured[one]
        start = max(on - .02, 0)
        if top - start > .75 * longest: start = top - .4 * longest # the loudest moment must be in it
        stop = min(end + .15, start + longest, whole)
        gain = min(10 ** ((LOUD - loud) / 20), TOP) * (.8 if '+' in ids else 1)
        layers.append(f'{{ {one}, {start:.2f}, {stop:.2f}, {gain:.2f} }}')
    lines.append(f'\t{name} = {{ {", ".join(layers)} }},')
(ROOT / 'roblox/SoundPack.shared.luau').write_text('''-- Written by src/recordings.py: the sounds of the game are recordings of Pro Sound Effects from Roblox's store.
return { -- name = recordings that sound together: { asset id, from, to (seconds), volume }
''' + '\n'.join(lines) + '\n}\n')
print(len(lines), 'sounds')
