"""The entrance of the thunder dragon: motion, cave, lightning and camera. Usage: boss_anim.py DIR OUTDIR from to step [width height samples]"""
import sys, math, bpy, numpy as np
from mathutils import Matrix, Vector, Quaternion, Euler
sys.path.insert(0, __file__.rsplit('/', 1)[0]); from boss_sculpt import curve, unit, fbm, SHOULDER, ELBOW, WRIST, W0, W1, W2, TIPS
LENGTH = 9.0; FPS = 24
def keys(t, k):
    """value at t from (time, value[, ease]) points; ease: s smooth, i speeds up, o slows down, b overshoots"""
    if t <= k[0][0]: return np.array(k[0][1], float)
    for a, b in zip(k, k[1:]):
        if t < b[0]:
            x = (t-a[0])/(b[0]-a[0]); e = b[2] if len(b) > 2 else 's'
            x = {'s': x*x*(3-2*x), 'i': x**2.2, 'o': 1-(1-x)**2.6, 'b': 1+2.2*(x-1)**3+1.2*(x-1)**2}[e]; return np.array(a[1], float)*(1-x)+np.array(b[1], float)*x
    return np.array(k[-1][1], float)
DOWN, HOLD = -36., -15.
ROOT = [(1.15, DOWN), (1.9, HOLD, 'o'), (2.5, HOLD-.8), (3.05, HOLD-2.2), (3.75, 1.8, 'o'), (4.5, 0), (5.0, -.9), (5.5, .7, 'o'), (7.2, .2), (8.2, 0)]
CHEST = [(1.2, -14), (2.9, -22), (3.6, 10, 'o'), (4.5, 2), (5.0, 11), (5.45, -9, 'o'), (7.0, -7), (8.0, 0)]
NECK = [(1.2, -34), (3.0, -40), (3.7, 9, 'o'), (4.4, 0), (5.0, 15), (5.45, -10, 'o'), (7.0, -7), (8.0, 0)]
HEADP = [(1.2, -20), (3.0, -28), (3.7, 34, 'o'), (4.4, 2), (5.0, 8), (5.45, 27, 'o'), (7.0, 24), (8.0, 0)]
JAWO = [(3.1, 0), (3.6, 18), (4.3, 4), (5.0, 7), (5.4, 44, 'o'), (6.8, 40), (7.5, 5), (8.4, 9)]
YAW = [(4.0, 0), (5.0, -5), (5.5, 0), (6.1, 5), (6.7, -5), (7.4, 0), (8.6, -7)]
FOLD = [(3.7, 1), (4.35, .82, 'i'), (4.75, -.06, 'o'), (5.05, .05), (5.5, -.07, 'o'), (7.0, 0)]
FLAP = [(3.7, 0), (4.4, 26), (4.8, -8, 'o'), (5.1, 10), (5.6, 16, 'o'), (7.4, 0)]
TUCK = [(3.0, 1), (3.75, 0)]                                            # wings trail below the body until it leaps out
GRAB = {'L': 1.55, 'R': 2.15}
rot = lambda a, axis: Quaternion(axis, math.radians(a)); X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
turn = lambda a, b: Vector(a).rotation_difference(Vector(b))
def arm_ik(shoulder, target, side):
    """directions of the upper and lower arm so that the wrist reaches the target; the elbow points outwards and back"""
    a, b = np.linalg.norm(np.subtract(ELBOW, SHOULDER)), np.linalg.norm(np.subtract(WRIST, ELBOW)); d = np.array(target)-shoulder; L = min(np.linalg.norm(d), (a+b)*.995); d = unit(d); L = max(L, abs(a-b)+.2)
    c = (a*a+L*L-b*b)/(2*a*L); out = np.array([side*.8, -.75, .15]); out = unit(out-d*(out@d)); e = d*c+out*math.sqrt(max(1-c*c, 0)); return e, unit(d*L-e*a)
