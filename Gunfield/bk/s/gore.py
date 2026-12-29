import numpy as np,os
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
SR=44100; r=np.random.default_rng(3); D=os.path.expanduser('~/gf/a/snd/')
bp=lambda x,a,b,o=2:sosfilt(butter(o,[a,b],'bandpass',fs=SR,output='sos'),x)
def w(n,x,pk=.85): x=x/np.abs(x).max()*pk; x[-400:]*=np.linspace(1,0,400); wavfile.write(D+n+'.wav',SR,(x*32767).astype('<i2'))
def blobs(T,n,f0,f1,dec):
    N=int(T*SR); o=np.zeros(N)
    for _ in range(n):
        t=r.random()**1.6*T*.75; L=int(SR*(.008+.03*r.random())); i=int(t*SR); L=min(L,N-i); e=np.exp(-np.arange(L)/L*5)*np.minimum(np.arange(L)/60,1); f=f0+(f1-f0)*r.random(); s=np.linspace(1,.55+.9*r.random(),L); o[i:i+L]+=np.sin(2*np.pi*np.cumsum(f*s)/SR)*e*r.random()*np.exp(-t*dec)
    return o
for k in range(3):
    T=.34; N=int(T*SR); t=np.arange(N)/SR
    x=bp(r.normal(size=N),90,420)*np.exp(-t*30)*2.2+bp(r.normal(size=N),700,3200)*np.exp(-t*(26+6*k))*.5+blobs(T,26,240,1100,7)*.35; w(f'squish_{k}',x)
T=.95; N=int(T*SR); t=np.arange(N)/SR
g=np.clip(bp(r.normal(size=N),4,38,1)*9,0,1.6); x=bp(r.normal(size=N),60,300)*np.exp(-t*17)*3+bp(r.normal(size=N),500,4200)*g*np.exp(-t*5.5)*.6+blobs(T,90,180,1300,3)*.4
for _ in range(9): i=int(r.random()**2*.35*SR); L=int(.012*SR); x[i:i+L]+=bp(r.normal(size=L),900,5200)*np.exp(-np.arange(L)/90)*1.1
w('rip',x)
T=.5; N=int(T*SR); t=np.arange(N)/SR; w('thud',np.sin(2*np.pi*np.cumsum(95*np.exp(-t*9)+38)/SR)*np.exp(-t*15)+bp(r.normal(size=N),80,900)*np.exp(-t*24)*.8+bp(r.normal(size=N),900,3500)*np.exp(-t*16)*.12)
