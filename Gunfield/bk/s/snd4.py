import sys,os
t=open(os.path.expanduser('~/bk/s/snd.py')).read(); exec(t[:t.index('for n,q in dict(m4')])
def peaks(f):
    x=np.abs(rd(L+f+'.wav')).max(1); k=480; e=x[:len(x)//k*k].reshape(-1,k).max(1); p=[]
    for i in range(1,len(e)):
        if e[i]>.45*e.max() and (not p or i-p[-1]>60): p.append(i)
    return [round(i*.01,2) for i in p]
if len(sys.argv)<2:
    for f in ['1911/A_34P','1911/A_42P','Carl Gustav M45/G_20P','Carl Gustav M45/G_22P','Carl Gustav M45/G_33P','Mosin Nagant/M_21P','Mosin Nagant/M_26P','Tikka/W_24P','Tikka/W_29P','SKS/U_14P','SKS/U_19P','Savage 10 .300 Blackout/T_17P','Arisaka/E_18P']: print(f,peaks(f))
else:
    Q=dict(m1911=([('1911/A_34P',1.54),('1911/A_34P',6.65),('1911/A_42P',.94),('1911/A_42P',5.)],.7,1.8),ump=([('Carl Gustav M45/G_20P',.34),('Carl Gustav M45/G_20P',2.25),('Carl Gustav M45/G_20P',5.26),('Carl Gustav M45/G_22P',3.9)],.55,1.5),fal=([('Tikka/W_24P',.75),('Tikka/W_24P',5.37)],1.3,1.9),mosin=([('Mosin Nagant/M_21P',1.03),('Mosin Nagant/M_21P',5.01),('Mosin Nagant/M_21P',9.15),('Mosin Nagant/M_26P',6.1)],1.45,2.),awm=([('Tikka/W_29P',.57),('Tikka/W_29P',5.66)],1.8,2.6))
    for n,(q,b,lo) in Q.items():
        for k in range(4): f,x=q[k%len(q)]; shot(f+'.wav',x,f'{n}_{k}',2.1 if n in('awm','mosin') else 1.6,body=b,low=lo,t2=.6 if n in('awm','mosin') else .42)
    s=t[t.index('def cut('):t.index("cut('mag_out'")]; exec(s)
    A=rd(H('~/snd/assaultriflereload1_0.wav')).mean(1);B=rd(H('~/snd/gunreload1.wav')).mean(1)
    cut('bolt_up',A,1.02,1.09,.5,.9);cut('bolt_down',A,1.255,1.36,.55,1.1);cut('round_in',B,.82,1.0,.5,.8)
