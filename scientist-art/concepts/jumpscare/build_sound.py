"""Trial sounds for the caught screen: a hit and a torn voice, all made here. Usage: python3 build_sound.py"""
import pathlib, wave
import numpy as np
from scipy.signal import butter, sosfilt
OUT = pathlib.Path(__file__).resolve().parents[3]/"prototype/ward/scare"
SR = 44100
def band(x,lo,hi): return sosfilt(butter(2,[lo,hi],"band",fs=SR,output="sos"),x)
def scream(base, top, seconds, breath, seed):
    r = np.random.default_rng(seed); n = int(SR*seconds); t = np.arange(n)/SR
    env = np.minimum(t/.012,1)*np.clip((seconds-t)/.45,0,1)**1.4
    pitch = base+(top-base)*np.minimum(t/.10,1)**.6-.35*(top-base)*np.clip((t-.35)/seconds,0,1)
    jitter = np.interp(t,np.arange(0,seconds+.03,.011),r.normal(size=len(np.arange(0,seconds+.03,.011))))
    x = np.zeros(n)
    for k,(d,a) in enumerate([(1,1),(1.013,.8),(.503,.7),(1.49,.45),(2.03,.3)]):
        ph = np.cumsum(pitch*d*(1+.035*jitter+.03*np.sin(2*np.pi*(27+4*k)*t)))/SR
        x += a*(2*(ph%1)-1)
    noise = r.normal(size=n)
    x = np.tanh(1.8*x*(1+.6*np.sin(2*np.pi*38*t)))+breath*noise
    voice = band(x,650,1150)*1.3+band(x,1700,2900)+band(x,3300,5200)*.55+band(x,180,420)*.5
    hit = np.sin(2*np.pi*np.cumsum(38+75*np.exp(-t*16))/SR)*np.exp(-t*5.5)*1.5+band(noise,60,900)*np.exp(-t*24)*1.6
    y = np.tanh(1.5*(voice*env+hit*np.minimum(t/.002,1)))
    y *= np.clip((seconds-t)/.06,0,1)
    return y/np.abs(y).max()*.80   # leave headroom, startling but not painful
def save(name,y):
    with wave.open(str(OUT/name),"wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((y*32767).astype("<i2").tobytes())
    print(name,f"{len(y)/SR:.2f}s peak {np.abs(y).max():.2f} rms {np.sqrt((y**2).mean()):.2f}")
save("a.wav",scream(210,560,1.35,.5,3))
save("b.wav",scream(330,980,1.35,1.1,8))
