"""Roblox limits how many sounds an account may upload a month, so all sounds of the heroes travel in three files.
python3 sound_pack.py OUT_DIR     (needs ffmpeg)  writes pack_a.ogg.. there and roblox/SoundPack.shared.luau, which says where each sound lies."""
import re, subprocess, sys
from pathlib import Path

ROOT, OUT, GAP = Path(__file__).parent.parent, Path(sys.argv[1]), 0.25
PACKS = (('atom', 'wind', 'water', 'ocean'), ('venom', 'stone', 'canyon', 'storm'), ('dawn', 'shade', 'fiend', 'drown'), )
long = lambda f: float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(f)]))
lines = []
for number, heroes in enumerate(PACKS, 1):
    files = [f for h in heroes for f in sorted((ROOT / 'sounds').glob(h + '_*.ogg'))]
    if number == 2: files += [f for f in sorted((ROOT / 'sounds').glob('thunder_*.ogg'))]
    at, chain = GAP, ''
    for i, f in enumerate(files):
        time = long(f)
        name = ''.join(w.capitalize() for w in f.stem.split('_'))
        lines.append(f'\t{name} = {{ {number}, {at:.3f}, {at + time:.3f} }},')
        chain += f'[{i}:a]aformat=sample_rates=44100:channel_layouts=stereo,adelay={round(at * 1000)}:all=1[s{i}];'
        at += time + GAP
    chain += ''.join(f'[s{i}]' for i in range(len(files))) + f'amix=inputs={len(files)}:normalize=0:duration=longest,apad=pad_dur={GAP}[o]'
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *[x for f in files for x in ('-i', str(f))], '-filter_complex', chain, '-map', '[o]', '-c:a', 'libvorbis', '-q:a', '6', str(OUT / f'pack_{"abc"[number - 1]}.ogg')], check=True)
    print(number, len(files), 'sounds', round(at, 1), 's')
(ROOT / 'roblox/SoundPack.shared.luau').write_text('''-- Written by src/sound_pack.py: the sounds of the heroes lie one after another in three files.
return {
	files = { "rbxassetid://__SOUNDPACKA__", "rbxassetid://__SOUNDPACKB__", "rbxassetid://__SOUNDPACKC__" },
	at = { -- name = { file, from, to } in seconds
''' + '\n'.join('\t' + l for l in lines) + '\n\t},\n}\n')