def state(t):
    """(root offset, {bone: rotation relative to its parent, in model axes})"""
    breathe = math.sin(t*2.1); g = {}; out = {}; z = float(keys(t, ROOT)); shake = keys(t, [(5.3, 0), (5.5, 1), (6.8, .8), (7.2, 0)])
    def put(n, parent, q): out[n] = q; g[n] = (g[parent] @ q) if parent else q
    yaw, neck, tremble = float(keys(t, YAW)), float(keys(t, NECK)), float(shake)*math.sin(t*46)
    put('Root', None, Quaternion()); put('Spine', 'Root', rot(float(keys(t, CHEST))*.4, X)); put('Chest', 'Spine', rot(float(keys(t, CHEST))*.6+.8*breathe, X) @ rot(yaw*.3, Z))
    for i, w in enumerate((.8, 1.1, 1.15, .95)): put(f'Neck{i+1}', 'Chest' if i == 0 else f'Neck{i}', rot(yaw*.5+1.2*math.sin(t*1.3-i*.5), Z) @ rot(neck*w+1.2*math.sin(t*2.1-i*.6)+.25*tremble, X))
    put('Head', 'Neck4', rot(yaw*.5, Z) @ rot(float(keys(t, HEADP))+1.5*math.sin(t*2.1-2)+.6*tremble, X) @ rot(1.5*math.sin(t*1.1), Y)); put('Jaw', 'Head', rot(25-float(keys(t, JAWO))+1.2*tremble, X))
    offset = np.array([0, 0, z]); from boss_rig_data import REST; chest = REST['Chest']; spine = REST['Spine']; root = REST['Root']
    p = {'Root': root+offset}; p['Spine'] = p['Root']+np.array(g['Root'] @ Vector(spine-root)); p['Chest'] = p['Spine']+np.array(g['Spine'] @ Vector(chest-spine)); fold, flap = float(keys(t, FOLD)), float(keys(t, FLAP))+2.5*math.sin(t*2.1+.6)
    for s, n in ((1, 'R'), (-1, 'L')):
        m = np.array([s, 1, 1]); sh = p['Chest']+np.array(g['Chest'] @ Vector(np.array(SHOULDER)*m-chest)); T = GRAB[n]; rest = np.array(WRIST)*m
        aim = keys(t, [(T-.42, (4.6*s, 3.6, -20)), (T-.12, (7.0*s, 4.6, 7.5), 'o'), (T, rest, 'i'), (9, rest)]); up, lo = arm_ik(sh, aim, s)
        qa = turn(np.subtract(ELBOW, SHOULDER)*m, up); ql = turn(np.subtract(WRIST, ELBOW)*m, lo); grip = float(keys(t, [(T-.2, 1), (T, 0, 'i')])); qh = Quaternion().slerp(ql @ rot(30, X), grip)
        out['ArmUpper'+n] = g['Chest'].inverted() @ qa; out['ArmLower'+n] = qa.inverted() @ ql; out['Hand'+n] = ql.inverted() @ qh
        fl = rot(-s*flap, Y) @ rot(s*flap*.25, Z); w = g['Chest'] @ fl; f = w @ rot(-s*flap*.45*math.sin(t*6-1), Y); k = max(fold, 0); over = min(fold, 0)
        spread = rot(s*over*60, Z); w, f = spread @ w, spread @ f; tuck = float(keys(t, TUCK)); wq = w.slerp(turn((W1-W0)*m, np.array([.30*s, -.50, .80])).slerp(turn((W1-W0)*m, np.array([.25*s, -.45, -.85])), tuck), k); fq = f.slerp(turn((W2-W1)*m, np.array([.05*s, .10, 1.])).slerp(turn((W2-W1)*m, np.array([.02*s, .15, -1.])), tuck), k); out['Wing'+n] = g['Chest'].inverted() @ wq; out['Fore'+n] = wq.inverted() @ fq
        for i in range(4): q = fq.slerp(turn((np.array(TIPS[i][2])-W2)*m, np.array([(.16-.03*i)*s, -.30-.05*i, -.95])), k); out[f'Finger{i+1}{n}'] = fq.inverted() @ q @ rot(-s*3*math.sin(t*2.1-1-i*.4), Y)
    return offset, out

