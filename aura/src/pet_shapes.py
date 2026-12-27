"""The ten pets, one for each element, and their two eggs. Every function builds one at x, turned by `turn` degrees, and gives back its root."""
import math
from pet_kit import Part

HEAD=(1.46,1.2,1.08); MID=(0,0,.54)
SPOTS=[(-.24,.2,.2),(.24,-.14,.22),(-.1,-.3,.15)]

def root_at(x,turn): return Part('root',(x,0,0),(0,0,turn))
def head_on(root,col,col2,at=(0,-.1,1.24),rot=(3,6,-4),size=HEAD,spots=True):
    h=Part('head',at,rot,root); c=(0,0,size[2]/2)
    h.box(c,size,col,top=(.95,.95),bev=.055)
    if spots:
        s=[v*.97 for v in size]
        for f in ('+x','-x','+y'): h.studs(c,s,f,col2,SPOTS)
    return h
def cheeks(h,col,x=.55,y=-.605,z=.27):
    for s in (-1,1): h.box((s*x,y,z),(.2,.05,.11),col,bev=.02,shade=1)
def mouth(h,col,y,z,w=.09):
    """Small cat-like smile of three pieces."""
    h.box((0,y,z+.05),(.04,.04,.1),col,bev=.008,shade=1)
    for s in (-1,1):
        h.box((s*w*.6,y,z),(w*1.1,.04,.04),col,bev=.008,shade=1); h.box((s*w*1.2,y,z+.035),(.04,.04,.08),col,bev=.008,shade=1)
def sit(root,col,col2,belly,toes,size=(1.02,.9,1.0),toe_kind='matte'):
    """Sitting body: trunk, belly, haunches with hind paws, front paws."""
    b=Part('body',(0,0,.2),(-5,0,0),root)
    b.box((0,.05,.5),size,col,top=(.84,.84),bev=.05); b.box((0,-.4,.52),(.62,.13,.74),belly,shade=.86,top=(.86,1))
    for f in ('+x','-x','+y'): b.studs((0,.05,.5),[v*.92 for v in size],f,col2,[(.16,.12,.2),(-.2,-.12,.15)])
    for s in (-1,1):
        l=Part('leg',(s*.46,-.1,0),(0,0,s*14),root)
        l.box((0,.1,.25),(.36,.6,.48),col,top=(.84,.8)); l.box((0,-.2,.11),(.36,.46,.22),col2)
        a=Part('arm',(s*.26,-.44,.72),(6,s*5,0),root)
        a.box((0,0,-.26),(.25,.26,.56),col); a.box((0,-.05,-.58),(.29,.34,.2),toes,kind=toe_kind)
    return b

def robocat(x=0,turn=0):
    W,W2,G,CY='#e9eef8','#ffffff','#39415c','#35f0c8'
    r=root_at(x,turn)
    b=sit(r,W,W2,G,G)
    for k,z in ((.4,.56),): # reactor in the chest
        b.box((0,-.49,z),(k,.08,k),'#1b2136',rot=(0,45,0),bev=.03); b.box((0,-.53,z),(k*.62,.06,k*.62),CY,rot=(0,45,0),kind='glow',shade=1); b.box((0,-.56,z),(k*.26,.05,k*.26),'#ffffff',rot=(0,45,0),kind='glow',shade=1)
    for s in (-1,1):
        b.box((s*.49,.05,.62),(.06,.5,.07),CY,kind='glow',shade=1,bev=.015); b.box((s*.3,.5,.62),(.2,.1,.44),G); b.box((s*.3,.56,.62),(.08,.05,.32),CY,kind='glow',shade=1,bev=.015)
    h=head_on(r,W,W2)
    h.box((0,-.6,.54),(1.24,.1,.74),'#161b2e',kind='gloss',bev=.045,shade=1)
    for s in (-1,1):
        h.box((s*.33,-.66,.6),(.23,.04,.4),CY,kind='glow',shade=1,bev=.02); h.box((s*.33-.05,-.685,.7),(.09,.03,.1),'#ffffff',kind='glow',shade=1,bev=.01)
        h.box((s*.54,-.66,.32),(.13,.03,.05),'#ff7ac0',kind='glow',shade=1,bev=.01)
        e=Part('ear',(s*.48,.02,1.02),(0,s*10,0),h)
        e.box((0,0,.2),(.44,.26,.46),W,top=(.3,.6)); e.box((0,-.115,.17),(.24,.09,.28),CY,rot=(-9,0,0),top=(.3,.8),kind='glow',shade=1,bev=.015)
        h.box((s*.77,.05,.52),(.14,.42,.42),G,rot=(45,0,0)); h.box((s*.85,.05,.52),(.05,.22,.22),CY,rot=(45,0,0),kind='glow',shade=1)
    for i,(px,pz) in enumerate(((-.12,.34),(-.06,.3),(0,.34),(.06,.3),(.12,.34))): h.box((px,-.66,pz),(.06,.03,.05),CY,kind='glow',shade=1,bev=.008)
    h.box((0,-.02,1.1),(.13,.7,.07),CY,kind='glow',shade=1)
    t=Part('tail',(.1,.45,.25),(0,0,-34),r)
    for i,(px,py,pz) in enumerate(((0,.15,0),(.12,.38,.08),(.28,.55,.26),(.38,.62,.5),(.4,.62,.75))): t.box((px,py,pz),(.2,.2,.22),G if i%2 else W,rot=(0,i*6,-20))
    t.box((.4,.62,1.0),(.26,.26,.26),CY,rot=(45,35,0),kind='glow',shade=1)
    # two electron rings with their particles
    for n,(tx,ty,ph) in enumerate(((12,10,300),(-13,-10,60))):
        o=Part('orbit',(0,0,.62),(tx,ty,0),r); N=28
        for i in range(N):
            a=2*math.pi*i/N; o.box((1.16*math.cos(a),1.16*math.sin(a),0),(.2,.045,.045),CY if n==0 else '#8b7bff',rot=(0,0,math.degrees(a)+90),kind='glow',shade=1,bev=.008)
        a=math.radians(ph+n*100); o.box((1.16*math.cos(a),1.16*math.sin(a),0),(.2,.2,.2),'#d8fff5' if n==0 else '#d9d2ff',rot=(45,35,0),kind='glow',shade=1)
    return r

