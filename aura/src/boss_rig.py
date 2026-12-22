"""Game-ready thunder dragon: light meshes, baked textures, skeleton. Usage: boss_rig.py DIR  (needs the .npz parts from boss_sculpt.py)
Writes boss.blend, boss.glb, boss_color.png, boss_glow.png, boss_normal.png"""
import sys, math, bpy, numpy as np, fast_simplification
sys.path.insert(0, __file__.rsplit('/', 1)[0]); D = sys.argv[1]; sys.argv = ['x', D, '', 'none']
import boss_scene as B
from boss_sculpt import curve, SPINE, SHOULDER, ELBOW, WRIST, W0, W1, W2, TIPS
sc = bpy.context.scene; ob = bpy.data.objects
BUDGET = {'body': 9000, 'head': 6000, 'jaw': 2400, 'wingbone': 6000, 'wingskin': 3600}
flat = lambda M: np.array(M)
def moved(v, M): M = flat(M); return v@M[:3, :3].T+M[:3, 3]
PLACE = {'head': B.HEAD, 'jaw': B.JAW}
# skeleton: name, parent, head, tail
S = lambda z: next(p for p in curve(SPINE, 2000)[0] if p[2] >= z); hd = lambda p, M=B.HEAD: moved(np.array([p], float), M)[0]
BONES = [('Root', None, S(-6.5), S(-1)), ('Spine', 'Root', S(-1), S(4.5)), ('Chest', 'Spine', S(4.5), S(10)), ('Neck1', 'Chest', S(10), S(13)), ('Neck2', 'Neck1', S(13), S(16)), ('Neck3', 'Neck2', S(16), S(19)), ('Neck4', 'Neck3', S(19), hd((0, -1.2, 0))), ('Head', 'Neck4', hd((0, -1.2, 0)), hd((0, 5.5, .3))), ('Jaw', 'Head', hd((0, -.3, -.3)), hd((0, 5, -.4), B.JAW))]
for s, n in ((1, 'R'), (-1, 'L')):
    m = np.array([s, 1, 1]); q = lambda p: np.array(p, float)*m
    BONES += [('ArmUpper'+n, 'Chest', q(SHOULDER), q(ELBOW)), ('ArmLower'+n, 'ArmUpper'+n, q(ELBOW), q(WRIST)), ('Hand'+n, 'ArmLower'+n, q(WRIST), q((8.2, 8, 1.2))), ('Wing'+n, 'Chest', q(W0), q(W1)), ('Fore'+n, 'Wing'+n, q(W1), q(W2))]
    BONES += [(f'Finger{i+1}{n}', 'Fore'+n, q(W2), q(TIPS[i][2])) for i in range(4)]
seg = {b[0]: (np.array(b[2]), np.array(b[3])) for b in BONES}
def weights(v, allowed, power):
    names = [n for n in seg if n.rstrip('RL').rstrip('1234') in allowed or n in allowed]; W = np.zeros((len(v), len(names)))
    for k, n in enumerate(names):
        a, b = seg[n]
        if n.startswith('Finger'): C = curve([p*np.array([1 if n[-1] == 'R' else -1, 1, 1]) for p in np.array(TIPS[int(n[-2])-1], float)], 24)[0]; d = np.min(np.linalg.norm(v[:, None]-C[None], axis=2), 1)
        else: h = np.clip((v-a)@(b-a)/((b-a)@(b-a)), 0, 1); d = np.linalg.norm(v-a-h[:, None]*(b-a), axis=1)
        side = 0 if n[-1] not in 'RL' or n in ('Neck', ) else np.where((v[:, 0] >= 0) == (n[-1] == 'R'), 0, 50); W[:, k] = 1/(d+side+.25)**power
    o = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o, 0, 1); W /= W.sum(1, keepdims=True); W[W < .02] = 0; return names, W/W.sum(1, keepdims=True)
