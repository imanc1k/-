"""Pictures and frame of the atom cube for the game, made in Blender. Usage: cube_textures.py what (glass, burst, cosmos, galaxy, frame) [size samples]
Pictures go to textures/, the frame to models/cube_frame.glb. The glass and the star of rays are painted with numbers: they have to be clear and soft."""
import sys; WHAT = sys.argv[1]; SIZE, SPP = (int(x) for x in (sys.argv[2:4]+['512', '32'][len(sys.argv[2:4]):]))
RAW = '/tmp/cube/raw_%s.png' % WHAT; sys.argv = [sys.argv[0], RAW, WHAT, str(SIZE), str(SIZE), str(SPP)]
sys.path.insert(0, __file__.rsplit('/', 1)[0]); from fx_scene import *
from PIL import Image
ROOT = __file__.rsplit('/', 2)[0]
def save(rgb, alpha, name): Image.fromarray((np.clip(np.dstack([rgb, alpha]), 0, 1)*255).round().astype(np.uint8), 'RGBA').save(f'{ROOT}/textures/{name}.png')
if WHAT == 'burst': # blades of light in all directions, white: the game gives it a colour
    n = SIZE*2; y, x = (np.mgrid[0:n, 0:n]+.5)/n*2-1; r, a = np.hypot(x, y), np.arctan2(y, x); g = np.random.default_rng(11); light = np.zeros((n, n))
    for i in range(84): # every fourth one is a broad one
        at, broad = (i+g.uniform(-.7, .7))/84*2*np.pi-np.pi, i % 4 == 0
        wide, long, power = g.uniform(.03, .075) if broad else g.uniform(.006, .02), g.uniform(.6, 1.05) if broad else g.uniform(.3, 1.), g.uniform(.6, 1.3)
        d = np.abs((a-at+np.pi) % (2*np.pi)-np.pi); light += power*np.exp(-(d/(wide*(1+.012/(r+.02))))**2)*np.clip(1-r/long, 0, 1)**1.2*np.clip(r*9, 0, 1)**.5
    light = light*1.1+1.5*np.exp(-(r/.075)**2)+.55*np.exp(-r/.13)*np.clip(1-r, 0, 1); light = 1-np.exp(-light*1.2); light *= np.clip((1-r)*8, 0, 1)
    light = light.reshape(SIZE, 2, SIZE, 2).mean((1, 3)); save(np.ones((SIZE, SIZE, 3)), light, 'ult_burst'); sys.exit()
if WHAT == 'glass': # light bent at the edges falls apart into its colours, two reflections run across
    n = SIZE; y, x = np.mgrid[0:n, 0:n]/(n-1); out = np.zeros((n, n, 3)); r = np.random.default_rng(4); bell = lambda d, w: np.exp(-(d/w)**2)
    def soft(t, k): return np.interp(t, np.linspace(0, 1, k), r.uniform(0, 1, k)**1.5) # how strong a band is along the side
    bands = ((.030, .016, (.35, .35, 1.)), (.048, .016, (.2, .9, 1.)), (.066, .018, (.9, 1., .95)), (.088, .02, (1., .8, .3)), (.112, .024, (1., .35, .65)), (.15, .05, (.5, .2, 1.)))
    for i, (d, t) in enumerate(((x, y), (1-x, y), (y, x), (1-y, x))):
        w = soft(t, 7)[..., None]
        for at, width, c in bands: out += bell(d-at*(1+.6*soft(t, 5)), width)[..., None]*c*w*.75
        out += (bell(d-.006, .008)[..., None]*(1, .97, 1)+bell(d, .05)[..., None]*(.35, .25, .6)*.5)
    for at, width, power in ((.62, .035, .42), (.72, .012, .55), (1.42, .02, .3)):
        q = x+y*.92
        for shift, c in ((-.012, (.4, .7, 1.)), (0, (1., 1., 1.)), (.012, (1., .6, .8))): out += (bell(q-at-shift, width)*np.sin(np.clip(y*1.1, 0, 1)*np.pi)**.6)[..., None]*c*power*.4
    out += np.array((.30, .22, .55))*.10; out = 1-np.exp(-out*1.25); a = out.max(2); save(out/np.maximum(a, 1e-3)[..., None], a**.9, 'cube_glass'); sys.exit()
