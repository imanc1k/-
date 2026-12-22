"""Geometry of the game's MeshParts from the Blender files, scaled to a box of size 1 round the middle, for film.mjs.
python3 film_meshes.py OUT.json"""
import json, struct, sys
from pathlib import Path
import numpy as np

KIND = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
models, out = Path(__file__).parent.parent / 'models', {}
for file in ('ice_lance', 'dragon_head', 'cube_frame', 'vortex', 'rocks'):
    data = (models / f'{file}.glb').read_bytes()
    size = struct.unpack('<I', data[12:16])[0]
    head, body = json.loads(data[20:20 + size]), data[28 + size:]

    def read(index):
        a = head['accessors'][index]
        view, width = head['bufferViews'][a['bufferView']], WIDTH[a['type']]
        return np.frombuffer(body, KIND[a['componentType']], a['count'] * width, view.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, width)

    for node in head['nodes']:
        if 'mesh' not in node: continue
        points, normals = [], []
        for part in head['meshes'][node['mesh']]['primitives']:
            index, own = read(part['indices']).ravel(), part['attributes'].get('NORMAL')
            p = read(part['attributes']['POSITION'])[index]
            a, b, c = p.reshape(-1, 3, 3).transpose(1, 0, 2)
            flat = np.cross(b - a, c - a)
            flat /= np.maximum(np.linalg.norm(flat, axis=1, keepdims=True), 1e-9)
            points.append(p)
            normals.append(np.repeat(flat, 3, 0) if own is None else read(own)[index])
        p, n = np.concatenate(points), np.concatenate(normals)
        low, high = p.min(0), p.max(0)
        p = (p - (low + high) / 2) / np.maximum(high - low, 1e-6)
        out[node['name']] = {'p': p.round(4).ravel().tolist(), 'n': n.round(3).ravel().tolist()}
json.dump(out, open(sys.argv[1], 'w'))
print(len(out), 'meshes')
