"""Geometry of the game's MeshParts from the Blender files, scaled to a box of size 1 round the middle, for film.mjs.
python3 film_meshes.py OUT.json"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image

KIND = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
models, out = Path(__file__).parent.parent / 'models', {}
for file in ('ice_lance', 'dragon_head', 'cube_frame', 'vortex', 'rocks', 'heroes', 'titan', 'wyrm', 'ice', 'atom', 'wind', 'water', 'venom', 'stone', 'storm', 'dawn', 'fiend', 'costume', 'crate', 'tendril', 'pets', 'void', 'prism', 'map', 'base', 'base_2', 'base_3', 'base_4', 'base_5', 'world'):
    data = (models / f'{file}.glb').read_bytes()
    size = struct.unpack('<I', data[12:16])[0]
    head, body = json.loads(data[20:20 + size]), data[28 + size:]

    def read(index):
        a = head['accessors'][index]
        view, width = head['bufferViews'][a['bufferView']], WIDTH[a['type']]
        return np.frombuffer(body, KIND[a['componentType']], a['count'] * width, view.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, width)

    def painted(part):  # the colours of the picture at the corners, for the shapes that carry one
        material = head['materials'][part['material']] if 'material' in part else {}
        found = material.get('pbrMetallicRoughness', {}).get('baseColorTexture')
        if not found or 'TEXCOORD_0' not in part['attributes']: return None
        view = head['bufferViews'][head['images'][head['textures'][found['index']]['source']]['bufferView']]
        start = view.get('byteOffset', 0)
        im = np.asarray(Image.open(io.BytesIO(body[start:start + view['byteLength']])).convert('RGB'))
        uv = read(part['attributes']['TEXCOORD_0'])[read(part['indices']).ravel()] % 1
        return im[(uv[:, 1] * im.shape[0]).astype(int).clip(0, im.shape[0] - 1), (uv[:, 0] * im.shape[1]).astype(int).clip(0, im.shape[1] - 1)] / 255

    for node in head['nodes']:
        if 'mesh' not in node: continue
        points, normals, colors, joints = [], [], [], []
        for part in head['meshes'][node['mesh']]['primitives']:
            index, own = read(part['indices']).ravel(), part['attributes'].get('NORMAL')
            p = read(part['attributes']['POSITION'])[index]
            a, b, c = p.reshape(-1, 3, 3).transpose(1, 0, 2)
            flat = np.cross(b - a, c - a)
            flat /= np.maximum(np.linalg.norm(flat, axis=1, keepdims=True), 1e-9)
            points.append(p)
            if 'JOINTS_0' in part['attributes']:  # a row of bones along y: which one holds a corner, with its share of the next
                j, w = read(part['attributes']['JOINTS_0'])[index], read(part['attributes']['WEIGHTS_0'])[index]
                order = {n: i for i, n in enumerate(sorted(range(len(head['skins'][node['skin']]['joints'])), key=lambda n: head['nodes'][head['skins'][node['skin']]['joints'][n]]['name']))}
                joints.append((np.vectorize(order.get)(j) * w).sum(1))
            normals.append(np.repeat(flat, 3, 0) if own is None else read(own)[index])
            if file in ('heroes', 'titan', 'wyrm', 'ice', 'atom', 'wind', 'water', 'venom', 'stone', 'storm', 'dawn', 'fiend', 'costume', 'crate', 'tendril', 'pets', 'void', 'prism', 'map', 'base', 'base_2', 'base_3', 'base_4', 'base_5', 'world'): colors.append(painted(part))
        p, n = np.concatenate(points), np.concatenate(normals)
        low, high = p.min(0), p.max(0)
        p = (p - (low + high) / 2) / np.maximum(high - low, 1e-6)
        if colors: p, n = p * (-1, 1, -1), n * (-1, 1, -1)  # Studio's importer turns them half round
        out[node['name']] = {'p': p.round(4).ravel().tolist(), 'n': n.round(3).ravel().tolist()}
        if joints: out[node['name']]['j'] = np.concatenate(joints).round(3).tolist()
        if colors and colors[0] is not None: out[node['name']]['c'] = np.concatenate(colors).round(3).ravel().tolist()
skin = models.parent / 'textures' / 'void_skin.png'  # the shapes of the demon's powers wear another picture in the game (ID.VoidSkin): film_shot.luau asks for them as <Name>Void
def void(c):
    sys.path.insert(0, str(models.parent / 'src')); from void_textures import violet
    return violet((np.array(c) * 255).round().astype(np.uint8).reshape(-1, 3)).astype(float)
for name in [n for n in out if n.startswith('Fiend') and 'c' in out[n] and 'j' not in out[n]]: out[name + 'Void'] = {**out[name], 'c': (void(out[name]['c']) / 255).round(3).ravel().tolist()}
json.dump(out, open(sys.argv[1], 'w'))
print(len(out), 'meshes')