if WHAT == 'frame': # twelve round bars that meet in little balls, one stud wide
    import bmesh
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(); bm = bmesh.new(); r = .016
    for ax in range(3):
        for u in (-.5, .5):
            for v in (-.5, .5):
                c = [u, v]; c.insert(ax, 0); q = Vector([1 if i == ax else 0 for i in range(3)]).to_track_quat('Z', 'Y').to_matrix().to_4x4()
                bmesh.ops.create_cone(bm, cap_ends=False, segments=6, radius1=r, radius2=r, depth=1, matrix=Matrix.Translation(Vector(c)*(1-2*r)) @ q)
    for x in (-.5, .5):
        for y in (-.5, .5):
            for z in (-.5, .5): bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r*1.75, matrix=Matrix.Translation(Vector((x, y, z))*(1-2*r)))
    me = bpy.data.meshes.new('CubeFrame'); bm.to_mesh(me); me.shade_smooth(); o = bpy.data.objects.new('CubeFrame', me); sc.collection.objects.link(o); o.select_set(True); bpy.context.view_layer.objects.active = o
    m, n = material('Frame'); me.materials.append(finish(m, n('ShaderNodeBsdfPrincipled', _Base_Color=(1, 1, 1, 1)))); print('triangles', sum(len(p.vertices)-2 for p in me.polygons), 'size', tuple(o.dimensions))
    bpy.ops.export_scene.gltf(filepath=ROOT+'/models/cube_frame.glb', use_selection=True); sys.exit()
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; cam.data.type = 'ORTHO'; cam.location = (0, 0, 60); cam.rotation_euler = (0, 0, 0); bpy.context.view_layer.update(); sc.world.node_tree.nodes['Background'].inputs[1].default_value = 0
if WHAT == 'cosmos': # what is inside: clouds, a bright heart, stars
    cam.data.ortho_scale = 15.2; box((0, 0, 0), (16, 16, 16), nebula(16, .30, 1.6)); r = np.random.default_rng(8)
    for i in range(150): k = r.random()**3; ball((r.uniform(-7.5, 7.5), r.uniform(-7.5, 7.5), 9), .022+.06*k, glow('s%d' % (i % 3), ((255, 255, 255), (195, 205, 255), (255, 180, 245))[i % 3], 3.), 8)
elif WHAT == 'galaxy': # the blast seen from above: three arms of glowing clouds
    cam.data.ortho_scale = 72; m, n = material('Galaxy'); p = n('ShaderNodeTexCoord', _out=3); w = n('ShaderNodeTexNoise', _out=1, _Vector=p, _Scale=.13, _Detail=5.); q = n('ShaderNodeVectorMath', operation='ADD', _0=p, _1=n('ShaderNodeVectorMath', operation='SCALE', _0=n('ShaderNodeVectorMath', operation='SUBTRACT', _0=w, _1=(.5, .5, .5)), _Scale=11.))
    x = m.node_tree.nodes.new('ShaderNodeSeparateXYZ'); m.node_tree.links.new(q, x.inputs[0]); X, Y, Z = x.outputs; r = n.m('SQRT', n.m('ADD', n.m('MULTIPLY', X, X), n.m('MULTIPLY', Y, Y))); gauss = lambda v, w: n.m('POWER', 2.718, n.m('MULTIPLY', n.m('POWER', n.m('ABSOLUTE', n.m('DIVIDE', v, w)), 2.), -1.))
    th = n.m('SUBTRACT', n.m('MULTIPLY', n.m('ARCTAN2', Y, X), 3.), n.m('MULTIPLY', n.m('LOGARITHM', n.m('ADD', r, 3.), 2.718), 7.5)); wave = lambda s, k: n.m('POWER', n.m('MULTIPLY_ADD', n.m('COSINE', n.m('ADD', th, s)), .5, .5), k)
    puff = n('ShaderNodeMapRange', _Value=n('ShaderNodeTexNoise', _Vector=q, _Scale=.34, _Detail=8., _Roughness=.7), _1=.36, _2=.7); edge = n('ShaderNodeMapRange', _Value=n('ShaderNodeVectorMath', operation='LENGTH', _out=1, _0=p), _1=34., _2=24.)
    arms = n.m('ADD', n.m('MULTIPLY', wave(0., 2.), n.m('ADD', puff, .16)), n.m('MULTIPLY', wave(.5, 26.), 1.3)); disc = n.m('MULTIPLY', n.m('MULTIPLY', arms, gauss(r, 27.)), edge); heart = n.m('ADD', gauss(r, 4.5), n.m('MULTIPLY', gauss(r, 9.), .35))
    col = n.ramp(n.m('DIVIDE', r, 32.), (0., lin((255, 235, 255))), (.16, lin((255, 140, 250))), (.38, lin((205, 45, 255))), (.7, lin((95, 45, 255))), (1., lin((40, 60, 255))))
    finish(m, n('ShaderNodeEmission', _Color=col, _Strength=n.m('ADD', n.m('MULTIPLY', disc, 2.3), n.m('MULTIPLY', heart, 1.4)))); bpy.ops.mesh.primitive_plane_add(size=74); bpy.context.object.data.materials.append(m)
sc.render.image_settings.file_format = 'PNG'; bpy.ops.render.render(write_still=True)
a = np.asarray(Image.open(RAW).convert('RGB'), np.float32)/255
if WHAT == 'galaxy': a = np.clip(a+a[..., 2:]*(.24, .13, 0), 0, 1) # pure blue would become a flat patch in the game
top = a.max(2); low, gain = {'cosmos': (.0, 1.15), 'galaxy': (.012, 1.15)}[WHAT]; alpha = np.clip((top-low)*gain, 0, 1)**.85
if WHAT == 'cosmos': alpha = np.clip(alpha, .22, 1) # never quite empty
save(np.clip(a/np.maximum(top, .02)[..., None], 0, 1)*np.clip(top/np.maximum(alpha, .02), 0, 1)[..., None], alpha, {'cosmos': 'cube_cosmos', 'galaxy': 'ult_galaxy'}[WHAT])
