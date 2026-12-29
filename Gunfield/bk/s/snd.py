import wave,numpy as np,os,glob
from scipy import signal as sg
H=os.path.expanduser; L=H('~/snd/lib/Prepared SFX Library/'); O=H('~/gf/a/snd/'); SR=48000; rng=np.random.default_rng(3)
def rd(f):
    w=wave.open(f);n=w.getnframes();sr=w.getframerate();b=w.getsampwidth();c=w.getnchannels();a=np.frombuffer(w.readframes(n),np.uint8).reshape(-1,b)
    x=np.zeros(len(a),np.int32)
    for i in range(b): x|=a[:,i].astype(np.int32)<<(8*(4-b+i))
    x=(x/2**31).reshape(-1,c)
    return sg.resample_poly(x,1,2,axis=0) if sr==96000 else sg.resample_poly(x,160,147,axis=0)
def wr(n,x,pk=.95):
    x=x/np.abs(x).max()*pk; w=wave.open(O+n+'.wav','wb'); x=x if x.ndim==2 else x[:,None]; w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def shot(f,t,n,ln=1.5,drive=3.,low=1.6,hold=.07,t1=.11,t2=.42,body=1.):
    x=rd(L+f); i=int((t-.03)*SR); e=np.abs(x[i:i+int(.12*SR)]).max(1); i+=np.argmax(e>.12*e.max())-int(.002*SR); y=x[i:i+int(ln*SR)].copy(); y/=np.abs(y).max()
    b=sg.butter(2,140,'low',fs=SR,output='sos'); y=y+sg.sosfilt(b,y,axis=0)*low; y=np.tanh(y*drive)
    m=len(y); T=np.arange(m)/SR; k=int(.012*SR); env=np.sqrt(np.convolve((y**2).mean(1),np.hanning(k)/np.hanning(k).sum(),'same'))+1e-4
    a0=.34; u=np.maximum(T-hold,0); tgt=a0*np.exp(-u/t1)+.035*np.exp(-u/t2)
    g=np.where(T<hold*.6,1,np.minimum(1.,tgt/env)); g=np.convolve(np.pad(g,(k,k),'edge'),np.hanning(k)/np.hanning(k).sum(),'same')[k:-k]; y=y*g[:,None]
    w=rng.standard_normal((m,2)); w=sg.sosfilt(sg.butter(2,[90,1500],'band',fs=SR,output='sos'),w,axis=0); w/=np.sqrt((w**2).mean())
    y+=w*(np.clip((T-.02)/.05,0,1)*(.11*np.exp(-u/.16)+.022*np.exp(-u/.45)))[:,None]*body
    y[:int(.0008*SR)]*=np.linspace(0,1,int(.0008*SR))[:,None]; q=int(.5*SR); y[-q:]*=np.linspace(1,0,q)[:,None]**2; wr(n,y)
    e=np.sqrt((y[:m//960*960]**2).mean(1).reshape(-1,960).mean(1)); print(n,' '.join(str(int(99*v)) for v in e[:36]),'| biggest rise after 60ms',round(max(e[c]/max(e[3:c].min(),.02) for c in range(4,len(e))),2))
for n,q in dict(m4=[('AR-15/D_32P',.7),('AR-15/D_32P',5.64)],akm=[('AK-47/C_28P',.61),('AK-47/C_28P',3.25),('AK-47/C_28P',6.02),('AK-47/C_28P',9.15)],glock=[('Walther PPQ/X_39P',1.4),('Walther PPQ/X_39P',6.44),('Walther PPQ/X_39P',10.66)],m870=[('Mossberg/N_26P',.78),('Mossberg/N_26P',4.57),('Nova/O_17P',.69),('Nova/O_17P',3.7)]).items():
    for k in range(4): f,t=q[k%len(q)]; shot(f+'.wav',t,f'{n}_{k}',1.9 if n=='m870' else 1.5,body=dict(m4=1.,akm=1.15,glock=.6,m870=1.4)[n])
A=rd(H('~/snd/assaultriflereload1_0.wav')).mean(1);B=rd(H('~/snd/gunreload1.wav')).mean(1);C=rd(H('~/snd/shotguncock_0.wav')).mean(1)
for nm,x in (('A',A),('B',B),('C',C)):
    k=480;e=np.sqrt((x[:len(x)//k*k].reshape(-1,k)**2).mean(1)); print(nm,' '.join(f'{int(v*999)}' for v in e/e.max()))
def grain(n,f,q,dec,amp=1):
    t=np.arange(int(n*SR))/SR; return sum(a*np.sin(2*np.pi*ff*t+rng.uniform(0,6))*np.exp(-t/d) for ff,a,d in zip(f,q,dec))*amp
for i in range(3):
    t=np.arange(int(.5*SR))/SR; y=grain(.5,[3900+i*250,6200+i*170,9100,2300],[1,.7,.4,.25],[.07,.05,.03,.02]); y2=np.zeros(len(y))
    for d,a in ((0,1),(.11+i*.02,.45),(.19+i*.03,.22)): k=int(d*SR); y2[k:]+=y[:len(y)-k]*a
    y2[:20]*=np.linspace(0,1,20); wr(f'case_{i}',y2,.6)
def bp(x,a,b): return sg.sosfilt(sg.butter(2,[a,b],'band',fs=SR,output='sos'),x)
for i in range(6):
    n=int(.34*SR); t=np.arange(n)/SR; x=rng.standard_normal(n); sw=np.clip(rng.standard_normal(n//240+2),0,None)**2; sw=np.interp(np.arange(n)/240,np.arange(len(sw)),sw)
    y=bp(x,1800,7500)*sw*np.exp(-((t-.10)/.07)**2)*.5+bp(x,300,1500)*sw*np.exp(-((t-.07)/.05)**2)*.5+sg.sosfilt(sg.butter(2,130,'low',fs=SR,output='sos'),x)*np.exp(-t/.03)*2.2*np.clip(t/.004,0,1); y[-1200:]*=np.linspace(1,0,1200); wr(f'step_{i}',y,.5)
for i in range(3):
    n=int(.5*SR); t=np.arange(n)/SR; x=rng.standard_normal(n); y=bp(x,120,900)*np.exp(-t/.045)+bp(x,1500,6000)*np.exp(-t/.02)*.5+bp(x,2500,9000)*np.clip(rng.standard_normal(n//300+2)[np.minimum(np.arange(n)//300,n//300)],0,3)*np.exp(-t/.13)*.18; wr(f'dirt_{i}',y,.8)
    y=grain(.6,[1750+i*300,2900+i*410,4700,6900],[1,.8,.5,.4],[.09,.06,.05,.03])+bp(rng.standard_normal(int(.6*SR)),1000,8000)*np.exp(-np.arange(int(.6*SR))/SR/.012)*2; wr(f'metal_{i}',y,.8)
    y=bp(x,250,1600)*np.exp(-t/.028)+grain(.5,[410+i*50,760,1180],[1,.7,.4],[.03,.02,.02])*.8+bp(x,2000,7000)*np.exp(-t/.01)*.6; wr(f'wood_{i}',y,.8)
n=int(24*SR); x=rng.standard_normal((n,2)); g=np.interp(np.arange(n),np.linspace(0,n,25),np.r_[(lambda v:np.r_[v,v[0]])(rng.uniform(.35,1,24))])[:,None]; w=sg.sosfilt(sg.butter(1,[90,520],'band',fs=SR,output='sos'),x,axis=0)*g+sg.sosfilt(sg.butter(2,[1800,5200],'band',fs=SR,output='sos'),x,axis=0)*g**3*.12
k=SR; w[:k]=w[:k]*np.linspace(0,1,k)[:,None]+w[-k:]*np.linspace(1,0,k)[:,None]; wr('wind',w[:-k],.5)
def cut(n,x,a,b,pk=.7,r=1.):
    y=x[int(a*SR):int(b*SR)].copy(); y=sg.resample_poly(y,int(100*r),100) if r!=1 else y; k=min(400,len(y)//4); y[:60]*=np.linspace(0,1,60); y[-k:]*=np.linspace(1,0,k); wr(n,y,pk)
cut('mag_out',B,.05,.4);cut('mag_in',B,1.22,1.57,.85);cut('mag_tug',A,.14,.42);cut('bolt_back',A,1.02,1.17);cut('bolt_fwd',A,1.24,1.62,.9);cut('pump_back',C,.03,.215,.8);cut('pump_fwd',C,.215,.47,.9);cut('shell_in',B,.8,1.12,.6);cut('dry',C,.045,.09,.4,.8);cut('switch',B,.675,.73,.35);cut('slide_back',A,1.02,1.12,.7,.8);cut('slide_fwd',A,1.27,1.5,.85,.82);cut('draw',A,.12,.4,.35,1.2)