def owl(x=0,turn=0):
    M,M2,D,CR,GO='#5fcfb0','#8ce8cb','#2b8f86','#f3fff6','#ffb43a'
    r=root_at(x,turn); b=Part('body',(0,0,.16),(0,0,0),r)
    b.box((0,.05,.52),(1.14,.98,1.04),M,top=(.86,.86),bev=.055)
    for j,n in enumerate((4,3,4,3)):
        for i in range(n): b.box(((i-(n-1)/2)*.2,-.44+.018*j,.18+.2*j),(.18,.1,.2),CR if (i+j)%2 else '#cdf5e2',top=(1,1),bev=.025)
    b.studs((0,.05,.5),(1.05,.9,1.04),'+y',M2,[(-.2,.2,.2),(.22,-.1,.2)])
    for s in (-1,1):
        l=Part('leg',(s*.28,-.2,0),(0,0,s*10),r)
        l.box((0,-.02,.1),(.3,.34,.18),GO)
        for i in (-1,0,1): l.box((i*.11,-.25,.06),(.09,.2,.11),'#ffd070')
        w=Part('wing',(s*.54,.05,1.02),(0,s*-24,s*-16),r)
        w.box((s*.05,0,-.16),(.16,.62,.4),D); 
        for i,(py,l2) in enumerate(((-.2,.34),(0,.46),(.2,.56))): w.box((s*.06,py,-.34-l2/2),(.13,.19,l2),M2 if i%2 else M,tip=D,top=(1,1)); w.box((s*.07,py,-.36-l2),(.12,.15,.12),CR)
    for i in (-1,0,1): b.box((i*.2,.62,.12),(.19,.5,.09),M2 if i else D,rot=(-24,0,i*-12))
    h=head_on(r,M,M2)
    for s in (-1,1):
        h.box((s*.36,-.6,.56),(.66,.1,.7),D,bev=.04); h.box((s*.36,-.635,.56),(.54,.09,.58),CR,shade=.92)
        h.box((s*.36,-.68,.55),(.33,.06,.42),'#120d18',kind='gloss',shade=1); h.box((s*.36,-.71,.45),(.25,.03,.15),'#37ffc0',kind='glow',shade=1,bev=.012)
        h.box((s*.36-.06,-.72,.66),(.12,.03,.12),'#ffffff',kind='glow',shade=1,bev=.01); h.box((s*.36+.08,-.72,.52),(.06,.03,.06),'#ffffff',kind='glow',shade=1,bev=.008)
        e=Part('ear',(s*.54,-.1,1.0),(-10,s*30,0),h)
        e.box((0,0,.16),(.34,.3,.38),D,top=(.6,.7)); e.box((0,0,.42),(.2,.2,.26),M2,top=(.3,.4),tip=CR)
        h.box((s*.36,-.65,.93),(.6,.1,.11),M2,rot=(0,s*-14,0))
    h.box((0,-.7,.42),(.2,.22,.26),GO,top=(.8,.7)); h.box((0,-.75,.26),(.13,.16,.12),'#e8892a')
    h.box((0,-.6,.84),(.22,.08,.22),CR,rot=(0,45,0))
    # curled tuft on the head and ribbons of wind around the feet
    for px,k,a in ((0,1.0,8),(-.17,.7,-20),(.17,.75,30)): h.box((px,.05,1.06+.16*k),(.17,.17,.36*k),M2,rot=(-12,a,0),top=(.55,.55),shift=(.07*k,0),tip='#e6fff6')
    o=Part('wind',(0,0,.1),(4,-3,0),r)
    for st in (0,180):
        for i in range(9):
            a=math.radians(st+i*13); o.box((1.12*math.cos(a),1.1*math.sin(a),(.03*i)),(.25,.05,.05+.012*min(i,8-i)*2),'#7df0d2',rot=(0,0,math.degrees(a)+90),bev=.012)
    return r

