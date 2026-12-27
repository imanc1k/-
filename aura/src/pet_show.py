import sys,math,bpy
sys.path.insert(0,__file__.rsplit('/',1)[0])
bpy.ops.wm.read_factory_settings(use_empty=True)
from pet_kit import *; import pet_shapes
# A picture of the pets, made with Cycles: python (with bpy) pet_show.py WIDTH HEIGHT SAMPLES OUT front|back pet,pet[/pet,pet for a second row behind]
W,H,S,out,back=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]),sys.argv[4],sys.argv[5]=='back'
LIGHT=dict(dragon='#ff9a5a',penguin='#7fd8ff',robocat='#7affdc',owl='#b8ffe6',axolotl='#8ad4ff',frog='#c9ff7a',turtle='#ffc98a',fox='#ffe27a',unicorn='#ffe2b0',bat='#c98aff')
rows=[q.split(',') for q in sys.argv[6].split('/')]; STEP=2.95
place=[]
for k,row in enumerate(rows):
    for i,n in enumerate(row):
        x=(i-(len(row)-1)/2)*STEP; face=-x*5+(30 if n=='turtle' else 0)
        p=getattr(pet_shapes,n); p=p(x,face+(180+24 if back else 0)); place.append((n,x))
        print(n,'tris',sum(sum(len(f.vertices)-2 for f in o.data.polygons) for o in p.objs),'boxes',len(p.objs))
sc=bpy.context.scene
pr=[(-20,0),(5,0)]+[(5+6*math.sin(i*math.pi/32),6-6*math.cos(i*math.pi/32)) for i in range(1,17)]+[(11,40)]
me=bpy.data.meshes.new('cove'); me.from_pydata([(x,y,z) for y,z in pr for x in (-60,60)],[],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pr)-1)]); me.shade_smooth()
g=bpy.data.objects.new('cove',me); sc.collection.objects.link(g)
m=bpy.data.materials.new('floor'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*hexc('#cfe0ff'),1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.6; g.data.materials.append(m)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(*hexc('#bcd6ff'),1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
def area(at,to,e,size,col):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=size; l.color=hexc(col); o=bpy.data.objects.new('l',l); o.location=at
    o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
area((-4,-6,7),(0,0,1),430,3,'#fff1dc'); area((6,-4,3),(0,0,1),130,4,'#b9d4ff'); 
for n,x in place: area((x,5,4.6),(x,0,1.4),130,1.6,LIGHT[n])
c=bpy.data.cameras.new('c'); c.lens=62; co=bpy.data.objects.new('c',c); n=max(map(len,rows)); co.location=(0,-4.95*n,1.4+.85*n); co.rotation_euler=(Vector((0,0,1.38))-co.location).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(co); sc.camera=co
sc.render.engine='CYCLES'; sc.cycles.samples=S; sc.cycles.use_denoising=True; sc.cycles.max_bounces=6
sc.view_settings.view_transform='Standard'; sc.render.resolution_x=W; sc.render.resolution_y=H; sc.render.filepath=out; sc.render.image_settings.file_format='JPEG'; sc.render.image_settings.quality=92
bpy.ops.render.render(write_still=True)
