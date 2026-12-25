#!/usr/bin/env python3
"""1.9 효과음 굽기: python tools/sfx.py  (numpy, soundfile 필요)
물건, 동물, 날씨, 전철은 누구나 쓸 수 있게 공개된(CC0) 녹음에서 잘라 쓰고, 목소리와 만화 소리는 파형을 계산해 만든다.
받는 곳(환경 변수로 폴더를 알려 준다): ESC=ESC-50 모음(github.com/karolpiczak/ESC-50, 원본이 CC0인 것만 고름), KIT=SFX Kit(npm @fastmotion/sfx, CC0), VCSL=github.com/sgossner/VCSL(CC0).
결과는 game/sound/sfx.wav(24000Hz, 모노) 한 장과 자리표 game/sfx.gd. 쓴 녹음의 이름과 만든 이는 SOUND_CREDITS.md."""
import numpy as np, wave, os, soundfile
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'sound'); SR = 24000; rng = np.random.default_rng(6); BANK = {}
T = lambda d: np.arange(int(SR*d))/SR
def env(t, a=.004, k=12.0): return np.minimum(t/a, 1)*np.exp(-k*t)
def osc(f, t, shape='sin'):
    p = np.cumsum(np.broadcast_to(f, t.shape))/SR
    return {'sin': np.sin(2*np.pi*p), 'tri': 2*abs(2*(p % 1)-1)-1, 'sq': np.tanh(4*np.sin(2*np.pi*p)), 'saw': 2*(p % 1)-1}[shape]
def noise(d, lo=0, hi=11000):
    n = int(SR*d); s = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1/SR); s *= 1/(1+(lo/np.maximum(f, 1))**4)/(1+(f/hi)**4); a = np.fft.irfft(s, n); return a/abs(a).max()
def mix(d, *parts):
    a = np.zeros(int(SR*d)+1)
    for at, x in parts: i = int(at*SR); x = x[:len(a)-i]; a[i:i+len(x)] += x
    return a
def bell(f, d, k=6): t = T(d); return env(t, .002, k)*(osc(f, t)+.35*osc(f*2.76, t)*np.exp(-9*t)+.2*osc(f*5.4, t)*np.exp(-20*t))
def vowel(f, d, f1, f2, k=9):
    """목소리 같은 소리: 배음에 모음 울림 두 개를 씌운다"""
    t = T(d); base = np.broadcast_to(f, t.shape); a = np.zeros(len(t))
    for h in range(1, 14):
        q = float(np.mean(base))*h; g = np.exp(-((q-f1)/230)**2)+.7*np.exp(-((q-f2)/330)**2)+.05; a += g*osc(base*h, t)/h**.4
    return a*np.minimum(t/.008, 1)*np.minimum((d-t)/.03, 1)*np.exp(-k*t*.3)