def axolotl(x=0,turn=0):
    P,P2,GL,GL2,BE='#5fc3ff','#93dcff','#ff6fae','#ffb0d2','#e8f9ff'
    r=root_at(x,turn); b=Part('body',(0,.12,.16),(0,0,0),r)
    b.box((0,.05,.42),(1.0,1.06,.76),P,top=(.88,.9),bev=.055); b.box((0,-.46,.36),(.66,.12,.56),BE)
    b.studs((0,.05,.42),(.92,.98,.76),'+x',P2,[(.1,.1,.2),(-.25,-.1,.15)]); b.studs((0,.05,.42),(.92,.98,.76),'-x',P2,[(.1,.1,.2),(-.25,-.1,.15)])
    for s in (-1,1):
        for n,py in (('arm',-.36),('leg',.42)):
            a=Part(n,(s*.48,py+.1,.32),(0,s*-16,s*14),r); a.box((0,0,-.1),(.26,.28,.36),P); a.box((s*.03,-.05,-.26),(.32,.36,.13),P2)
            for i in (-1,0,1): a.box((s*.03+i*.1,-.25,-.27),(.075,.12,.09),GL2,bev=.015)
    t=Part('tail',(0,.65,.5),(0,0,-26),r)
    for i,(py,pz,k) in enumerate(((.12,0,.42),(.42,.04,.34),(.7,.12,.26),(.94,.24,.18))):
        t.box((.05*i*i*.5,py,pz),(k*.7,.32,k),P if i%2==0 else P2,rot=(12*i,0,-7*i)); t.box((.05*i*i*.5,py,pz+k*.5+.1),(.07,.28,.26),GL2,rot=(12*i,0,-7*i),top=(.7,.7),tip=GL,kind='ice',bev=.015)
    h=head_on(r,P,P2,at=(0,-.22,.86),rot=(4,-6,4),size=(1.62,1.16,1.0))
    for s in (-1,1):
        h.eye(s*.5,-.61,.56,'#ff7ab8',w=.23,h=.38); h.box((s*.62,-.595,.27),(.22,.05,.11),GL,bev=.02,shade=1)
        for i,(z,l,an) in enumerate(((.86,.62,-26),(.58,.72,2),(.28,.56,26))):
            g=Part('gill',(s*.78,.1,z),(0,0,s*18),h); g=Part('gill',(0,0,0),(0,s*an,0),g)
            for j in range(3): g.box((s*(.1+.2*j),0,0),(.24,.2-.03*j,.2-.03*j),GL)
            for j in range(4):
                for q in (-1,1): g.box((s*(.12+.16*j)*l/.66,0,q*.13),(.12,.09,.19-.02*j),GL2,rot=(0,s*q*24,0),bev=.015)
            g.box((s*(.7*l/.62),0,0),(.15,.13,.13),'#ffd9ea',rot=(0,45,0),bev=.02)
    h.box((0,-.59,.24),(.86,.08,.32),BE,shade=.94); mouth(h,'#29507a',-.635,.24,w=.12)
    # crown made of a splash, drop on the forehead, bubbles
    for px,py,k in ((0,-.12,.36),(-.24,-.04,.26),(.24,-.04,.26)): h.box((px,py,.98+k*.5),(.2,.2,k+.1),'#2e9dff',top=(.3,.3),rot=(0,px*70,45),kind='ice',tip='#dff8ff')
    h.box((0,-.575,.84),(.17,.06,.17),'#2ea6ff',rot=(0,45,0),kind='ice')
    o=Part('bubbles',(0,0,0),(0,0,0),r)
    for px,py,pz,k in ((-1.0,-.4,.4,.2),(-1.12,-.1,.85,.13),(1.08,-.35,1.85,.2),(.94,-.3,2.15,.13),(1.1,-.5,.35,.14)): o.box((px,py,pz),(k,k,k),'#bfeeff',rot=(20,30,15),kind='ice',bev=.05,shade=1)
    return r

def frog(x=0,turn=0):
    G,G2,BE,V,V2,T='#58b82c','#86de45','#efffb0','#8a35d8','#c56bff','#a7ff3a'
    r=root_at(x,turn); b=Part('body',(0,.05,.14),(-8,0,0),r)
    b.box((0,.05,.42),(1.16,1.0,.84),G,top=(.84,.84),bev=.055); b.box((0,-.44,.4),(.8,.12,.66),BE)
    for px,py,pz,k in ((-.25,.5,.55,.24),(.22,.52,.35,.2),(.05,.5,.75,.15)): b.box((px,py,pz),(k,.12,k),V,rot=(8,0,0)); b.box((px,py+.055,pz),(k*.5,.06,k*.5),V2,rot=(8,0,0),kind='glow',bev=.015)
    for s in (-1,1):
        l=Part('leg',(s*.6,.12,0),(0,0,s*20),r); l.box((0,.05,.3),(.36,.74,.52),G,rot=(14,0,0),top=(.8,.8)); l.box((0,-.28,.09),(.44,.52,.17),G2)
        for i in (-1,0,1): l.box((i*.16,-.58,.07),(.12,.2,.13),T,kind='glow' if 0 else 'matte')
        l.box((s*.17,.05,.42),(.08,.22,.22),V)
        a=Part('arm',(s*.36,-.45,.6),(4,s*-6,0),r); a.box((0,0,-.22),(.22,.24,.48),G); a.box((0,-.06,-.5),(.3,.34,.13),G2)
        for i in (-1,0,1): a.box((i*.1,-.26,-.51),(.08,.12,.1),T)
    h=head_on(r,G,G2,at=(0,-.12,.94),rot=(3,5,-4),size=(1.56,1.2,.86))
    h.box((0,-.585,.2),(1.34,.1,.32),BE,shade=.94)
    h.box((0,-.625,.36),(1.06,.05,.05),'#24500f',bev=.01,shade=1)
    for s in (-1,1):
        h.box((s*.55,-.625,.4),(.05,.05,.12),'#24500f',bev=.01,shade=1); h.box((s*.1,-.605,.55),(.06,.04,.05),'#2f6a12',bev=.01)
        e=Part('eye',(s*.46,-.2,.82),(0,s*6,0),h); e.box((0,0,.2),(.52,.56,.5),G,top=(.92,.92),bev=.05); e.box((0,-.02,.45),(.42,.42,.07),G2)
        e.eye(0,-.295,.21,V2,w=.27,h=.36)
        h.box((s*.6,-.62,.24),(.2,.05,.1),'#ff9fc4',bev=.02,shade=1)
        h.box((s*.75,.12,.5),(.1,.24,.24),V); h.box((s*.79,.12,.5),(.06,.12,.12),V2,kind='glow',bev=.015)
    # mushroom on the head, dripping poison
    m=Part('mushroom',(0,.1,.84),(-6,7,0),h)
    m.box((0,0,.13),(.2,.2,.3),BE); m.box((0,0,.34),(.6,.6,.2),V,top=(.86,.86),bev=.05); m.box((0,0,.49),(.42,.42,.16),V,top=(.7,.7),bev=.05)
    for px,py,pz,k in ((-.15,-.29,.35,.13),(.14,-.285,.32,.1),(.05,-.2,.5,.11),(.29,.05,.36,.12),(-.29,.08,.34,.1),(.0,.0,.57,.13)): m.box((px,py,pz),(k,k,k*.9),T,kind='glow',bev=.02,shade=1)
    o=Part('bubbles',(0,0,0),(0,0,0),r)
    for px,py,pz,k in ((-1.02,-.3,1.5,.18),(-.92,-.35,1.82,.11),(1.05,-.35,1.0,.16),(1.0,-.4,1.35,.1)): o.box((px,py,pz),(k,k,k),T,rot=(20,30,15),kind='ice',bev=.04,shade=1)
    return r

