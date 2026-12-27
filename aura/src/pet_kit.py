"""Building kit of the pets: boxes with cut edges in groups. Up is z, forward is -y. Used by pet_shapes.py."""
import bpy, bmesh, math
from mathutils import Matrix, Vector, Euler

def hexc(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
def mix(a,b,t): return [x+(y-x)*t for x,y in zip(a,b)]

CELLS={} # (colour of the lower end, of the upper end) -> column in the picture that pet_meshes.py writes
_m={}
def mat(kind):
    if kind in _m: return _m[kind]
    m=bpy.data.materials.new(kind); m.use_nodes=True
    n=m.node_tree; b=n.nodes['Principled BSDF']
    a=n.nodes.new('ShaderNodeVertexColor'); a.layer_name='Col'
    n.links.new(a.outputs[0],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value={'gloss':.08,'ice':.12}.get(kind,.5)
    if kind=='glow':
        n.links.new(a.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1.5
    if kind=='ice':
        n.links.new(a.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=.35
        b.inputs['Transmission Weight'].default_value=.45; b.inputs['IOR'].default_value=1.25
    _m[kind]=m; return m

class Part:
    """A moving piece: its own pivot, everything inside is placed relative to it."""
    def __init__(s,name,at=(0,0,0),rot=(0,0,0),parent=None):
        s.name=name
        s.M=Matrix.Translation(at)@Euler([math.radians(r) for r in rot]).to_matrix().to_4x4()
        if parent: s.M=parent.M@s.M
        s.objs=parent.objs if parent else []
        s.slot=(parent.slot or name) if parent else None # the piece of the body that it moves with
        s.pivot=(parent.pivot if parent and parent.slot else s.M.translation.copy())
    def box(s,at,size,col,rot=(0,0,0),top=(1,1),shift=(0,0),kind='matte',bev=.035,shade=.72,tip=None):
        """top: size of the upper end; shift: how far it leans; tip: colour of the upper end."""
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            up=v.co.z>0
            v.co=Vector((v.co.x*size[0]*(top[0] if up else 1)+(shift[0] if up else 0),
                         v.co.y*size[1]*(top[1] if up else 1)+(shift[1] if up else 0), v.co.z*size[2]))
        if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(bev,min(size)*.3*min(1,max(.25,min(top)))),segments=1,affect='EDGES',profile=.5)
        lay=bm.loops.layers.color.new('Col'); c=hexc(col); t2=hexc(tip) if tip else c; uv=bm.loops.layers.uv.new('UVMap')
        ends=(tuple(c if tip else [x*shade for x in c]),tuple(t2)); cell=CELLS.setdefault(ends,len(CELLS))
        for f in bm.faces:
            for l in f.loops:
                k=max(0,min(1,l.vert.co.z/size[2]+.5))
                l[uv].uv=(cell,k) # pet_meshes.py turns the number into a place
                q=mix(c,t2,k) if tip else [x*(shade+(1-shade)*k) for x in c]
                # colour layers of bmesh hold sRGB bytes
                l[lay]=[*[12.92*x if x<=.0031308 else 1.055*x**(1/2.4)-.055 for x in q],1]
        me=bpy.data.meshes.new(s.name); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new(s.name,me); me.materials.append(mat(kind))
        o.matrix_world=s.M@Matrix.Translation(at)@Euler([math.radians(r) for r in rot]).to_matrix().to_4x4()
        bpy.context.scene.collection.objects.link(o); o['slot'],o['side'],o['pivot']=s.slot or 'body',s.pivot.x,tuple(s.pivot); s.objs.append(o); return o
    def studs(s,at,size,face,col,spots,up=.035):
        """Raised tiles on one face of a box. spots: (u, v, size) with u, v from -.5 to .5."""
        ax={'x':0,'y':1,'z':2}[face[1]]; sg=1 if face[0]=='+' else -1
        o=[i for i in range(3) if i!=ax]
        for u,v,d in spots:
            p=list(at); p[ax]+=sg*size[ax]/2; p[o[0]]+=u*size[o[0]]; p[o[1]]+=v*size[o[1]]
            z=[d]*3; z[ax]=up*2; s.box(p,z,col,bev=.02,shade=.9)
    def eye(s,x,y,z,iris,w=.24,h=.42):
        s.box((x,y,z),(w,.07,h),'#120d18',kind='gloss',bev=.02,shade=1)
        s.box((x,y-.032,z-h*.24),(w*.72,.03,h*.34),iris,kind='glow',bev=.012,shade=1)
        s.box((x-w*.17,y-.045,z+h*.24),(w*.4,.03,h*.24),'#ffffff',kind='glow',bev=.01,shade=1)
        s.box((x+w*.24,y-.045,z-h*.12),(w*.2,.03,w*.2),'#ffffff',kind='glow',bev=.008,shade=1)
