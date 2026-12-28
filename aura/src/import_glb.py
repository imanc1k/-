"""Several models and pictures in one file for one import in Studio.
python3 import_glb.py OUT.glb IN.glb... [Name=picture.png...]      a picture goes on a square CardName, src/cube_place.luau reads its id there"""
import io, json, struct, sys
from pathlib import Path
import numpy as np

out, args = Path(sys.argv[1]), sys.argv[2:]
j = dict(asset={'version': '2.0', 'generator': 'import_glb.py'}, scene=0, scenes=[{'nodes': []}], nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], textures=[], images=[], samplers=[{}]); body = bytearray()
def view(data, **more):
    while len(body) % 4: body.append(0)
    j['bufferViews'].append(dict(buffer=0, byteOffset=len(body), byteLength=len(data), **more)); body.extend(data); return len(j['bufferViews']) - 1
def picture(data, name, blend=False):
    j['images'].append(dict(bufferView=view(data), mimeType='image/png', name=name)); j['textures'].append(dict(source=len(j['images']) - 1, sampler=0))
    j['materials'].append(dict(name=name, alphaMode='BLEND' if blend else 'OPAQUE', pbrMetallicRoughness=dict(baseColorTexture={'index': len(j['textures']) - 1}, metallicFactor=0, roughnessFactor=1))); return len(j['materials']) - 1
for file in (a for a in args if '=' not in a):
    data = Path(file).read_bytes(); n = struct.unpack('<I', data[12:16])[0]; h, b = json.loads(data[20:20 + n]), data[28 + n:]
    assert not h.get('skins'), file + ' has bones'
    raw = lambda i: b[h['bufferViews'][i].get('byteOffset', 0):][:h['bufferViews'][i]['byteLength']]; views, acc, mats = {}, {}, {}
    def accessor(i):
        if i not in acc:
            a = dict(h['accessors'][i]); v = a['bufferView']
            if v not in views: views[v] = view(raw(v), **{k: h['bufferViews'][v][k] for k in ('byteStride', 'target') if k in h['bufferViews'][v]})
            a['bufferView'] = views[v]; j['accessors'].append(a); acc[i] = len(j['accessors']) - 1
        return acc[i]
    def material(i):
        if i not in mats:
            m = h['materials'][i]; t = m.get('pbrMetallicRoughness', {}).get('baseColorTexture')
            if not t: j['materials'].append(m); mats[i] = len(j['materials']) - 1; return mats[i]
            src = h['images'][h['textures'][t['index']]['source']]
            mats[i] = picture(raw(src['bufferView']), Path(file).stem + str(i), m.get('alphaMode') == 'BLEND')
        return mats[i]
    for node in h['nodes']:
        if 'mesh' not in node: continue
        assert 'children' not in node and node['name'] not in [x['name'] for x in j['nodes']], node['name']
        mesh = json.loads(json.dumps(h['meshes'][node['mesh']]))
        for p in mesh['primitives']:
            p['attributes'] = {k: accessor(v) for k, v in p['attributes'].items()}
            if 'indices' in p: p['indices'] = accessor(p['indices'])
            if 'material' in p: p['material'] = material(p['material'])
        j['meshes'].append(mesh); j['nodes'].append({**node, 'mesh': len(j['meshes']) - 1})
for i, (name, file) in enumerate(a.split('=') for a in args if '=' in a):
    x = i * 3; p = np.float32([[x, -9, 0], [x + 2, -9, 0], [x + 2, -7, 0], [x, -7, 0]]); at = {}
    for key, arr, kind, comp in (('POSITION', p, 'VEC3', 5126), ('NORMAL', np.tile(np.float32([0, 0, 1]), (4, 1)), 'VEC3', 5126), ('TEXCOORD_0', np.float32([[0, 1], [1, 1], [1, 0], [0, 0]]), 'VEC2', 5126), ('I', np.uint16([0, 1, 2, 0, 2, 3]), 'SCALAR', 5123)):
        a = dict(bufferView=view(arr.tobytes()), componentType=comp, count=arr.size if key == 'I' else len(arr), type=kind)
        if key == 'POSITION': a.update(min=p.min(0).tolist(), max=p.max(0).tolist())
        j['accessors'].append(a); at[key] = len(j['accessors']) - 1
    ind = at.pop('I'); j['meshes'].append(dict(name='Card' + name, primitives=[dict(attributes=at, indices=ind, material=picture(Path(file).read_bytes(), name.upper(), True))])); j['nodes'].append(dict(name='Card' + name, mesh=len(j['meshes']) - 1))
while len(body) % 4: body.append(0)
j['buffers'] = [{'byteLength': len(body)}]; j['scenes'][0]['nodes'] = list(range(len(j['nodes']))); head = json.dumps(j, separators=(',', ':')).encode(); head += b' ' * (-len(head) % 4)
out.write_bytes(struct.pack('<4sIIII', b'glTF', 2, 28 + len(head) + len(body), len(head), 0x4E4F534A) + head + struct.pack('<II', len(body), 0x004E4942) + body); print(out.name, len(j['nodes']), 'meshes', len(j['images']), 'pictures', len(body) // 1000, 'kB')