RULE = {'body': (('Root', 'Spine', 'Chest', 'Neck', 'ArmUpper', 'ArmLower', 'Hand'), 5), 'wingbone': (('Wing', 'Fore', 'Finger'), 7), 'wingskin': (('Wing', 'Fore', 'Finger'), 4)}
open(__file__.rsplit('/', 1)[0]+'/boss_rig_data.py', 'w').write('"""Bone positions, written by boss_rig.py"""\nimport numpy as np\nREST = {'+', '.join(f'{b[0]!r}: np.array({[round(float(x), 3) for x in b[2]]})' for b in BONES)+'}\n')
arm = bpy.data.armatures.new('Rig'); rig = ob.new('Rig', arm); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
for n, p, a, b in BONES: e = arm.edit_bones.new(n); e.head, e.tail = a, b; e.parent = arm.edit_bones[p] if p else None; e.roll = 0
bpy.ops.object.mode_set(mode='OBJECT')
# light copies
low = []; plain = bpy.data.materials.new('Boss'); 
for n, budget in BUDGET.items():
    z = np.load(f'{D}/{n}.npz'); v = z['v'].astype(np.float64); v = moved(v, PLACE[n]) if n in PLACE else v
    v, f = fast_simplification.simplify(v.astype(np.float32), z['f'].astype(np.int32), 1-budget/len(z['f']), agg=5); o = B.obj('Low_'+n, v, f, plain); low.append(o); v = np.array([x.co for x in o.data.vertices])
    names, W = weights(v, *RULE[n]) if n in RULE else ([{'head': 'Head', 'jaw': 'Jaw'}[n]], np.ones((len(v), 1)))
    if n == 'head':                                                       # the back of the skull hands over to the neck
        k = np.clip(((v-np.array(B.HEAD.translation))@(flat(B.HEAD)[:3, 1]/1.22)+2.6)/1.4, 0, 1); names, W = ['Head', 'Neck4'], np.stack([.5+.5*k, .5-.5*k], 1)
    for i, g in enumerate(names): vg = o.vertex_groups.new(name=g); [vg.add([int(j)], float(W[j, i]), 'REPLACE') for j in np.nonzero(W[:, i])[0]]
    print(n, len(f), flush=True)
# one texture sheet for the five light meshes
for o in bpy.context.selected_objects: o.select_set(False)
for o in low: o.select_set(True)
bpy.context.view_layer.objects.active = low[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0015); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0015); bpy.ops.object.mode_set(mode='OBJECT')
SIZE = 2048; plain.use_nodes = True; N, L = plain.node_tree.nodes, plain.node_tree.links; img = {}
for k in ('color', 'glow', 'normal'):
    i = img[k] = bpy.data.images.new('boss_'+k, SIZE, SIZE, alpha=False); i.colorspace_settings.name = 'Non-Color' if k == 'normal' else 'sRGB'; t = N.new('ShaderNodeTexImage'); t.image = i; t.name = k
cy = sc.cycles; cy.samples = 1; cy.use_denoising = False; bk = sc.render.bake; bk.use_selected_to_active = True; bk.margin = 6; bk.use_clear = False; hi = {n: ob[n] for n in BUDGET}
for n, o in zip(BUDGET, low):
    for x in ob: x.select_set(False)
    hi[n].select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o; bk.cage_extrusion = .06 if n == 'wingskin' else .35; bk.max_ray_distance = .12 if n == 'wingskin' else .9
    for k, t in (('color', 'DIFFUSE'), ('glow', 'EMIT'), ('normal', 'NORMAL')):
        for x in N: x.select = False
        N[k].select = True; N.active = N[k]; bpy.ops.object.bake(type=t, pass_filter={'COLOR'} if t == 'DIFFUSE' else set())
for k, i in img.items(): i.filepath_raw = f'{D}/boss_{k}.png'; i.file_format = 'PNG'; i.save()
b = N['Principled BSDF']; b.inputs['Roughness'].default_value = .45; L.new(N['color'].outputs[0], b.inputs['Base Color']); L.new(N['glow'].outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 1.; nm = N.new('ShaderNodeNormalMap'); L.new(N['normal'].outputs[0], nm.inputs['Color']); L.new(nm.outputs[0], b.inputs['Normal'])
# teeth, claws, eyes, crystals follow one bone each
for o in list(ob):
    if o.type != 'MESH' or o in low: continue
    n = o.name.split('.')[0]
    if n in BUDGET: ob.remove(o); continue
    M = o.matrix_world.copy(); head = (M.translation-B.HEAD.translation).length < 6 and M.translation.z > 15; keep = n in ('TeethTop', 'TeethLow', 'Claws', 'Crystals') or head
    if not keep: o['scenery'] = 1; continue
    o.data.transform(M); o.matrix_world = B.Matrix.Identity(4); v = np.array([x.co for x in o.data.vertices])
    if n == 'Claws': names, W = weights(v, ('Hand',), 4)
    elif n == 'Crystals': names, W = weights(v, ('Root', 'Spine', 'Chest', 'Neck'), 6)
    else: names, W = [['Head', 'Jaw'][n == 'TeethLow']], np.ones((len(v), 1))
    for i, g in enumerate(names): vg = o.vertex_groups.new(name=g); [vg.add([int(j)], float(W[j, i]), 'REPLACE') for j in np.nonzero(W[:, i])[0]]
    low.append(o)
for o in low: md = o.modifiers.new('Rig', 'ARMATURE'); md.object = rig; o.parent = rig
bpy.ops.wm.save_as_mainfile(filepath=f'{D}/boss.blend'); total = 0
for o in ob: o.select_set(o in low or o == rig)
for o in low: total += len(o.data.polygons)
bpy.ops.export_scene.gltf(filepath=f'{D}/boss.glb', use_selection=True, export_animations=False); print('triangles', total, 'bones', len(BONES))