def turtle(x=0,turn=0):
    S,S2,BR,BR2,GR,GR2,OR='#d9b27a','#f0cf98','#7a4a2a','#9c6438','#4fa83a','#7bd052','#ffa52e'
    r=root_at(x,turn); b=Part('body',(0,.28,.24),(0,0,0),r)
    b.box((0,0,.2),(1.2,1.3,.34),S); b.box((0,0,.4),(1.52,1.56,.24),BR,bev=.05)
    b.box((0,0,.66),(1.36,1.4,.36),BR2,top=(.84,.84),bev=.05); b.box((0,0,.94),(1.04,1.08,.28),BR,top=(.8,.8),bev=.05)
    for i in range(3):
        for s in (-1,1): b.box((s*.735,-.45+.45*i,.42),(.1,.3,.16),OR,kind='glow',bev=.02); b.box((s*.63,-.4+.4*i,.67),(.12,.26,.22),'#c08a4e',rot=(0,s*-17,0))
    for px in (-.4,0,.4): b.box((px,.68,.66),(.26,.12,.22),'#c08a4e',rot=(16,0,0))
    # a small island on the shell: grass, tree, stones
    b.box((0,0,1.11),(.92,.96,.12),GR,bev=.03,shade=.85)
    for px,py in ((-.42,-.3),(.4,-.36),(-.2,-.47),(.3,.46),(-.44,.2)): b.box((px,py,1.05),(.17,.13,.16),GR2)
    t=Part('tree',(.12,.12,1.15),(0,5,0),b); t.box((0,0,.17),(.15,.15,.36),BR)
    for z,k in ((.42,.56),(.63,.44),(.82,.28)): t.box((0,0,z),(k,k,.22),GR if z!=.63 else GR2,rot=(0,0,z*60),top=(.82,.82),bev=.04)
    for px,py,k in ((-.28,-.1,.24),(-.3,.2,.16)): b.box((px,py,1.16+k*.4),(k,k,k),'#9aa3ad',rot=(8,12,25))
    b.box((.33,-.22,1.28),(.13,.13,.3),OR,rot=(6,16,45),top=(.3,.3),kind='glow',tip='#ffe08a')
    for s in (-1,1):
        for n,py in (('arm',-.3),('leg',.78)):
            a=Part(n,(s*.6,py,.34),(0,s*-8,s*10),r); a.box((0,0,-.1),(.4,.42,.46),S,top=(.86,.86)); a.box((s*.17,0,-.02),(.08,.22,.2),S2)
            for i in (-1,0,1): a.box((i*.12,-.22,-.27),(.09,.09,.11),'#fff2d8',bev=.015)
    b.box((0,.86,.16),(.26,.3,.2),S,rot=(-20,0,0),top=(.6,.7))
    h=head_on(r,S,S2,at=(0,-.78,.44),rot=(5,-6,4),size=(1.24,.98,.98))
    for s in (-1,1): h.eye(s*.36,-.505,.54,'#ff9a2a',w=.22,h=.38); h.box((s*.48,-.5,.25),(.18,.05,.1),'#ff9f7a',bev=.02,shade=1); h.box((s*.36,-.51,.8),(.27,.07,.08),BR,rot=(0,s*8,0),bev=.015)
    mouth(h,'#5a331a',-.505,.27,w=.1); h.box((0,-.02,.99),(.5,.56,.1),BR2); h.box((0,-.1,1.05),(.24,.24,.09),OR,rot=(0,0,45),kind='glow')
    return r

def bolt(p,at,k,rot=(0,0,0),col='#fff04a'):
    b=Part('bolt',at,rot,p)
    b.box((-.05*k,0,.19*k),(.22*k,.11*k,.44*k),col,shift=(.2*k,0),kind='glow',shade=1,bev=.015)
    b.box((.05*k,0,-.19*k),(.22*k,.11*k,.5*k),col,rot=(0,180,0),top=(.12,.7),shift=(.2*k,0),kind='glow',shade=1,bev=.015)

