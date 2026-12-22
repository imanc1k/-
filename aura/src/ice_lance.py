"""Ice lance: long six-sided crystal, tip down. Two tones of facets. Usage: crystal.py OUT.glb"""
import sys,numpy as np,trimesh
r=np.random.default_rng(4);T={'Lance_0':[],'Lance_1':[],'Lance_2':[]}
def crystal(o,tilt,L,w):
    a=np.arange(6)*np.pi/3+r.uniform(-.12,.12,6);z=np.array([-L*.62,-L*.05,L*.26]);k=np.array([.0,1,.72]);d=np.array([np.sin(tilt[0]),0,np.sin(tilt[1])])
    P=lambda i,j:np.array([np.cos(a[j%6])*w*k[i],z[i],np.sin(a[j%6])*w*k[i]])+d*(z[i]+L*.62)+o
    tip=P(0,0);top=np.array([w*.15,L*.38,0])+d*L+o
    for j in range(6):
        m=T[f'Lance_{[0,2,1,2,0,1][j]}'];m+=[[tip,P(1,j),P(1,j+1)],[P(1,j),P(2,j),P(2,j+1)],[P(1,j),P(2,j+1),P(1,j+1)]];T[f'Lance_{[1,0,2,1,2,0][j]}'].append([P(2,j),top,P(2,j+1)])
crystal(np.zeros(3),(0,0),1.,.13)
for x,z,t,L,w in((.10,.03,(.16,.05),.55,.07),(-.09,.06,(-.2,.1),.48,.06),(.0,-.11,(.02,-.2),.42,.06)): crystal(np.array([x,.02,z]),t,L,w)
sc=trimesh.Scene()
for k,t in T.items():
    q=np.array(t).reshape(-1,3);f=np.arange(len(q)).reshape(-1,3);f=np.vstack([f,f[:,::-1]]);g=trimesh.Trimesh(q,f,process=False)
    c={'0':(45,130,245),'1':(110,200,255),'2':(215,246,255)}[k[-1]];g.visual=trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(baseColorFactor=[*c,255],name=k));sc.add_geometry(g,geom_name=k,node_name=k);print(k,len(f),g.bounds.round(2).tolist())
sc.export(sys.argv[1])
