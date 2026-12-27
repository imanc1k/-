"""The pets as meshes for the game: every piece that moves by itself is one mesh, each pet has one painted picture (colours, eyes, soft shadows).
python (with bpy, scikit-image) pet_meshes.py OUT_DIR [pet,pet]     writes OUT_DIR/pets.glb, one PNG for each and pieces.txt: the lines of PetData.PIECES"""
import collections, multiprocessing, os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from pet_kit import *
import pet_shapes

SIZE = 1024
OUT = sys.argv[1]
ALL = dict(pet_shapes.PETS, EggCoin=pet_shapes.egg, EggShard=lambda: pet_shapes.egg(True))

def surface(piece): # triangles of a piece
    from skimage.measure import marching_cubes
    lo, hi = piece.bounds(); cell = max((hi - lo).max() / 100, .012) * piece.fine
    axes = [np.arange(a, b + cell, cell) for a, b in zip(lo, hi)]; grid = np.stack(np.meshgrid(*axes, indexing='ij'), -1); flat = grid.reshape(-1, 3)
    d = np.concatenate([piece.dist(q) for q in np.array_split(flat, len(flat) // 60000 + 1)]).reshape(grid.shape[:3])
    v, f, _, _ = marching_cubes(d, 0, spacing=(cell,) * 3, gradient_direction='ascent'); return v + lo, f[:, ::-1]
def normals(piece, p, e=.004):
    g = np.stack([piece.dist(p + k) - piece.dist(p - k) for k in np.eye(3) * e], -1); return g / np.maximum(length(g), 1e-9)[:, None]
def shade(pieces, p, n): # soft shadow in the corners, 0..1
    out = np.zeros(len(p))
    for i, h in enumerate((.05, .12, .24, .42)):
        q = p + n * h; d = np.min([x.dist(q) for x in pieces if x.name not in ('Float',) and not x.name.startswith('Wing')] or [np.full(len(p), 9)], 0); out += np.clip(h - d, 0, h) / h * (.34, .3, .22, .14)[i]
    return np.clip(out, 0, 1)

def make(name):
    import bpy
    began = time.time(); bpy.ops.wm.read_factory_settings(use_empty=True); pieces = ALL[name](); is_egg = name.startswith('Egg'); parts = []
    def mesh(label, v, f, faces):
        me = bpy.data.meshes.new(label); me.from_pydata(v.tolist(), [], f.tolist()); o = bpy.data.objects.new(label, me); bpy.context.collection.objects.link(o)
        bpy.context.view_layer.objects.active = o; m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, faces / len(f)); m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='d')
        V, F = np.array([p.co[:] for p in o.data.vertices]), np.array([p.vertices[:] for p in o.data.polygons]); bpy.data.objects.remove(o); return V, F
    for p in pieces:
        v, f = surface(p); V, F = mesh(p.name, v, f, p.faces); n = normals(p, V)
        if is_egg: k = normals(p.whole, V); on = np.abs(p.whole.dist(V)) < .015; n[on] = k[on] # no seam as long as it is shut
        parts.append((p.name, p, V, F, n))
        look = next((q for q in p.paints if hasattr(q, 'eyes')), None)
        if look: # the eyelids: a thin skin just over the eyes, seen only when it blinks
            x, z, w, h, y = look.eyes; n = normals(p, v); on = (oval(np.abs(v[:, 0]) - x, v[:, 2] - z, w * 1.72, h * 1.32, 4) < 0) & (n[:, 1] < -.12) & (v[:, 1] < y); keep = on[f].all(1)
            used, idx = np.unique(f[keep], return_inverse=True); V, F = mesh('Lids', v[used], idx.reshape(-1, 3), 320); n = normals(p, V); parts.append(('Lids', p, V + n * .014, F, n))
    # one unwrapping for all, the head gets more room
    v, f, uvscale, base = [], [], [], 0
    for label, p, V, F, n in parts: k = {'Head': 1.35, 'Lids': 1.5, 'Float': .8}.get(label, .9); v.append(V * k + len(v) * 9); f.append(F + base); base += len(V)
    me = bpy.data.meshes.new('all'); me.from_pydata(np.concatenate(v).tolist(), [], np.concatenate(f).tolist()); o = bpy.data.objects.new('all', me); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=.004, area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    uv = np.empty(len(me.loops) * 2); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2)
    pic, filled, at, tris = np.zeros((SIZE, SIZE, 3)), np.zeros((SIZE, SIZE), bool), 0, []
    for label, p, V, F, n in parts:
        U = uv[at:at + len(F)]; at += len(F); X, Y, P, N, S = [], [], [], [], []; dark = shade(pieces, V, n)
        for t, u in zip(F, U * SIZE - .5):
            a, b = np.floor(u.min(0)).astype(int), np.ceil(u.max(0)).astype(int) + 1; gx, gy = np.meshgrid(np.arange(max(a[0], 0), min(b[0], SIZE)), np.arange(max(a[1], 0), min(b[1], SIZE)))
            gx, gy = gx.ravel(), gy.ravel(); e1, e2 = u[1] - u[0], u[2] - u[0]; det = e1[0] * e2[1] - e1[1] * e2[0]
            if abs(det) < 1e-9 or not len(gx): continue
            q0, q1 = gx - u[0, 0], gy - u[0, 1]; w1 = (q0 * e2[1] - q1 * e2[0]) / det; w2 = (e1[0] * q1 - e1[1] * q0) / det; w = np.stack([1 - w1 - w2, w1, w2], -1); slack = .8 / max(math.sqrt(abs(det)), .8); ok = w.min(1) > -slack
            w = np.clip(w[ok], 0, 1); w /= w.sum(1, keepdims=True); X.append(gx[ok]); Y.append(gy[ok]); P.append(w @ V[t]); N.append(w @ n[t]); S.append(w @ dark[t])
        X, Y, P, N, S = map(np.concatenate, (X, Y, P, N, S)); N /= np.maximum(length(N), 1e-9)[:, None]
        if label == 'Lids':
            look = next(q for q in p.paints if hasattr(q, 'eyes')); x, z, w, h, _ = look.eyes; keep = p.paints; p.paints = [q for q in keep if q is not look]; c, g = p.colour(P, N); p.paints = keep
            u, q = np.abs(P[:, 0]) - x, P[:, 2] - z; c, g = over(c, g, rgb('#1d1226'), inside(np.minimum(np.maximum(np.abs(np.hypot(u, (q - h * .35) * 1.15) - w * .95) - .02, q - h * .1), line(u, q, (w * .85, -h * .05), (w * 1.2, h * .12), .014))))
        else: c, g = p.colour(P, N)
        k = (1 - .5 * S * (1 - g) if not is_egg else 1 - 0 * S); light = .93 + .1 * N[:, 2] * (1 - g) # corners get deeper, not grey
        c = np.clip(c, 0, 1) ** (1 + (1 - k)[:, None] * np.array((.75, 1.0, .8))) * (1 - (1 - k) * .3)[:, None] * light[:, None]
        pic[Y, X] = np.clip(c, 0, 1); filled[Y, X] = True
    for _ in range(6): # colour runs over the seams
        s, m = np.zeros_like(pic), np.zeros((SIZE, SIZE))
        for a, b in ((0, 1), (0, -1), (1, 1), (1, -1)): r = np.roll(filled, b, a); s += np.roll(pic, b, a) * r[..., None]; m += r
        new = ~filled & (m > 0); pic[new] = s[new] / m[new][:, None]; filled |= new
    from PIL import Image
    pic[~filled] = pic[filled].mean(0); Image.fromarray((pic[::-1] * 255 + .5).astype(np.uint8)).save(f'{OUT}/{name}.png')
    at, out = 0, []
    for label, p, V, F, n in parts:
        low, high = V.min(0), V.max(0); mid = (low + high) / 2; out.append((label, np.array(p.pivot, float), mid, V - mid, F, n, uv[at:at + len(F)])); at += len(F)
    print(name, sum(len(q[4]) for q in out), 'triangles, top', round(max(q[2][2] + q[3][:, 2].max() for q in out if q[0] == ('Top' if is_egg else 'Head')), 2), f'{time.time() - began:.0f}s', flush=True); return name, out

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); names = sys.argv[2].split(',') if len(sys.argv) > 2 else list(ALL)
    with multiprocessing.get_context('spawn').Pool(4, maxtasksperchild=3) as pool: made = dict(pool.imap_unordered(make, names, chunksize=1))
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); lines, i = [], 0
    for name in names:
        m = bpy.data.materials.new('Pet' + name); m.use_nodes = True; node = m.node_tree.nodes.new('ShaderNodeTexImage'); node.image = bpy.data.images.load(os.path.abspath(f'{OUT}/{name}.png')); m.node_tree.links.new(node.outputs['Color'], m.node_tree.nodes['Principled BSDF'].inputs['Base Color']); row = []
        for label, pivot, mid, V, F, n, uv in made[name]:
            full = 'Pet' + name[0].upper() + name[1:] + label; me = bpy.data.meshes.new(full); me.from_pydata(V.tolist(), [], F.tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv.ravel()); me.polygons.foreach_set('use_smooth', [True] * len(F)); me.normals_split_custom_set_from_vertices(n.tolist())
            me.materials.append(m); o = bpy.data.objects.new(full, me); o.location = (i * 4, 0, 0); i += 1; bpy.context.collection.objects.link(o)
            # the importer of Studio turns the model: (x, y, z) of Blender becomes (-x, z, y), the pets look along -Z there
            q = mid - pivot; f3 = lambda a: f'Vector3.new({-a[0] + 0:.3f}, {a[2]:.3f}, {a[1]:.3f})'; row.append(f'{label} = {{ {f3(pivot)}, {f3(q)} }}')
        lines.append(f'\t{name} = {{ ' + ', '.join(row) + ' },')
    open(f'{OUT}/pieces.txt', 'w').write('\n'.join(lines) + '\n'); bpy.ops.export_scene.gltf(filepath=f'{OUT}/pets.glb', export_format='GLB', export_apply=True, export_yup=True)
