"""The cave of the thunder dragon. Import `build`, or run: boss_cave.py OUT.glb   (with an entrance, for the game)"""
import sys, math, bpy, numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0]); from boss_sculpt import curve, unit, fbm
def build(mesh, rock, gems, gap=False):
    """mesh(name, vertices, faces, material); `gap` leaves the entrance open and nothing below the floor"""
    r = np.random.default_rng(5)
    # cave: floor with a hole, wall and vault with an opening to the sky
    def lathe(prof, n, noise, seed, m, name, power):
        a = np.linspace(0, 2*np.pi, n, endpoint=False); P = np.array([[(q*np.cos(x), q*np.sin(x), z) for x in a] for q, z in prof]).reshape(-1, 3); amp = np.repeat(noise, n)[:, None]; w = fbm(P, power, seed, 4)[:, None]; P = P+unit(P*[1, 1, .4])*w*amp+np.stack([fbm(P, power*2, seed+k, 2) for k in (1, 2, 3)], 1)*amp*.25
        i = np.arange((len(prof)-1)*n); j = i//n*n+(i+1) % n; F = np.vstack([np.stack([i, j, j+n], 1), np.stack([i, j+n, i+n], 1)])
        if gap: c = P[F].mean(1); side = np.abs(np.arctan2(c[:, 0], c[:, 1])); F = F[~((name == 'Vault') & (side < .235) & (c[:, 2] < 19)) & (c[:, 2] > -.9)]
        return mesh(name, P, F, m)
    lathe([(11.8, -40), (12.3, -20), (12.2, -7), (12.4, -2), (13.2, .5), (15.5, .7), (18, .1), (24, 0), (32, 0), (42, .2), (52, .8)], 96, [1, 1, .9, .8, .55, .5, .25, .12, .12, .3, .6], 1, rock, 'Ground', .55)
    lathe([(50, -1), (51, 6), (53, 13), (53, 21), (50, 29), (44, 37), (35, 43), (25, 47), (20, 51), (19, 60)], 84, [3, 3.6, 3.8, 3.6, 3.4, 3.4, 3, 2.4, 1.8, 1.5], 8, rock, 'Vault', .16)
    def cone(at, to, w, seg, m, seed): g = np.random.default_rng(seed); C, _ = curve([at, (np.array(at)+to)/2+g.normal(size=3)*w*.2, to], 6); a = np.linspace(0, 2*np.pi, seg, endpoint=False); R = w*np.array([1.25, .92, .7, .46, .24, .02])*g.uniform(.85, 1.15, 6); d = unit(np.array(to)-at); s = unit(np.cross(d, [.3, .5, .81])); u = np.cross(d, s); P = (C[:, None]+(s*np.cos(a)[:, None]+u*np.sin(a)[:, None])[None]*R[:, None, None]*g.uniform(.8, 1.2, (6, seg, 1))).reshape(-1, 3); i = np.arange(5*seg); j = i//seg*seg+(i+1) % seg; return mesh('Stone', P, np.vstack([np.stack([i, j, j+seg], 1), np.stack([i, j+seg, i+seg], 1)]), m)
    for i in range(44): a = r.uniform(0, 6.28); q = r.uniform(26, 46); z = 47-14*((q-22)/26)**2; x, y = q*math.cos(a), q*math.sin(a); cone((x, y, z+3), (x+r.uniform(-1, 1), y+r.uniform(-1, 1), z-r.uniform(5, 15)), r.uniform(1.2, 2.8), 7, rock, i)
    for i in range(34): a = r.uniform(-.5, math.pi+.5); q = r.uniform(36, 48); k = r.uniform(1.4, 3.2); x, y = q*math.cos(a), -q*math.sin(a); cone((x, y, -1), (x+r.uniform(-1, 1), y, k*r.uniform(2, 4.4)), k, 7, rock, 60+i)
    for i in range(15):                                                    # glowing crystal clusters
        a = [-.35, .2, .75, 1.25, 1.75, 2.3, 2.85, 3.4, -.7, 3.9, 1.5, .5, 2.6, -.1, 3.2][i]; q = r.uniform(33, 44); x, y = q*math.cos(a), -q*math.sin(a); k = r.uniform(.9, 1.5)
        for c in range(5): e = r.normal(size=3)*[.5, .5, .1]+[0, 0, 1]; cone((x+e[0]*1.5, y+e[1]*1.5, -.5), np.array([x, y, 0])+[e[0]*3, e[1]*3, 0]+unit(e)*k*r.uniform(3, 7), k*.42, 5, gems[i % 2], 200+i*9+c)
    for i in range(24): a = i/24*2*np.pi+r.uniform(-.1, .1); k = r.uniform(1.1, 2.0); q = r.uniform(12.6, 14.2); cone((q*math.cos(a)*1.05, q*math.sin(a)*1.05, -.8), (q*math.cos(a)*.98, q*math.sin(a)*.98, k*1.3), k, 6, rock, 400+i)
    if gap:                                                               # rocks around the entrance
        for s in (-1, 1):
            for k, (x, y, z, h) in enumerate(((13.5, 48, -1, 17), (15.5, 52, -1, 13), (12.6, 55, -1, 8))): cone((s*x, y, z), (s*(x-3.5), y-1, h), 3.4-.5*k, 7, rock, 500+k+(s > 0)*7)
        for k in range(7): x = (k-3)*4.1; cone((x, 50.5, 25), (x*1.02, 50, 19.5-1.6*(k % 3)), 2.1, 6, rock, 530+k)
    return r, cone
if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); parts = {}
    build(lambda n, v, f, m: parts.setdefault(m, []).append((np.array(v, float), np.array(f))), 'CaveRock', ['CrystalBlue', 'CrystalViolet'], True); total = 0
    for name, items in parts.items():
        V, F, o = [], [], 0
        for v, f in items: V.append(v); F.append(f+o); o += len(v)
        me = bpy.data.meshes.new(name); me.from_pydata(np.vstack(V).tolist(), [], np.vstack(F).tolist()); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); total += len(me.polygons); print(name, len(me.polygons))
    bpy.ops.export_scene.gltf(filepath=sys.argv[1]); print('triangles', total)
