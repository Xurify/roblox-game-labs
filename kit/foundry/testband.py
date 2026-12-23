import time, sys, os
from band import *
import scipy.io.wavfile as wf
os.makedirs('out/_band', exist_ok=True)
V={'nylon':(nylon,57),'steel':(steel,64),'bouzouki':(bouzouki,64),'upright':(upright,40),'slap':(slap,40),'ebass':(ebass,33),'pizz':(pizz,60),'surf':(surf,64),
'strings':(strings,60),'fiddle':(fiddle,74),'cello':(cello,45),'voices':(voices,57),'brass':(brass,58),'flute':(flute,79),'accordion':(accordion,67),'vibes':(vibes,65),'celesta':(celesta,84),'musicbox':(musicbox,81),'marimba':(marimba,60),'piano':(piano,57),'synth_bass':(synth_bass,40),'lead_gtr':(lead_gtr,76),'timp':(timp,41)}
D={'kick':kick,'snare':snare,'rim':rim,'hat':hat,'hatopen':lambda:hat(.6,True),'ride':ride,'crash':crash,'brush':brush,'taiko':taiko,'dum':lambda:frame(.8,'dum'),'tek':lambda:frame(.8,'tek'),'tamb':tambourine,'shaker':shaker,'snap':snap,'clap':clap,'stomp':stomp,'cowbell':cowbell,'block':block,'anvil':anvil,'drive':lambda:drive_gtr((40,47,52),.8),'organ':lambda:organ([60,64,67],.8)}
seed('t'); 
for f,m in V.values(): f(m,.2)
bad=[]
for k,(f,m) in V.items():
    t=time.time(); x=st(f(m,1.2)); dt=time.time()-t
    y=x.mean(1)[N(.15):N(1.1)]; z=np.abs(np.fft.rfft(y*np.hanning(len(y)),1<<19)); fr=np.fft.rfftfreq(1<<19,1/SR)
    w=hz(m); a=(fr>w*.944)&(fr<w*1.06); p=fr[a][z[a].argmax()]; c=1200*np.log2(p/w)
    print(f"{k:10s} {dt*1000:6.0f} ms  cents {c:+6.1f}  pk {np.abs(x).max():.2f}")
    wf.write(f'out/_band/{k}.wav',SR,(np.clip(x,-1,1)*32000).astype(np.int16))
for k,f in D.items():
    t=time.time(); x=st(f()); dt=time.time()-t
    print(f"{k:10s} {dt*1000:6.0f} ms  pk {np.abs(x).max():.2f} finite {np.isfinite(x).all()}")
    wf.write(f'out/_band/{k}.wav',SR,(np.clip(x,-1,1)*32000).astype(np.int16))