def fox(x=0,turn=0):
    Y,Y2,W,D,E='#ffc61a','#ffde57','#fffbe8','#43307a','#7ad8ff'
    r=root_at(x,turn); b=sit(r,Y,Y2,W,D)
    for i,(px,k) in enumerate(((-.2,.24),(0,.3),(.2,.24))): b.box((px,-.45,.88),(k,.16,.3),W,rot=(-10,px*60,0),top=(1,1.1))
    h=head_on(r,Y,Y2)
    for s in (-1,1):
        h.box((s*.5,-.565,.24),(.5,.13,.42),W,shade=.95); h.box((s*.74,-.42,.24),(.12,.36,.36),W,shade=.95)
        h.eye(s*.4,-.62,.6,E); h.box((s*.4,-.63,.88),(.27,.07,.08),D,rot=(0,s*-10,0),bev=.015)
        e=Part('ear',(s*.47,.02,1.0),(0,s*13,0),h)
        e.box((0,0,.22),(.46,.28,.5),Y,top=(.72,.8)); e.box((0,0,.6),(.32,.22,.34),'#35b8ff',top=(.3,.5),tip='#c8f4ff',kind='glow'); e.box((0,-.13,.22),(.26,.08,.34),'#ff9f5a',rot=(-4,0,0),top=(.6,.8),bev=.02)
        for i in (0,1): h.box((s*.75,.1+.22*i,.62-.1*i),(.06,.1,.28),D,rot=(24,0,0),bev=.02)
    cheeks(h,'#ff9a6a',z=.33,y=-.64)
    h.box((0,-.7,.27),(.46,.32,.3),W,top=(.9,.9)); h.box((0,-.87,.41),(.17,.1,.12),D,bev=.025); mouth(h,D,-.865,.2,w=.08)
    bolt(h,(0,-.61,.88),.5)
    t=Part('tail',(.12,.45,.28),(0,0,-34),r)
    for i,(px,py,pz,k,c) in enumerate(((0,.14,0,.34,Y),(.1,.42,.1,.48,Y2),(.24,.62,.38,.6,Y),(.34,.66,.76,.58,Y2),(.4,.6,1.1,.44,W))): t.box((px,py,pz),(k,k,k*.86),c,rot=(-14*i+20,6*i,-20),bev=.05)
    t.box((.44,.52,1.38),(.28,.28,.32),W,rot=(-20,20,0),top=(.35,.35))
    bolt(t,(.36,1.0,.62),.85,(-20,0,-10)); 
    for px,py,pz,a in ((-.98,-.3,.75,20),(1.02,-.4,.9,-25),(-.95,-.1,1.95,-15)): bolt(r,(px,py,pz),.5,(0,a,0),E)
    return r

def unicorn(x=0,turn=0):
    W,W2,GO,PK,MA='#fff6ea','#ffffff','#ffc93a','#ffb3cf',('#ffd84a','#ffab5c','#ff8fb4','#c79bff','#8fd0ff')
    r=root_at(x,turn); b=sit(r,W,'#fff0d2','#ffeccb',GO)
    for s in (-1,1):
        w=Part('wing',(s*.4,.36,.86),(8,s*-20,s*-22),r); w.box((s*.24,0,.12),(.56,.14,.2),GO,rot=(0,s*-30,0))
        for i,(px,z,l) in enumerate(((.16,-.02,.42),(.36,.1,.56),(.56,.22,.62),(.76,.34,.56),(.94,.46,.4))): w.box((s*px,.03,z-.1),(.2,.09,l),W2,rot=(0,s*-14,0),bev=.03); w.box((s*(px+.03),.03,z-.1-l/2),(.17,.085,.14),'#ffe07a',rot=(0,s*-14,0),kind='glow',bev=.025,shade=1)
    b.box((0,-.5,.88),(.24,.1,.24),GO,rot=(0,45,0),kind='glow')
    h=head_on(r,W,'#fff0d2')
    h.box((0,-.7,.27),(.8,.34,.42),'#ffe3d0',top=(.92,.9))
    for s in (-1,1):
        h.box((s*.18,-.875,.33),(.08,.03,.07),'#d98a8a',bev=.01); h.eye(s*.46,-.62,.62,'#ffb52a')
        for i in (0,1): h.box((s*(.6+.05*i),-.63,.82-.1*i),(.12,.05,.045),'#5a3d2a',rot=(0,s*-24,0),bev=.01)
        e=Part('ear',(s*.55,.1,1.02),(0,s*18,0),h); e.box((0,0,.17),(.28,.2,.42),W,top=(.35,.6)); e.box((0,-.09,.14),(.15,.07,.26),PK,top=(.35,.8),rot=(-5,0,0),bev=.015)
    cheeks(h,'#ff9dbb',x=.6,z=.33); mouth(h,'#b5666e',-.875,.15,w=.08)
    for i,(z,k) in enumerate(((1.14,.34),(1.36,.28),(1.58,.22),(1.82,.17))): h.box((0,-.36-.045*i,z),(k,k,.25),'#ffab1a' if i%2==0 else '#ffd84a',rot=(14,0,45+16*i),top=(.86,.86) if i<3 else (.25,.25),kind='glow',bev=.02)
    # mane: warm to cool, over the head and down the neck; fringe at the side
    for i,c in enumerate(MA): h.box((0,-.12+.17*i if i<4 else .64,1.16-.02*i if i<4 else .95),(.5-.02*i,.22,.34),c,rot=(-8*i,0,0),bev=.045)
    for i,c in enumerate(MA[1:]): h.box((.04*(-1)**i,.68,.78-.22*i),(.36,.2,.26),c,rot=(0,0,8*(-1)**i),bev=.045)
    for i,c in enumerate(MA[:4]): h.box((-.24-.15*i,-.6+.03*i,1.1-.03*i*i),(.17,.14,.26+.04*i),c,rot=(0,24+6*i,0),bev=.035)
    t=Part('tail',(.1,.45,.36),(0,0,-34),r)
    for i,(px,py,pz,k) in enumerate(((0,.12,.06,.26),(.1,.36,.16,.36),(.24,.58,.1,.42),(.36,.74,-.08,.36),(.44,.86,-.2,.24))): t.box((px,py,pz),(k,k,k),MA[i],rot=(-10+16*i,0,-20),bev=.045)
    return r

