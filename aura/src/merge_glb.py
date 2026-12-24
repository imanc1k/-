"""One import instead of many: puts all hero meshes into one .glb and all pictures, each on its own square, into another.
python3 merge_glb.py OUT_DIR      (needs numpy and Pillow)
Studio's 3D importer uploads both, the ids of the pictures are then read from the squares Card<Name>."""
import hashlib, io, json, re, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT, OUT = Path(__file__).parent.parent, Path(sys.argv[1])
HEROES = ('ice', 'atom', 'wind', 'water', 'venom', 'stone', 'storm', 'dawn', 'fiend', 'costume')

class Glb:
    def __init__(s):
        s.j = dict(asset={'version': '2.0', 'generator': 'merge_glb.py'}, scene=0, scenes=[{'nodes': []}], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], textures=[], images=[], samplers=[{}])
        s.b, s.seen = bytearray(), {}
    def view(s, data, **more):
        while len(s.b) % 4: s.b.append(0)
        s.j['bufferViews'].append(dict(buffer=0, byteOffset=len(s.b), byteLength=len(data), **more)); s.b += data
        return len(s.j['bufferViews']) - 1
    def picture(s, data, name, blend=False):  # the same picture is stored and uploaded once
        key = hashlib.md5(data).hexdigest()
        if key not in s.seen:
            s.j['images'].append(dict(bufferView=s.view(data), mimeType='image/png', name=name))
            s.j['textures'].append(dict(source=len(s.j['images']) - 1, sampler=0))
            s.j['materials'].append(dict(name=name, alphaMode='BLEND' if blend else 'OPAQUE', pbrMetallicRoughness=dict(baseColorTexture={'index': len(s.j['textures']) - 1}, metallicFactor=0, roughnessFactor=1)))
            s.seen[key] = len(s.j['materials']) - 1
        return s.seen[key]
    def save(s, path):
        while len(s.b) % 4: s.b.append(0)
        s.j['buffers'] = [{'byteLength': len(s.b)}]; s.j['scenes'][0]['nodes'] = list(range(len(s.j['nodes'])))
        head = json.dumps(s.j, separators=(',', ':')).encode(); head += b' ' * (-len(head) % 4)
        path.write_bytes(struct.pack('<4sIIII', b'glTF', 2, 28 + len(head) + len(s.b), len(head), 0x4E4F534A) + head + struct.pack('<II', len(s.b), 0x004E4942) + s.b)

models = Glb()
for hero in HEROES:
    data = (ROOT / f'models/{hero}.glb').read_bytes(); n = struct.unpack('<I', data[12:16])[0]
    j, body = json.loads(data[20:20 + n]), data[28 + n:]
    raw = lambda i: body[j['bufferViews'][i].get('byteOffset', 0):][:j['bufferViews'][i]['byteLength']]
    accessor = {}
    def move(i):
        if i not in accessor:
            a = dict(j['accessors'][i]); v = j['bufferViews'][a['bufferView']]
            a['bufferView'] = models.view(raw(a['bufferView']), **{k: v[k] for k in ('byteStride', 'target') if k in v})
            models.j['accessors'].append(a); accessor[i] = len(models.j['accessors']) - 1
        return accessor[i]
    for node in j['nodes']:
        if 'mesh' not in node: continue
        assert 'children' not in node and node['name'] not in [x['name'] for x in models.j['nodes']], node['name']
        mesh = json.loads(json.dumps(j['meshes'][node['mesh']]))
        for part in mesh['primitives']:
            part['attributes'] = {k: move(v) for k, v in part['attributes'].items()}
            if 'indices' in part: part['indices'] = move(part['indices'])
            if 'material' in part:
                t = j['materials'][part['material']]['pbrMetallicRoughness']['baseColorTexture']['index']
                part['material'] = models.picture(raw(j['images'][j['textures'][t]['source']]['bufferView']), 'palette')
        models.j['meshes'].append(mesh); models.j['nodes'].append({**node, 'mesh': len(models.j['meshes']) - 1})
models.save(OUT / 'geroi.glb')
print(len(models.j['nodes']), 'meshes', len(models.j['images']), 'palettes', 'biggest', max((sum(models.j['accessors'][p['indices']]['count'] for p in m['primitives']) // 3, n['name']) for m, n in zip(models.j['meshes'], models.j['nodes'])))

# which picture belongs to which name is written down in tests/film.mjs
files = dict(re.findall(r"(\w+): '([\w]+)'", re.search(r'const FILES = \{(.*?)\}', (ROOT / 'tests/film.mjs').read_text(), re.S)[1]))
wanted = [w for w in sys.argv[2:]]
pics = Glb()
for i, name in enumerate(wanted):
    data = (ROOT / f'textures/{files[name]}.png').read_bytes(); im = Image.open(io.BytesIO(data))
    x, y = (i % 8) * 3, i // 8 * 3
    p = np.array([[x, y, 0], [x + 2, y, 0], [x + 2, y + 2, 0], [x, y + 2, 0]], np.float32); u = np.array([[0, 1], [1, 1], [1, 0], [0, 0]], np.float32)
    at = {}
    for key, arr, kind, comp in (('POSITION', p, 'VEC3', 5126), ('NORMAL', np.tile(np.float32([0, 0, 1]), (4, 1)), 'VEC3', 5126), ('TEXCOORD_0', u, 'VEC2', 5126), ('I', np.uint16([0, 1, 2, 0, 2, 3]), 'SCALAR', 5123)):
        a = dict(bufferView=pics.view(arr.tobytes()), componentType=comp, count=len(arr), type=kind)
        if key == 'POSITION': a.update(min=p.min(0).tolist(), max=p.max(0).tolist())
        pics.j['accessors'].append(a); at[key] = len(pics.j['accessors']) - 1
    index = at.pop('I')
    pics.j['meshes'].append(dict(name='Card' + name.capitalize(), primitives=[dict(attributes=at, indices=index, material=pics.picture(data, name, im.mode == 'RGBA'))]))
    pics.j['nodes'].append(dict(name='Card' + name.capitalize(), mesh=i))
pics.save(OUT / 'kartinki.glb')
print(len(wanted), 'pictures', len(pics.j['images']), 'different')