if __name__ == '__main__':
    D, OUT = sys.argv[1:3]; A, B_, STEP = (float(x) for x in sys.argv[3:6]); WI, HE, SA = (int(x) for x in (sys.argv[6:9] or (640, 360, 10)))
    bpy.ops.wm.open_mainfile(filepath=f'{D}/boss.blend'); import addon_utils; addon_utils.enable('cycles'); sc = bpy.context.scene; ob = bpy.data.objects; rig = ob['Rig']
    for o in list(ob):
        if o.get('scenery') and o.name.split('.')[0] not in ('Sphere',) or o.type in ('LIGHT', 'CAMERA'): ob.remove(o)
    for o in list(ob):
        if o.name.startswith(('Sphere', 'Circle')) and o.get('scenery'): ob.remove(o)
    sys.argv = ['x', D, '', 'none']; lin = lambda c: ((np.array(c)+.055)/1.055)**2.4
    def mat(name, color, rough, glow=None, power=0.):
        m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*lin(color), 1); b.inputs['Roughness'].default_value = rough
        if glow: b.inputs['Emission Color'].default_value = (*lin(glow), 1); b.inputs['Emission Strength'].default_value = power
        return m
    def mesh(name, v, f, m): me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, p)) for p in v], [], [tuple(map(int, q)) for q in f]); me.materials.append(m); o = ob.new(name, me); sc.collection.objects.link(o); return o
    rock, dark, hot = mat('CaveRock', (.20, .19, .27), .9), mat('Pit', (.03, .03, .06), .95), mat('Arc', (.4, .7, 1), .3, (.45, .76, 1.), 7.); gems = [mat('GemC', (.1, .5, .9), .2, (.15, .62, 1.), 3.), mat('GemV', (.4, .2, .9), .2, (.48, .24, 1.), 3.)]
    r = np.random.default_rng(5)
    # cave: floor with a hole, wall and vault with an opening to the sky
    def lathe(prof, n, noise, seed, m, name, power):
        a = np.linspace(0, 2*np.pi, n, endpoint=False); P = np.array([[(q*np.cos(x), q*np.sin(x), z) for x in a] for q, z in prof]).reshape(-1, 3); amp = np.repeat(noise, n)[:, None]; w = fbm(P, power, seed, 4)[:, None]; P = P+unit(P*[1, 1, .4])*w*amp+np.stack([fbm(P, power*2, seed+k, 2) for k in (1, 2, 3)], 1)*amp*.25
        i = np.arange((len(prof)-1)*n); j = i//n*n+(i+1) % n; return mesh(name, P, np.vstack([np.stack([i, j, j+n], 1), np.stack([i, j+n, i+n], 1)]), m)
    lathe([(11.8, -40), (12.3, -20), (12.2, -7), (12.4, -2), (13.2, .5), (15.5, .7), (18, .1), (24, 0), (32, 0), (42, .2), (52, .8)], 96, [1, 1, .9, .8, .55, .5, .25, .12, .12, .3, .6], 1, rock, 'Ground', .55)
    lathe([(50, -1), (51, 6), (53, 13), (53, 21), (50, 29), (44, 37), (35, 43), (25, 47), (20, 51), (19, 60)], 84, [3, 3.6, 3.8, 3.6, 3.4, 3.4, 3, 2.4, 1.8, 1.5], 8, rock, 'Vault', .16)
    def cone(at, to, w, seg, m, seed): g = np.random.default_rng(seed); C, _ = curve([at, (np.array(at)+to)/2+g.normal(size=3)*w*.2, to], 6); a = np.linspace(0, 2*np.pi, seg, endpoint=False); R = w*np.array([1.25, .92, .7, .46, .24, .02])*g.uniform(.85, 1.15, 6); d = unit(np.array(to)-at); s = unit(np.cross(d, [.3, .5, .81])); u = np.cross(d, s); P = (C[:, None]+(s*np.cos(a)[:, None]+u*np.sin(a)[:, None])[None]*R[:, None, None]*g.uniform(.8, 1.2, (6, seg, 1))).reshape(-1, 3); i = np.arange(5*seg); j = i//seg*seg+(i+1) % seg; return mesh('Stone', P, np.vstack([np.stack([i, j, j+seg], 1), np.stack([i, j+seg, i+seg], 1)]), m)
    for i in range(44): a = r.uniform(0, 6.28); q = r.uniform(26, 46); z = 47-14*((q-22)/26)**2; x, y = q*math.cos(a), q*math.sin(a); cone((x, y, z+3), (x+r.uniform(-1, 1), y+r.uniform(-1, 1), z-r.uniform(5, 15)), r.uniform(1.2, 2.8), 7, rock, i)
    for i in range(34): a = r.uniform(-.5, math.pi+.5); q = r.uniform(36, 48); k = r.uniform(1.4, 3.2); x, y = q*math.cos(a), -q*math.sin(a); cone((x, y, -1), (x+r.uniform(-1, 1), y, k*r.uniform(2, 4.4)), k, 7, rock, 60+i)
    for i in range(15):                                                    # glowing crystal clusters
        a = [-.35, .2, .75, 1.25, 1.75, 2.3, 2.85, 3.4, -.7, 3.9, 1.5, .5, 2.6, -.1, 3.2][i]; q = r.uniform(33, 44); x, y = q*math.cos(a), -q*math.sin(a); k = r.uniform(.9, 1.5)
        for c in range(5): e = r.normal(size=3)*[.5, .5, .1]+[0, 0, 1]; cone((x+e[0]*1.5, y+e[1]*1.5, -.5), np.array([x, y, 0])+[e[0]*3, e[1]*3, 0]+unit(e)*k*r.uniform(3, 7), k*.42, 5, gems[i % 2], 200+i*9+c)
    for i in range(24): a = i/24*2*np.pi+r.uniform(-.1, .1); k = r.uniform(1.1, 2.0); q = r.uniform(12.6, 14.2); cone((q*math.cos(a)*1.05, q*math.sin(a)*1.05, -.8), (q*math.cos(a)*.98, q*math.sin(a)*.98, k*1.3), k, 6, rock, 400+i)
    core = mesh('Core', [(11.5*math.cos(x), 11.5*math.sin(x), 0) for x in np.linspace(0, 6.28, 40)], [tuple(range(40))], mat('Abyss', (0, .02, .06), .9, (.10, .42, 1.), 2.)); core_b = core.active_material.node_tree.nodes['Principled BSDF']
    def lamp(kind, at, power, color, size=2., to=None):
        l = bpy.data.lights.new('l', kind); l.energy = power; l.color = color; o = ob.new('l', l); o.location = at; sc.collection.objects.link(o)
        if kind == 'AREA': l.size = size; o.rotation_euler = (Vector(to)-Vector(at)).to_track_quat('-Z', 'Y').to_euler()
        else: l.shadow_soft_size = size
        return l, o
    lamp('AREA', (0, -4, 52), 17000, (.50, .66, 1.), 26, (0, 0, 0)); lamp('AREA', (-26, 32, 28), 6500, (.86, .88, 1.), 12, (0, 0, 14)); lamp('AREA', (-30, -24, 26), 21000, (.62, .32, 1.), 10, (0, 0, 14)); lamp('AREA', (32, -22, 22), 21000, (.22, .6, 1.), 10, (0, 0, 14))
    pit, _ = lamp('POINT', (0, 0, -8), 0, (.25, .62, 1.), 5); flash, _ = lamp('POINT', (0, 8, 20), 0, (.55, .8, 1.), 3); front, front_o = lamp('AREA', (0, 40, 16), 9000, (.8, .86, 1.), 14, (0, 0, 14))
    w = bpy.data.worlds.new('sky'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.03, .04, .10, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.
    chunks = []; g = np.random.default_rng(12)                               # rocks thrown by the claws and by the leap
    for i in range(46): T = 1.55 if i < 6 else 2.15 if i < 12 else 3.18; s = -1 if i < 6 else 1; a = g.uniform(0, 6.28); at = np.array([8.6*s, 6, 1.]) if i < 12 else np.array([9*math.cos(a), 9*math.sin(a), 0]); v = np.array([math.cos(a), math.sin(a), 0])*g.uniform(4, 11)+[0, 0, g.uniform(11, 22) if i < 12 else g.uniform(18, 36)]; k = g.uniform(.2, .6) if i < 12 else g.uniform(.35, 1.2); o = cone((0, 0, -k*.7), (0, 0, k*.9), k*.7, 5, rock, 700+i); chunks.append((o, T, at, v, g.normal(size=3)*5))
    cam = bpy.data.cameras.new('c'); co = ob.new('c', cam); sc.collection.objects.link(co); sc.camera = co
    CAM = [(0, (-7, 34, 5.5)), (1.3, (-5, 30, 4.2)), (2.9, (4, 27, 4.0)), (3.7, (6, 35, 5.0), 'o'), (4.6, (3, 45, 6.5)), (5.3, (-2, 40, 9)), (6.8, (-6, 35, 11)), (9, (-15, 47, 8))]
    LOOK = [(0, (0, 2, 0)), (1.3, (-2, 3, .5)), (2.1, (1, 3, .8)), (3.0, (0, 2, 2)), (3.75, (0, 0, 13), 'o'), (4.7, (0, 0, 15.5)), (5.4, (0, 3, 17)), (6.8, (0, 3, 17)), (9, (0, 0, 14))]; ZOOM = [(0, 26), (2.9, 27), (3.7, 22), (4.7, 22), (5.5, 27, 'o'), (6.8, 28), (9, 26)]
    sc.render.engine = 'CYCLES'; cy = sc.cycles; cy.samples = SA; cy.use_denoising = True; cy.max_bounces = 3; cy.diffuse_bounces = 1; sc.render.use_persistent_data = True; sc.render.resolution_x, sc.render.resolution_y = WI, HE; sc.render.image_settings.file_format = 'PNG'
    sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.view_settings.exposure = .1
    for m in bpy.data.materials: m.cycles.emission_sampling = 'NONE'          # glowing things are seen, the lamps do the lighting: much faster
    cy.use_adaptive_sampling = True; cy.adaptive_threshold = .08; cy.max_bounces = 2; cy.transparent_max_bounces = 2; cy.denoising_quality = 'FAST'; sc.render.threads_mode = 'AUTO'
    rig.rotation_mode = 'QUATERNION'; restq = {b.name: b.matrix_local.to_quaternion() for b in rig.data.bones}
    def bolt(a, b, seed, w, out):
        h = np.random.default_rng(seed); n = 33; L = np.linalg.norm(np.subtract(b, a)); p = np.linspace(a, b, n); d = np.zeros((n, 3)); step = 32
        while step > 1:                                                    # midpoint displacement: big bends, then small jags
            d[step//2::step] = (d[:-1:step]+d[step::step])/2+h.normal(size=(32//step, 3))*L*.075*(step/32)**.85; step //= 2
        p += d; q = p+unit(np.cross(p-np.array(co.location), np.gradient(p, axis=0)))*w*np.linspace(1, .5, n)[:, None]; q2 = 2*p-q; m = len(out[0]); out[0] += list(q)+list(q2); out[1] += [(m+i, m+i+1, m+n+i+1, m+n+i) for i in range(n-1)]
    from boss_sculpt import ss
    for k in range(int(round((B_-A)/STEP))):
        t = A+k*STEP; f = int(round(t*FPS)); offset, pose = state(t); beat = np.random.default_rng(f//2)
        for n, q in pose.items(): pb = rig.pose.bones[n]; pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = restq[n].inverted() @ q @ restq[n]
        rig.pose.bones['Root'].location = restq['Root'].inverted() @ Vector(offset)
        bump = sum(a*np.exp(-(t-T)*d) for T, a, d in ((1.55, .5, 6), (2.15, .6, 6), (3.2, 1.0, 2.4), (4.75, .45, 5)) if t >= T)+.10*float(ss(.2, 1.2, t))*(t < 1.5)+.12*float(ss(2.4, 3.1, t))*(t < 3.2)+.45*float(keys(t, [(5.3, 0), (5.45, 1), (6.7, .7), (7.1, 0)]))
        at, to = keys(t, CAM), keys(t, LOOK); j = np.random.default_rng(f).normal(size=6)*bump; co.location = at+j[:3]*.30; co.rotation_euler = (Vector(to+j[3:]*.35)-co.location).to_track_quat('-Z', 'Y').to_euler(); cam.lens = float(keys(t, ZOOM))
        glow = float(keys(t, [(0, .25), (1.2, .8), (2.4, .9), (3.1, 3.2, 'i'), (3.3, 5), (4.2, 1.0), (9, .7)]))*(1+.25*beat.normal()); pit.energy = 26000*glow; core.location.z = float(keys(t, [(0, -9), (3.1, -5), (4, -7)])); core_b.inputs['Emission Strength'].default_value = 3.*glow
        roar = float(keys(t, [(5.3, 0), (5.45, 1), (6.7, .8), (7.1, 0)])); flash.energy = 60000*(1.6*math.exp(-abs(t-3.3)*5)*(t > 3.1)+1.1*math.exp(-(t-4.72)*7)*(t > 4.72)+roar*beat.uniform(.1, .7)); front.energy = 9000*float(ss(2.8, 4.2, t))+700
        for o, T, p, v, s in chunks: d = t-T; o.hide_render = d < 0 or d > 3; q = p+v*max(d, 0)+np.array([0, 0, -21*max(d, 0)**2]); q[2] = max(q[2], .15); o.location = q; o.rotation_euler = s*min(max(d, 0), 1.6)
        arcs = [[], []]; S = f//2*31
        if t < 3.1:
            for i in range(1+int(3*glow)): a = beat.uniform(0, 6.28); b = a+beat.uniform(.5, 1.6); bolt((11*math.cos(a), 11*math.sin(a), -6), (12.8*math.cos(b), 12.8*math.sin(b), 1.4), S+i, .055, arcs)
        if 3.12 < t < 3.75:
            for i in range(9): a = beat.uniform(0, 6.28); bolt((10*math.cos(a), 10*math.sin(a), -4), (beat.uniform(-9, 9), beat.uniform(-9, 4), 54), S+i, .20*(1-(t-3.12)/.8), arcs)
        if 4.7 < t < 5.05 or roar > .1:
            for i in range(7): s = 1 if i % 2 else -1; tip = rig.matrix_world @ rig.pose.bones[f'Finger{i % 4+1}{"R" if s > 0 else "L"}'].tail if k else Vector((20*s, -6, 18)); e = (s*beat.uniform(16, 34), beat.uniform(-20, 14), 0) if i < 5 else (beat.uniform(-14, 14), beat.uniform(-16, 0), 48); bolt(tip, e, S+i, .10, arcs)
        elif t > 7:
            if beat.random() < .6: s = beat.choice([-1, 1]); bolt((s*18, -7, 18), (s*22, beat.uniform(-8, 8), 0), S, .055, arcs)
        old = ob.get('Arcs'); old and ob.remove(old)
        if arcs[0]: mesh('Arcs', *arcs, hot).name = 'Arcs'
        sc.render.filepath = f'{OUT}/{f:04d}.png'; bpy.context.view_layer.update(); bpy.ops.render.render(write_still=True); print('frame', f, flush=True)