def bat(x=0,turn=0):
    K,K2,V,V2,RD,BO='#4a2a72','#6b43a0','#a02cff','#dc8cff','#ff2f6a','#f3e6ff'
    r=root_at(x,turn); b=Part('body',(0,0,.2),(0,0,0),r)
    b.box((0,.05,.46),(.98,.86,.92),K,top=(.9,.9),bev=.055); b.box((0,-.38,.44),(.64,.12,.68),'#8f68c4')
    for i,(px,pz) in enumerate(((-.16,.88),(0,.82),(.16,.88))): b.box((px,-.4,pz),(.2,.16,.24),BO,rot=(-8,px*80,0))
    b.box((0,-.455,.42),(.2,.06,.2),V,rot=(0,45,0),kind='glow',shade=1)
    for s in (-1,1):
        l=Part('leg',(s*.27,-.12,.0),(0,0,s*10),r); l.box((0,0,.13),(.3,.36,.26),K2)
        for i in (-1,0,1): l.box((i*.095,-.21,.06),(.075,.14,.11),BO,bev=.015)
        w=Part('wing',(s*.42,.3,.84),(4,s*-8,s*-16),r)
        w.box((s*.36,0,.28),(.86,.13,.13),K,rot=(0,s*-36,0)); w.box((s*1.0,0,.42),(.7,.11,.11),K,rot=(0,s*18,0)); w.box((s*.7,0,.66),(.13,.13,.26),BO,top=(.3,.3))
        for i,(px,zt,l2) in enumerate(((.12,.06,.36),(.33,.22,.58),(.54,.37,.72),(.75,.49,.74),(.96,.43,.58),(1.17,.35,.4),(1.34,.29,.22))):
            w.box((s*px,.0,zt-l2/2),(.215,.06,l2),V if i%2 else '#7a1fd0',tip='#5a1a9c',bev=.02); w.box((s*px,.0,zt-l2-.05),(.11,.055,.12),V2,kind='glow',bev=.015,shade=1)
    t=Part('tail',(.05,.46,.3),(0,0,-38),r)
    for i,(px,py,pz) in enumerate(((0,.1,0),(.08,.32,-.04),(.2,.52,.02),(.32,.66,.16),(.4,.74,.36))): t.box((px,py,pz),(.15,.26,.15),K2,rot=(12*i,0,-20))
    t.box((.43,.77,.64),(.34,.1,.36),RD,rot=(0,45,20),kind='glow',top=(1,1))
    h=head_on(r,K,K2,at=(0,-.1,1.08),rot=(3,-7,5))
    for s in (-1,1):
        h.box((s*.36,-.58,.5),(.6,.09,.6),'#8f68c4',bev=.04); h.eye(s*.38,-.635,.55,RD,w=.26,h=.42); h.box((s*.38,-.645,.84),(.34,.07,.085),'#24123c',rot=(0,s*-16,0),bev=.015)
        h.box((s*.15,-.64,.17),(.1,.07,.17),'#ffffff',rot=(180,0,0),top=(.4,.5),bev=.012)
        e=Part('ear',(s*.6,.06,.9),(0,s*24,0),h); e.box((0,0,.3),(.5,.2,.66),K,top=(.3,.6)); e.box((0,-.09,.26),(.3,.07,.46),'#ff7fb5',top=(.3,.8),rot=(-4,0,0),bev=.02)
        n=Part('horn',(s*.24,-.12,1.04),(8,s*12,0),h); n.box((0,0,.1),(.2,.2,.24),RD,top=(.8,.8),kind='glow'); n.box((s*.03,0,.3),(.15,.15,.24),RD,rot=(0,s*-10,0),top=(.25,.25),kind='glow',tip='#ffb0c4')
    cheeks(h,'#ff6f9f',x=.58,y=-.62,z=.22)
    h.box((0,-.64,.36),(.17,.09,.11),'#ff7fb5',bev=.025); h.box((0,-.625,.25),(.44,.05,.045),'#24123c',bev=.01,shade=1)
    for px,py,pz,k in ((-1.0,-.4,.32,.15),(1.02,-.45,.45,.18),(.98,-.2,2.0,.13)): Part('spark',(px,py,pz),(20,30,15),r).box((0,0,0),(k,k,k),V2,kind='glow',bev=.03,shade=1)
    return r

def flame(p,at,k=1,rot=(0,0,0)):
    f=Part('flame',at,rot,p)
    f.box((0,0,.16*k),(.42*k,.42*k,.36*k),'#e8240c',kind='glow',tip='#ff5a10',bev=.04)
    f.box((0,0,.46*k),(.32*k,.32*k,.34*k),'#ff5a10',rot=(0,0,20),kind='glow',tip='#ff9a18',top=(.8,.8),shift=(.03*k,0))
    f.box((.05*k,0,.74*k),(.2*k,.2*k,.32*k),'#ffa51e',rot=(0,0,40),kind='glow',tip='#ffe352',top=(.45,.45),shift=(.05*k,0))
    f.box((-.2*k,-.06*k,.36*k),(.16*k,.16*k,.34*k),'#ff4a0e',rot=(0,-12,10),kind='glow',tip='#ffb02a',top=(.5,.5))
    f.box((.22*k,.05*k,.3*k),(.15*k,.15*k,.3*k),'#ff4a0e',rot=(0,14,30),kind='glow',tip='#ffb02a',top=(.5,.5))

