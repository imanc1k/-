import numpy as np, wave, sys
sr=44100;n=int(sr*.38);t=np.arange(n)/sr;r=np.random.default_rng(3)
f=45+120*np.exp(-t/.03); body=np.sin(2*np.pi*np.cumsum(f)/sr)*np.exp(-t/.085)
ns=r.normal(size=n); lp=np.convolve(ns,np.ones(14)/14,'same')*3.7
crack=ns*np.exp(-t/.006)*.5+lp*np.exp(-t/.03)*.55
zap=np.sign(np.sin(2*np.pi*(900*t+30*np.sin(2*np.pi*63*t))))*lp*np.exp(-t/.07)*.18
x=np.tanh((body+crack+zap)*1.7); x*=np.minimum(1,(n-np.arange(n))/2000); x=x/np.abs(x).max()*.9
w=wave.open(sys.argv[1],'wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