def save(name, a, gain=.7):
    a = np.asarray(a, float); a = a/abs(a).max(); crest = 1/np.sqrt((a**2).mean()); a = np.tanh(a*min(5, crest/3.6)) if crest > 6 and not name.startswith('voice') else a; a = a/abs(a).max()*gain; n = min(len(a)//4, 180)
    if name not in ('rain', 'cricket', 'sizzle', 'stream', 'rail'): a[-n:] *= np.linspace(1, 0, n)
    BANK[name] = (a*32767).astype('<i2')
HOME = os.path.expanduser('~/snd'); ESC, KIT, VCSL = (os.environ.get(k, HOME+v) for k, v in (('ESC', '/esc/audio'), ('KIT', '/npm/package/sounds'), ('VCSL', '/vcsl')))
def clip(f, at=0, d=None):
    """녹음 한 토막을 우리 표본 속도로"""
    a, r = soundfile.read(f, always_2d=True); a = a.mean(1); a = a[int(at*r):int((at+d)*r) if d else None]; n = int(d*SR) if d and len(a) >= int(d*r)-2 else int(len(a)*SR/r); F = np.fft.rfft(a); k = n//2+1; F = F[:k] if len(F) >= k else np.pad(F, (0, k-len(F))); return np.fft.irfft(F, n)
def esc(f, at=0, d=None): return clip(f'{ESC}/{f}.wav', at, d)
def kit(f, at=0, d=None): return clip(f'{KIT}/{f}.flac', at, d)
def snug(a, d, start=.02):
    """앞의 빈 곳을 자르고 뒤를 부드럽게 닫는다"""
    m = abs(a); i = max(0, int(np.argmax(m > m.max()*start))-int(SR*.004)); a = a[i:i+int(SR*d)].copy(); n = min(len(a), int(SR*min(.12, d*.4))); a[-n:] *= np.linspace(1, 0, n); a[:60] *= np.linspace(0, 1, min(60, len(a))); return a
def steps(a, n, d=.17):
    """걷는 녹음에서 가장 또렷한 발소리 n개"""
    w = int(SR*.01); e = np.array([np.sqrt((a[i:i+w]**2).mean()) for i in range(0, len(a)-w, w)]); rise = e[2:]-e[:-2]; out = []; r = rise.copy()
    while len(out) < n: i = int(np.argmax(r)); out.append(snug(a[max(0, i*w-int(.01*SR)):][:int(SR*(d+.05))], d, .08)); r[max(0, i-25):i+25] = -1
    return out
def band(a, lo, hi): F = np.fft.rfft(a); f = np.fft.rfftfreq(len(a), 1/SR); return np.fft.irfft(F/(1+(lo/np.maximum(f, 1))**4)/(1+(f/hi)**4), len(a))
def loop(d, a): n = int(SR*d); m = len(a)-n; a = a.copy(); k = np.linspace(0, 1, m); a[:m] = a[:m]*np.sqrt(k)+a[n:n+m]*np.sqrt(1-k); return a[:n]

def main():
    os.makedirs(OUT, exist_ok=True)
    for i in (1, 2):                                           # 발소리: 보도, 골목, 빗길, 숲길 흙
        t = T(.09); p = 1+.12*(i-1.5)
        save(f'step_stone{i}', env(t, .001, 60)*(noise(.09, 500, 2600)*.5+osc(190*p*np.exp(-12*t), t)), .38)
        save(f'step_alley{i}', env(t, .001, 48)*(noise(.09, 250, 1500)*.45+osc(140*p*np.exp(-10*t), t)), .36)
        t = T(.17); save(f'step_wet{i}', env(t, .004, 26)*noise(.17, 900, 5200)*.7+env(t, .002, 38)*osc(520*p*np.exp(6*t), t)*.4, .34)
        t = T(.13); save(f'step_soil{i}', env(t, .01, 34)*noise(.13, 300, 3600)*(1+.6*np.sign(noise(.13, 0, 90))), .3)
    for n, f, a, b, d in (('voice_lion', 215, 620, 1150, .085), ('voice_bunny', 470, 900, 2100, .07), ('voice_granny', 300, 560, 1500, .09), ('voice_boss', 165, 640, 1050, .09), ('voice_alba', 370, 760, 1900, .075), ('voice_owner', 235, 480, 1350, .09)):
        t = T(d); save(n, vowel(f*(1+.10*np.sin(np.pi*t/d)), d, a, b), .5)
    t = T(.55); save('boing', env(t, .003, 6)*osc(240+260*np.exp(-5*t)*np.sin(2*np.pi*13*t)+240*t, t, 'tri'), .55)       # 띠용
    t = T(.34); save('gasp', env(t, .003, 9)*(osc(420+1500*t, t, 'sq')*.4+osc(840+3000*t, t)), .4)
    t = T(.38); save('stamp', mix(.4, (0, env(t, .001, 17)*osc(105*np.exp(-5*t)+38, t)), (0, noise(.05, 300, 3800)*np.linspace(1, 0, int(SR*.05))*.6), (.1, bell(1568, .28, 14)*.18)), .8)   # 도장 쾅
    save('crunch', mix(.34, *[(q, noise(.045, 1400, 8000)*env(T(.045), .001, 70)*g) for q, g in ((0, 1), (.03, .6), (.075, .8), (.12, .5), (.19, .7), (.225, .4))]), .55)
    t = T(.75); save('fire', noise(.75, 180, 2600)*np.minimum(t/.12, 1)*np.exp(-2.6*t)*(1+.55*np.sin(2*np.pi*23*t+3*np.sin(40*t)))+.2*osc(90+30*np.sin(30*t), t)*np.exp(-4*t), .6)
    t = T(.46); save('slurp', noise(.46, 900, 4200)*np.sin(np.pi*t/.46)**.6*(.6+.4*np.sin(2*np.pi*(18+30*t)*t))+.35*osc(500+900*t, t)*np.sin(np.pi*t/.46), .42)
    save('tada', mix(1.2, *[(q, bell(f, 1.0, 5)*g) for q, f, g in ((0, 784, .7), (.09, 988, .7), (.18, 1175, .8), (.3, 1568, 1), (.3, 1976, .5))]), .5)
    save('sparkle', mix(.8, *[(i*.055, bell(f, .5, 9)*.6) for i, f in enumerate((1568, 1760, 2093, 2349, 2637, 3136))]), .32)
    t = T(.09); save('pop', env(t, .002, 34)*osc(520+2400*t, t), .5); save('tap', mix(.1, (0, bell(1318, .09, 45))), .35); save('open', mix(.24, (0, bell(988, .16, 22)), (.06, bell(1318, .18, 20))), .35); save('close', mix(.24, (0, bell(1318, .16, 22)), (.06, bell(988, .18, 20))), .35)
    t = T(.2); save('page', noise(.2, 1500, 7000)*np.sin(np.pi*t/.2)**2, .3)
    t = T(.42); g = (t < .15) | ((t > .2) & (t < .4)); save('honk', g*(osc(415, t, 'sq')+osc(523, t, 'sq')*.8), .32)                                              # 빵빵
    save('arrive', mix(2.3, *[(q, bell(f, 1.1, 4)*.7) for q, f in ((0, 659), (.22, 880), (.44, 1109), (.66, 988), (.94, 1319), (1.22, 1109))]), .34)                      # 역 도착음(자체 멜로디)
    t = T(2.2); clack = sum(np.exp(-((t-q) % .55)*60)*((t % .55) >= 0) for q in (0, .11)); save('train', noise(2.2, 40, 420)*np.sin(np.pi*t/2.2)*.9+noise(2.2, 700, 2600)*clack*.22*np.sin(np.pi*t/2.2), .5)
    save('signal', mix(1.0, *[(i*.25, env(T(.12), .004, 16)*osc((1046 if i % 2 == 0 else 880), T(.12))) for i in range(4)]), .22)
    t = T(.5); f = 560+260*np.sin(np.pi*np.minimum(t/.42, 1))-90*t; save('meow', vowel(f, .5, 1000, 2300, 3)*np.sin(np.pi*np.minimum(t/.5, 1))**.5, .34)
    t = T(.13); save('bark', mix(.42, *[(q, vowel(330*p+190*np.exp(-28*t), .13, 750, 1500, 4)) for q, p in ((0, 1), (.2, 1.08))]), .42)
    t = T(.5); save('splash', noise(.5, 500, 5200)*np.exp(-9*t)*np.minimum(t/.004, 1)+.5*osc(260+900*t, t)*np.exp(-12*t), .42)
    save('giggle', mix(.72, *[(i*.12, vowel(520*(1-.05*i)*(1+.12*np.sin(np.pi*T(.1)/.1)), .1, 900, 2000, 5)*(1-.1*i)) for i in range(5)]), .4)
    save('bell', mix(.9, (0, bell(1568, .8, 5)), (.16, bell(1318, .8, 5))), .36); save('shutter', mix(.24, (0, noise(.04, 900, 8000)*env(T(.04), .001, 90)), (.09, noise(.06, 700, 6000)*env(T(.06), .001, 70))), .5)
    save('snip', mix(.42, *[(q, noise(.05, 2600, 9000)*env(T(.05), .001, 80)+.3*bell(3400, .05, 60)) for q in (0, .12, .24)]), .38)
    t = T(.42); save('slip', env(t, .01, 3)*osc(900-1500*t+60*np.sin(60*t), t, 'tri'), .42); t = T(1.0); save('fall', np.minimum(t/.02, 1)*np.minimum((1-t)/.1, 1)*osc(1500-1150*t+14*np.sin(44*t), t), .3)
    t = T(.3); save('thud', env(t, .001, 15)*osc(130*np.exp(-6*t)+42, t)+noise(.3, 100, 1600)*np.exp(-26*t)*.6, .7)
    t = T(.95); save('belly', osc(82+38*np.sin(9*t)+26*np.sin(31*t), t, 'saw')*(.5+.5*np.sin(2*np.pi*11*t+3*np.sin(6*t)))*np.sin(np.pi*t/.95)**.5+.25*noise(.95, 60, 500)*np.sin(np.pi*t/.95), .62)
    save('clap', mix(.16, *[(q, noise(.1, 700, 4200)*env(T(.1), .001, 48)) for q in (0, .011, .02)]), .5)
    t = T(.7); save('roar', np.tanh(3*(vowel(190+60*np.sin(np.pi*t/.7), .7, 760, 1250, 2)+.25*noise(.7, 200, 2600)*np.sin(np.pi*t/.7))), .5)
    t = T(.5); save('zap', (osc(118, t, 'saw')*.5+noise(.5, 1800, 9000))*(np.sin(2*np.pi*31*t+5*np.sin(17*t)) > -.1)*np.exp(-4*t), .4)
    save('chirp', mix(.6, *[(q, env(T(.07), .008, 22)*osc(f+1500*np.sin(T(.07)*44), T(.07))) for q, f in ((0, 3300), (.1, 3700), (.2, 3300), (.42, 3900))]), .16)
    t = T(.9); save('car', noise(.9, 120, 1300)*np.sin(np.pi*t/.9)**2, .26); t = T(.8); save('bus', noise(.8, 1400, 6500)*np.exp(-5*t)*np.minimum(t/.02, 1)+osc(70, t, 'saw')*.12*np.exp(-2*t), .34)
    t = T(1.0); save('cry', vowel(620+70*np.sin(2*np.pi*7*t)-120*t, 1.0, 850, 1500, 1.5)*(.55+.45*np.sin(2*np.pi*3.4*t)**2), .36)
    t = T(.3); save('whoosh', noise(.3, 500, 4200)*np.sin(np.pi*t/.3)**2, .34)
    a = noise(4.6, 500, 6500)*.55; [a.__setitem__(slice(i, i+260), a[i:i+260]+env(T(.0118), .0005, 420)[:260]*osc(rng.uniform(1300, 3200), T(.0118))[:260]*rng.uniform(.1, .5)) for i in rng.integers(0, len(a)-300, 330)]; save('rain', loop(4.0, a), .4)
    t = T(4.4); save('cricket', loop(4.0, osc(4150, t)*(.5+.5*np.sin(2*np.pi*31*t))*((t % 1.0) < .55)*np.sin(np.pi*np.minimum((t % 1.0)/.55, 1))+.02*noise(4.4, 200, 2000)), .1)
    # ---- 진짜 녹음으로 바꾸기. 위에서 만든 같은 이름을 덮어쓴다
    for kind, f, lo, hi, g in (('stone', '1-155858-A-25', 90, 7000, .34), ('alley', '5-244310-A-25', 110, 6000, .32), ('wet', '1-51147-A-25', 200, 8000, .3), ('soil', '4-218304-A-25', 160, 9000, .28)):
        for n, x in enumerate(steps(band(esc(f), lo, hi), 2)): save(f'step_{kind}{n+1}', x, g)
    save('fire', snug(esc('5-213802-A-12', .6, 1.3)*np.linspace(1, .4, int(1.3*SR)), 1.2), .5); save('slurp', snug(esc('1-37226-A-29', 2.35, .75), .7), .42); save('page', snug(kit('everyday-props/props-page-turn'), .5), .4)
    save('honk', snug(esc('2-125520-A-43', 0, .5), .45), .34); save('splash', snug(kit('everyday-props/props-splash'), .66), .45); save('bell', snug(kit('everyday-props/props-shop-bell'), 1.35), .4); save('shutter', kit('mechanical/mechanical-shutter-light'), .5)
    x = kit('everyday-props/props-scissors'); save('snip', mix(.62, *[(q, x) for q in (0, .19, .38)]), .4); save('thud', snug(kit('impacts/impact-heavy-soft'), .32), .75); save('pop', kit('pops/pop-small-bubble'), .5)
    save('meow', snug(esc('2-110011-A-5'), .95), .36); save('bark', mix(.72, (0, snug(esc('3-155312-A-0', 0, .33), .32)), (.36, snug(esc('3-155312-A-0', .4, .33), .32))), .42); save('chirp', snug(esc('3-181132-A-14', .3, .75), .7), .2)
    c = [clip(f'{VCSL}/Idiophones/Struck Idiophones/Claps/Clap_rr{q}.wav') for q in (1, 3)]; save('clap', snug(c[0], .22), .5)
    save('car', snug(esc('5-243773-A-44', 1, 1.5)*np.hanning(int(1.5*SR))**1.3, 1.45, .0), .3); save('bus', mix(1.2, (0, esc('3-128160-A-44', .5, 1.15)*np.linspace(.8, .1, int(1.15*SR))*.8), (0, BANK['bus']/32767*.6)), .36)
    save('train', snug(esc('4-165845-A-45', .4, 2.2)*np.hanning(int(2.2*SR))**.7, 2.15, 0), .5)
    save('brake', snug(esc('5-197118-A-45', .2, 3.0)*np.linspace(1, .25, 3*SR), 2.95, 0), .42)          # 역에 서는 전철
    x = kit('mechanical/mechanical-slider-heavy'); save('door', mix(1.05, (0, bell(988, .3, 9)*.12), (.14, bell(784, .3, 9)*.12), (.28, x/abs(x).max())), .42)       # 안전문
    save('gate', mix(.3, (0, env(T(.09), .003, 20)*osc(2093, T(.09))), (.11, env(T(.15), .003, 14)*osc(2637, T(.15)))), .26)                     # 삑, 교통카드
    save('sweep', mix(.8, *[(q, snug(kit('writing-and-drawing/writing-wipe', 0, .34), .33)) for q in (0, .42)]), .24); save('coin', snug(kit('money/money-coin-drop'), .66), .34); save('spring', snug(kit('bounce-spin-zoom/move-spring'), .85), .42)
    save('applause', kit('celebration/celebration-applause-small', 0, 2.4)*np.linspace(1, 0, int(2.4*SR)), .4); save('thunder', snug(esc('4-156993-A-19', .45, 2.6)*np.linspace(1, 0, int(2.6*SR))**.7, 2.5), .55); save('achoo', snug(esc('1-59324-A-21', .28, .75), .7), .48)
    save('rain', loop(4.0, band(esc('1-50060-A-10', .2, 4.5), 200, 9000)), .3); save('cricket', loop(4.0, band(esc('4-202749-A-13', .2, 4.5), 1200, 11000)), .12)
    save('sizzle', loop(2.6, band(esc('5-186924-A-12', .3, 3.0), 700, 10000)), .26); save('stream', loop(3.4, band(esc('1-51433-A-17', 0, 3.7), 250, 7000)), .26); save('rail', loop(3.6, band(esc('5-197121-A-45', .4, 4.0), 50, 4200)), .36)
    at, gap, all_, row = 0, np.zeros(64, '<i2'), [], []
    for n, x in BANK.items(): row.append(f'"{n}":[{at},{len(x)}],\n'); all_ += [x, gap]; at += len(x)+64
    with wave.open(f'{OUT}/sfx.wav', 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(np.concatenate(all_).tobytes())
    open(os.path.join(OUT, '..', 'sfx.gd'), 'w', encoding='utf8', newline='\n').write('# tools/sfx.py가 만든다. 이름: [시작 표본, 길이]\nconst AT={\n'+''.join(row)+'}\n'); print(len(BANK), 'sounds', at*2//1024, 'KB')
if __name__ == '__main__': main()