def dragon(x=0,turn=0):
    R,R2,DK,CR,GD='#e23a26','#f4553a','#7d1420','#ffd98c','#ffb22e'
    root=Part('root',(x,0,0),(0,0,turn))
    b=Part('body',(0,0,.2),(-6,0,0),root)
    b.box((0,.05,.5),(1.08,.92,1.0),R,top=(.86,.86))
    for i,w in enumerate((.66,.7,.7,.62)): b.box((0,-.41+.026*i,.16+.22*i),(w,.1,.19),CR,bev=.025,shade=.88)
    b.studs((.02,.05,.5),(1.0,.8,1.0),'+x',R2,[(-.2,.1,.2),(.22,-.2,.16)]); b.studs((-.02,.05,.5),(1.0,.8,1.0),'-x',R2,[(-.2,.1,.2),(.22,-.2,.16)])
    for i,(z,k) in enumerate(((.95,.24),(.62,.28),(.28,.24))): b.box((0,.54+.03*(2-i),z),(.13,k,k*1.15),GD,rot=(-55,0,0),top=(.6,.35),kind='glow',tip='#ffe352')
    for s in (-1,1):
        l=Part('leg',(s*.47,-.2,.0),(0,0,s*12),root)
        l.box((0,.12,.26),(.38,.62,.5),R,top=(.85,.8)); l.box((0,-.2,.12),(.42,.5,.24),R2)
        for i in (-1,0,1): l.box((i*.13,-.46,.08),(.09,.13,.12),CR,top=(.8,.6))
        a=Part('arm',(s*.45,-.38,.82),(30,s*14,0),root)
        a.box((0,0,-.2),(.24,.26,.46),R); a.box((0,-.02,-.44),(.27,.29,.16),R2)
        for i in (-1,1): a.box((i*.07,-.16,-.47),(.07,.09,.09),CR)
        w=Part('wing',(s*.36,.48,1.02),(12,s*-18,s*-24),root)
        w.box((s*.3,0,.2),(.74,.13,.14),DK,rot=(0,s*-32,0)); w.box((s*.88,0,.36),(.66,.11,.12),DK,rot=(0,s*8,0))
        w.box((s*.6,0,.47),(.15,.15,.24),GD,top=(.4,.4))
        for i,(px,h,z) in enumerate(((.22,.36,-.08),(.46,.56,.0),(.72,.62,.03),(.97,.46,.09),(1.17,.26,.15))):
            w.box((s*px,.0,z),(.265,.06,h),'#ff7a22',tip='#ffb53a',bev=.02)
            w.box((s*px,.0,z-h/2-.05),(.15,.055,.13),'#ff7a22',bev=.02)
    t=Part('tail',(.12,.42,.3),(0,0,-32),root)
    for i,(px,py,pz,k,r) in enumerate(((0,.12,-.02,.46,0),(.16,.4,-.06,.38,-28),(.42,.6,.0,.32,-52),(.68,.68,.16,.27,-75))):
        t.box((px,py,pz),(k,k*1.05,k),R if i%2==0 else R2,rot=(8*i,0,r))
        t.box((px,py,pz+k*.6),(.1,.17,.17),GD,rot=(0,0,r),top=(.5,.4),kind='glow',tip='#ffe352')
    flame(t,(.8,.7,.34),1.15)
    h=Part('head',(0,-.16,1.24),(4,-7,5),root)
    H=(1.5,1.2,1.1); C=(0,-.02,.55)
    h.box(C,H,R,top=(.95,.95),bev=.055)
    h.box((0,-.72,.27),(.86,.42,.42),R2,top=(.92,.9)); h.box((0,-.71,.07),(.76,.38,.13),CR)
    for s in (-1,1):
        h.box((s*.2,-.935,.38),(.1,.03,.08),DK,bev=.01); h.box((s*.29,-.9,.1),(.09,.07,.14),'#ffffff',rot=(180,0,0),top=(.5,.6),bev=.012)
        h.eye(s*.47,-.625,.62,'#ffb01e'); h.box((s*.47,-.635,.9),(.34,.07,.085),DK,rot=(0,s*-12,0),bev=.015)
        h.box((s*.62,-.61,.3),(.2,.05,.11),'#ff8f6a',bev=.02,shade=1)
        h.box((s*.46,.2,1.2),(.27,.27,.32),DK,rot=(-14,s*14,0),top=(.85,.85)); h.box((s*.54,.31,1.47),(.21,.21,.3),'#a8301f',rot=(-26,s*8,0),top=(.8,.8)); h.box((s*.555,.45,1.71),(.15,.15,.28),GD,rot=(-34,s*-4,0),top=(.35,.35),tip='#ffe9a0')
        e=Part('ear',(s*.74,.12,.62),(0,s*62,s*-20),h)
        e.box((0,0,.2),(.34,.1,.44),R2,top=(.5,.8)); e.box((0,-.05,.18),(.19,.05,.3),'#ff9a3a',top=(.45,.8),bev=.015)
        h.studs(C,(1.46,1.16,1.1),('+x' if s>0 else '-x'),R2,[(-.2,-.24,.2),(.24,.26,.2),(.3,-.22,.15)])
    h.studs(C,(1.4,1.14,1.1),'-y',R2,[(0,.3,.2),(-.4,.42,.12),(.4,.42,.12)])
    h.studs(C,(1.4,1.1,1.1),'+z',R2,[(-.18,-.3,.2),(.22,-.22,.15)]); h.studs(C,(1.4,1.14,1.1),'+y',R2,[(-.3,.2,.22),(.28,-.15,.2),(.05,.32,.14)])
    flame(h,(0,-.1,1.08),.62,(0,8,0))
    return root

def penguin(x=0,turn=0):
    B,B2,DK,WH,OR,ICE='#2f6fe0','#4c90f5','#1b3a94','#f2faff','#ff9d2b','#8feaff'
    root=Part('root',(x,0,0),(0,0,turn))
    b=Part('body',(0,0,.14),(0,0,0),root)
    b.box((0,.05,.58),(1.2,1.02,1.12),B,top=(.84,.84),bev=.055)
    b.box((0,-.435,.42),(.86,.14,.66),WH,shade=.86); b.box((0,-.41,.84),(.7,.12,.26),WH,shade=.95)
    b.studs((0,-.43,.45),(.86,.14,.8),'-y','#d9f1ff',[(-.27,-.2,.17),(.24,.05,.2),(0,-.34,.12)])
    b.studs((0,.05,.55),(1.1,.93,1.1),'+x',B2,[(.2,-.25,.2)]); b.studs((0,.05,.55),(1.1,.93,1.1),'-x',B2,[(.2,-.25,.2)])
    for px,z,k,r in ((0,.72,1,0),(-.27,.5,.7,-22),(.27,.5,.74,22),(0,.3,.62,0)):
        b.box((px,.62,z),(.24*k,.24*k,.62*k),'#4cc4ff',rot=(-48,r,45*0),top=(.3,.3),kind='ice',tip='#d8fbff',bev=.03)
    for s in (-1,1):
        l=Part('leg',(s*.31,-.16,0),(0,0,s*14),root)
        l.box((0,-.1,.09),(.42,.6,.18),OR)
        for i in (-1,0,1): l.box((i*.135,-.44,.07),(.115,.18,.13),'#ffb751')
        a=Part('wing',(s*.55,-.02,1.02),(0,s*(-38 if s<0 else -62),s*-50),root)
        a.box((s*.06,0,-.22),(.17,.5,.5),B,top=(1,.85)); a.box((s*.07,0,-.52),(.14,.4,.26),B2,rot=(0,s*-8,0)); a.box((s*.09,0,-.7),(.11,.26,.16),ICE,kind='ice')
    b.box((0,.42,.1),(.4,.44,.18),DK,rot=(-14,0,0))
    # scarf
    S1,S2='#12c9b4','#7af5dd'
    sc=Part('scarf',(0,-.02,1.2),(0,0,0),root)
    for i in range(10):
        a=i/10*2*math.pi; sc.box((.53*math.cos(a),.47*math.sin(a),.0),(.4,.2,.22),S1 if i%2 else S2,rot=(0,0,math.degrees(a)+90))
    e=Part('scarf_end',(.34,-.52,-.08),(-8,-8,0),sc)
    for i in range(4): e.box((0,-.03,-.09-.16*i),(.27,.1,.16),S2 if i%2 else S1)
    for i in (-1,0,1): e.box((i*.09,-.03,-.7),(.06,.07,.13),S2)
    sc.box((.34,-.57,.0),(.2,.1,.2),'#d8fbff',rot=(0,45,0),kind='ice',bev=.03)
    h=Part('head',(0,-.1,1.26),(3,7,-5),root)
    H=(1.46,1.2,1.08); C=(0,0,.54)
    h.box(C,H,B,top=(.94,.94),bev=.055)
    for s in (-1,1):
        h.box((s*.35,-.575,.5),(.6,.1,.66),WH,shade=.95); h.box((s*.35,-.57,.86),(.38,.09,.14),WH,shade=1)
        h.eye(s*.4,-.635,.55,'#27b8ff'); h.box((s*.55,-.63,.25),(.2,.05,.11),'#ff9db8',bev=.02,shade=1)
        h.studs(C,(1.42,1.16,1.08),('+x' if s>0 else '-x'),B2,[(-.22,.2,.2),(.22,-.1,.22),(-.12,-.3,.15)])
        h.box((s*.74,.05,.55),(.12,.36,.36),ICE,kind='ice',rot=(45,0,0),top=(1,1),bev=.03)
    h.box((0,-.56,.27),(.5,.1,.3),WH,shade=.95)
    h.box((0,-.72,.4),(.36,.3,.15),OR,bev=.03); h.box((0,-.69,.28),(.26,.24,.1),'#e87312'); h.box((0,-.745,.455),(.2,.16,.05),'#ffc56a',bev=.015)
    h.box((0,-.6,.97),(.2,.06,.2),B2,rot=(0,45,0))
    h.studs(C,(1.4,1.14,1.08),'+y',B2,[(-.28,.15,.24),(.25,-.18,.2),(.3,.3,.14)])
    # crown of ice
    for px,py,k,rx,ry in ((0,-.18,1.0,8,0),(-.27,-.1,.72,4,-16),(.27,-.1,.76,4,16),(-.47,.06,.48,0,-28),(.47,.06,.5,0,28),(.02,.16,.7,-18,3)):
        h.box((px,py,1.04+.3*k),(.25*k+.04,.25*k+.04,.66*k),'#45bfff',rot=(rx,ry,45),top=(.22,.22),kind='ice',tip='#e6fdff',bev=.03)
    return root

def egg(rare=False):
    """An egg of layers, in two halves that break apart along a zigzag: slots `low` and `top`."""
    r=Part('root'); low,top=Part('low',(0,0,0),(0,0,0),r),Part('top',(0,0,1.0),(0,0,0),r)
    A,B,S=('#3a2266','#5b37a0','#c46bff') if rare else ('#ffe9b8','#fff6dc','#ffb52a')
    wide=(.86,1.24,1.5,1.62,1.6,1.44,1.18,.8)
    for i,w in enumerate(wide):
        p=low if i<4 else top; z=.15+.28*i-(0 if i<4 else 1.0)
        for a,k in ((0,1),(45,.93)): p.box((0,0,z),(w*.78*k,w*.78*k,.3),A if i%2 else B,rot=(0,0,a),bev=.05,shade=.86)
    for i in range(8): # teeth of the crack
        a=i/8*2*math.pi; low.box((.56*math.cos(a),.56*math.sin(a),1.12),(.26,.12,.24),A,rot=(0,0,math.degrees(a)+90),top=(.2,1))
    for i in range(10): # spots, or crystals on the rare one
        a=i*2.4; z=.42+.17*i; w=wide[min(int(z/.28),7)]*.41; p,z=(low,z) if z<1.12 else (top,z-1.0)
        at=(w*math.cos(a),w*math.sin(a),z)
        if rare: p.box(at,(.2,.2,.42),S,rot=(0,62,math.degrees(a)),top=(.25,.25),kind='glow',tip='#f0d2ff')
        else: p.box(at,(.12,.3,.26),S,rot=(0,0,math.degrees(a)),bev=.03,shade=.9)
    if rare: top.box((0,0,1.42),(.26,.26,.5),S,rot=(0,0,45),top=(.2,.2),kind='glow',tip='#f0d2ff')
    else: top.box((0,0,1.27),(.34,.34,.12),S,rot=(0,0,45),bev=.03)
    return r

PETS=dict(dragon=dragon,ice=penguin,atom=robocat,wind=owl,water=axolotl,poison=frog,earth=turtle,bolt=fox,light=unicorn,demon=bat)
