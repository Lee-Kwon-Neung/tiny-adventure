#!/usr/bin/env python3
"""1.9 음악 굽기: python tools/music.py [곡 이름]
필요한 것: fluidsynth, ffmpeg(libvorbis), numpy, scipy, soundfile
악기 묶음: MuseScore_General_Full.sf3(MIT). 데비안 musescore-general-soundfont 패키지에 들어 있다. SF2 환경 변수로 바꿀 수 있다.
녹음 악기: VCSL(CC0, https://github.com/sgossner/VCSL). 받은 폴더를 VCSL 환경 변수로 알려 준다. 진짜 악기를 한 음씩 녹음한 것이라 주선율과 타악기에 쓴다.
여덟 곡 모두 이 게임을 위해 새로 쓴 멜로디다. 악보를 고치고 다시 실행하면 game/sound/bgm_*.ogg가 바뀐다.
음표는 '이름/박자', r은 쉼표. 한 줄이 한 마디이고 박자 합이 맞지 않으면 멈춘다."""
import subprocess, struct, os, random, tempfile, wave, sys
import numpy as np, glob, re, soundfile
from scipy.signal import fftconvolve
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'sound')
SF = os.environ.get('SF2', '/usr/share/sounds/sf3/MuseScore_General_Full.sf3')
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
QUAL = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'M7': (0, 4, 7, 11), 'm6': (0, 3, 7, 9), '6': (0, 4, 7, 9), 'm9': (0, 3, 10, 14), 's7': (0, 5, 7, 10)}
def note(s):
    a = 1 + (len(s) > 2 and s[1] in '#b'); return STEP[s[0]] + (1 if s[1:a] == '#' else -1 if s[1:a] == 'b' else 0) + 12*(int(s[a:])+1)
def chord(s):
    s, _, bass = s.partition('/'); a = 1 + (len(s) > 1 and s[1] in '#b'); root = note(s[:a]+'0') % 12
    return root, [root+q for q in QUAL[s[a:]]], note((bass or s[:a])+'0') % 12

VCSL = os.environ.get('VCSL', os.path.expanduser('~/snd/vcsl')); SR = 44100
class Real:
    """한 음씩 녹음한 악기. 파일 이름의 음을 읽고 실제 높이를 재서 옥타브 표기 차이를 바로잡는다"""
    SET = dict(ocarina=('*/*/Ocarina, Typical/Sustains/SusVib/*.wav', 'hold'), recorder=('*/*/Baroque Soprano Recorder/Sustain/*.wav', 'hold'), harmonica=('*/*/Harmonica-Hohner-Special20-C/Sustains/Vib/*.wav', 'hold'),
        piano=('*/*/Upright Piano, Knight/Sustains/*.wav', 'ring'), uke=('*/*/Strumstick/Finger/*.wav', 'ring'), harp=('*/*/Concert Harp/*.wav', 'ring'), marimba=('*/*/Marimba/*.wav', 'ring'), glock=('*/*/Glockenspiel/*.wav', 'ring'), vibes=('*/*/Vibraphone/Soft Mallets/*.wav', 'ring'), chime=('*/*/Hand Chimes/*main.wav', 'ring'))
    HIT = {36: 'Cajon/Cajon_hit1_mp*', 38: 'Snare Drum, Modern 1/Snare2_taps_v4*', 37: 'Cajon/Cajon_hit2_mp*', 39: 'Claps/Clap_rr*', 54: 'Tambourine 1/Tamb1_Hit_v1*', 70: 'Shaker, Small/Mid_ShakerDouble*', 76: 'Woodblock/wood_click_mp*', 77: 'Woodblock/wood_click2_mp*', 81: 'Triangles/Triangle3_Hit_v1*'}
    cache = {}
    @classmethod
    def get(c, n):
        if n not in c.cache: c.cache[n] = c(n)
        return c.cache[n]
    def load(s, f):
        a, r = soundfile.read(f, dtype='float32', always_2d=True); a = a[:, :2] if a.shape[1] > 1 else np.repeat(a, 2, 1); m = abs(a).max(1); i = max(0, int(np.argmax(m > m.max()*.02))-int(r*.002)); a = a[i:i+int(r*6)]
        return (a if r == SR else np.stack([np.interp(np.arange(0, len(a), r/SR), np.arange(len(a)), a[:, k]) for k in (0, 1)], 1).astype(np.float32))/max(1e-6, m.max())
    def __init__(s, n):
        s.kind = 'hit' if n == 'drums' else s.SET[n][1]; s.notes = {}; s.name = n; s.turn = 0
        if n == 'drums': s.hits = {k: [s.load(f) for f in sorted(glob.glob(glob.escape(VCSL)+'/*/*/'+v+'.wav'))[:4]] for k, v in s.HIT.items()}; assert all(s.hits.values()), {k: len(v) for k, v in s.hits.items()}; return
        files = glob.glob(glob.escape(VCSL)+'/'+s.SET[n][0]); assert files, n; got = {}
        for f in files:
            m = re.findall(r'_([A-G]#?-?\d)(?=[_.])', os.path.basename(f))
            if m: q = m[-1]; got.setdefault(STEP[q[0]]+('#' in q)+12*(int(re.sub(r'[A-G]#?', '', q))+1), []).append(f)
        votes = []; raw = {}
        for k, fs in got.items():
            fs = sorted(fs); f = fs[len(fs)//2]; a = s.load(f); raw[k] = a; w = a[int(SR*.12):int(SR*.12)+32768].mean(1); w = np.pad(w, (0, 32768-len(w)))*np.hanning(32768); F = abs(np.fft.rfft(w, 131072)); hz = SR/131072
            best = []
            for o in (-12, 0, 12, 24):
                f0 = 440*2**((k+o-69)/12); sc = sum(F[int(f0*h*.98/hz):int(f0*h*1.02/hz)+2].max()/h**.35 for h in (1, 2, 3)) if f0*3 < 20000 else 0; half = F[int(f0*.5*.98/hz):int(f0*.5*1.02/hz)+2].max(); best.append((F[int(f0*.98/hz):int(f0*1.02/hz)+2].max()*2+sc-2.4*half, o))
            votes.append(max(best)[1])
        s.off = max(set(votes), key=votes.count); s.notes = {k+s.off: a for k, a in raw.items()}
    def play(s, out, t, n, d, v):
        i = int(t*SR)
        if s.kind == 'hit':
            if n not in s.hits: return False
            q = s.hits[n]; s.turn += 1; a = q[s.turn % len(q)]*(v/127)**1.3; e = min(len(a), len(out)-i); out[i:i+e] += a[:e]; return True
        k = min(s.notes, key=lambda q: (abs(q-n), q)); src = s.notes[k]; r = 2**((n-k)/12); tail = .09 if s.kind == 'hold' else (.5 if s.name in ('piano', 'uke') else 1.4)
        m = min(int((d+tail)*SR), int((len(src)-2)/r), len(out)-i)
        if m < 200: return True
        x = np.arange(m)*r; j = x.astype(int); fr = (x-j)[:, None].astype(np.float32); a = src[j]*(1-fr)+src[j+1]*fr; g = np.ones(m, np.float32); h = min(m, int(d*SR)); g[h:] = np.exp(-np.arange(m-h)/(tail*SR/4)); z = min(m, 400); g[m-z:] *= np.linspace(1, 0, z)
        if s.kind == 'hold': u = min(m, int(SR*.025)); g[:u] *= np.linspace(0, 1, u)
        out[i:i+m] += a*g[:, None]*(v/127)**1.5; return True
def hall(a, wet=.16, secs=1.5, seed=3):
    """작은 공연장 울림"""
    rng = np.random.default_rng(seed); n = int(SR*secs); t = np.arange(n)/SR; o = []
    for k in (0, 1):
        h = rng.standard_normal(n)*np.exp(-t*4.6/secs*1.5); H = np.fft.rfft(h); f = np.fft.rfftfreq(n, 1/SR); H *= 1/(1+(f/4200)**2)*(f/(f+180)); h = np.fft.irfft(H, n)*np.minimum(t/.012, 1); h /= np.sqrt((h**2).sum()); o.append(fftconvolve(a[:, k], np.concatenate([np.zeros(int(SR*.018)), h]))[:len(a)])
    return a+wet*np.stack(o, 1).astype(np.float32)

class Song:
    def __init__(s, bpm, beats, chords, melody, swing=0.0):
        s.bpm, s.beats, s.swing = bpm, beats, swing; s.ch = [chord(c) for c in chords.split()]; s.ev = []; s.prog = {}; s.real = {}; s.len = len(s.ch)*beats; s.mel = []; s.rng = random.Random(bpm)
        lines = [q.split() for q in melody.strip().splitlines()]; assert len(lines) == len(s.ch), (len(lines), len(s.ch))
        for i, bar in enumerate(lines):
            t = 0.0
            for q in bar:
                n, d = q.split('/'); d = float(d)
                if n != 'r': s.mel.append((i*beats+t, note(n), d))
                t += d
            assert abs(t-beats) < .01, (i+1, t)
    def at(s, t):
        b = t % 1; return int(t)+b+(s.swing*(b/.5 if b <= .5 else (1-b)/.5) if s.swing else 0)
    def put(s, c, t, n, d, v): s.ev.append((c, s.at(t)+s.rng.uniform(-.008, .008), n, d, max(1, min(127, int(v+s.rng.uniform(-5, 5))))))
    def inst(s, c, p, vol, pan=64, rev=50, real=None, gain=1.0): s.prog[c] = (p, vol, pan, rev); s.real[c] = (real, gain)
    def lead(s, c, v, shift=0, a=0, b=99, legato=.92):
        for t, n, d in s.mel:
            if a <= t//s.beats < b: s.put(c, t, n+shift, d*legato, v+(8 if t % s.beats == 0 else 0)+(4 if d >= 1 else 0))
    def bars(s, a=0, b=99): return [(i, i*s.beats, *c) for i, c in enumerate(s.ch) if a <= i < b]
    def voice(s, notes, low): return sorted(low+(n-low) % 12 for n in notes)
    def arp(s, c, v, low, pat, step, a=0, b=99, d=None):
        for i, t, _, ns, _ in s.bars(a, b):
            w = s.voice(ns, low); w = w+[q+12 for q in w]
            for k in range(int(s.beats/step)):
                p = pat[k % len(pat)]
                if p is not None: s.put(c, t+k*step, w[p % len(w)], d or step*1.6, v+(6 if k == 0 else 0))
    def hits(s, c, v, low, times, d, a=0, b=99, strum=0.0):
        for i, t, _, ns, _ in s.bars(a, b):
            for u in times:
                for k, n in enumerate(s.voice(ns, low)): s.put(c, t+u+k*strum, n, d, v-(0 if u == int(u) else 6))
    def bass(s, c, v, low, pat, a=0, b=99, d=.8):
        """pat: (박, 음) 음은 r 근음, 5 다섯째, o 옥타브, n 다음 마디로 다가가는 음"""
        for i, t, root, ns, bs in s.bars(a, b):
            nx = s.ch[(i+1) % len(s.ch)][2]
            for u, q in pat:
                n = low+(bs-low) % 12; n = {'r': n, '5': low+(root+(ns[2]-ns[0])-low) % 12, '3': low+(ns[1]-low) % 12, 'o': n+12, 'n': low+(nx-1-low) % 12}[q]; s.put(c, t+u, n, d, v)
    def drums(s, pat, a=0, b=99):
        for i, t, *_ in s.bars(a, b):
            for n, v, times in pat:
                for u in times: s.put(9, t+u, n, .2, v)
    def midi(s, loops, keep):
        tr = []
        for c, (p, vol, pan, rev) in s.prog.items():
            if c not in keep: continue
            if c != 9: tr.append((0, 0, bytes([0xC0 | c, p])))
            for k, v in ((7, vol), (10, pan), (91, rev), (93, 20)): tr.append((0, 0, bytes([0xB0 | c, k, v])))
        for r in range(loops):
            for c, t, n, d, v in s.ev:
                if c not in keep or (c == 9 and s.real[9][0] and len(keep) > 1 and n in Real.HIT): continue
                a = max(0, round((t+r*s.len)*480)); tr.append((a, 2, bytes([0x90 | c, n, v]))); tr.append((a+max(20, round(d*480)), 1, bytes([0x80 | c, n, 0])))
        tr.sort(key=lambda q: (q[0], q[1])); out = b'\x00\xff\x51\x03'+round(60e6/s.bpm).to_bytes(3, 'big'); now = 0
        def var(n):
            r = [n & 127]; n >>= 7
            while n: r.insert(0, n & 127 | 128); n >>= 7
            return bytes(r)
        for t, _, m in tr: out += var(t-now)+m; now = t
        out += var(480*4)+b'\xff\x2f\x00'; return b'MThd'+struct.pack('>IHHH', 6, 0, 1, 480)+b'MTrk'+struct.pack('>I', len(out))+out

def title():
    s = Song(108, 3, 'D A/C# Bm7 F#m G D/F# Em7 A7 D A/C# Bm F#m7 G A D D G A F#m Bm Em A D D7 G Gm F#m B7 Em A7 D A7', '''
F#5/1 A5/1 D6/1
C#6/2 A5/1
B5/1 D6/.5 C#6/.5 B5/1
A5/3
G5/1 B5/1 A5/.5 G5/.5
F#5/2 D5/1
E5/1 F#5/.5 G5/.5 B5/1
A5/3
F#5/1 A5/1 D6/1
E6/2 C#6/1
D6/1 C#6/.5 B5/.5 F#5/1
A5/3
B5/1 D6/1 G5/1
A5/1 C#6/1 E6/1
D6/3
r/1 A5/1 D6/1
B5/1.5 C#6/.5 D6/1
C#6/1 A5/2
A5/1.5 B5/.5 C#6/1
B5/1 F#5/2
G5/1 E5/1 G5/1
A5/1 G5/1 E5/1
F#5/2 A5/1
D6/3
D6/1.5 B5/.5 G5/1
D6/1 Bb5/1 G5/1
A5/2 C#6/1
D#6/1 C#6/.5 B5/.5 A5/1
G5/1 B5/1 E6/1
D6/.5 C#6/.5 B5/1 C#6/1
D6/3
r/3''')
    s.inst(0, 10, 112, 60, 80, 'vibes'); s.inst(1, 73, 92, 74, 75, 'recorder', .8); s.inst(2, 46, 88, 44, 70, 'harp'); s.inst(3, 48, 62, 84, 80); s.inst(4, 32, 88, 64, 30); s.inst(5, 45, 78, 90, 60); s.inst(9, 0, 60, 64, 50, 'drums')
    s.lead(0, 88); s.lead(1, 74, 0, 8, 32); s.arp(2, 58, 50, [0, 1, 2, 3, 2, 1], .5); s.hits(3, 46, 57, [0], 2.9, 8); s.bass(4, 70, 33, [(0, 'r')], 4, 32, 2.4); s.hits(5, 54, 62, [1, 2], .3, 16)
    s.drums([(81, 40, [0]), (70, 26, [1, 2])], 16); return s

def day(layer=0):
    s = Song(124, 4, 'F C/E Dm7 Am7 Bb F/A Gm7 C7 F C/E Dm7 Am7 Bb C F C7 Bb C/Bb Am7 Dm7 Gm7 C7 F F7 Bb Bbm6 Am7 D7 Gm7 C7 F C7', '''
C5/.5 F5/.5 A5/.5 C6/1 A5/.5 C6/1
G5/1.5 A5/.5 G5/1 E5/1
F5/.5 A5/.5 D6/1 C6/.5 A5/.5 F5/1
E5/1 C5/.5 E5/.5 G5/2
Bb5/.5 A5/.5 Bb5/.5 D6/1 C6/.5 Bb5/1
A5/1 F5/.5 A5/.5 C6/2
Bb5/.5 A5/.5 G5/1 D5/.5 E5/.5 F5/1
G5/2 r/.5 C5/.5 D5/.5 E5/.5
C5/.5 F5/.5 A5/.5 C6/1 A5/.5 C6/1
G5/1.5 C6/.5 Bb5/.5 G5/.5 E5/1
F5/.5 A5/.5 D6/1 E6/.5 F6/.5 D6/1
C6/1.5 A5/.5 E5/2
D6/.5 C6/.5 Bb5/.5 F5/1 G5/.5 Bb5/1
C6/.5 Bb5/.5 G5/.5 E5/1 F5/.5 G5/1
F5/1 A5/.5 C6/.5 F6/2
r/2 C6/.5 r/.5 C6/1
D6/1.5 C6/.5 D6/.5 F6/1 D6/.5
E6/1.5 D6/.5 C6/2
C6/.5 A5/.5 E5/1 A5/.5 C6/.5 E6/1
D6/1.5 A5/.5 F5/2
G5/.5 A5/.5 Bb5/1 D6/.5 Bb5/.5 G5/1
C6/1 Bb5/.5 A5/.5 G5/1 E5/1
F5/1 A5/.5 C6/1 A5/.5 F5/1
Eb6/1 D6/.5 C6/.5 A5/2
D6/1.5 C6/.5 D6/.5 F6/1 D6/.5
Db6/1.5 Bb5/.5 G5/2
A5/.5 C6/.5 E6/1 D6/.5 C6/.5 A5/1
F#5/1 A5/.5 C6/.5 D6/2
Bb5/.5 A5/.5 G5/.5 Bb5/1 D6/.5 F6/1
E6/.5 D6/.5 C6/.5 Bb5/1 G5/.5 E5/1
F5/.5 A5/.5 C6/.5 F6/2.5
r/1 C5/.5 D5/.5 E5/.5 G5/.5 r/1''', .06)
    if layer == 1:                                             # 행복 1층: 종, 손뼉, 휘파람
        s.inst(0, 9, 84, 84, 65, 'glock'); s.inst(1, 78, 74, 40, 70); s.inst(2, 13, 78, 96, 40, 'marimba'); s.inst(9, 0, 88, 64, 35, 'drums')
        s.lead(0, 66, 12, 0, 99, .5); s.lead(1, 58, 12, 16, 32); s.arp(2, 62, 65, [0, 2, 3, 1, 2, 4, 3, 2], .5, d=.2); s.drums([(39, 62, [1, 3]), (54, 48, [.5, 1.5, 2.5, 3.5])]); return s
    if layer == 2:                                             # 행복 2층: 현악, 금관, 큰 북
        s.inst(0, 48, 92, 50, 75); s.inst(1, 61, 72, 84, 60); s.inst(2, 52, 60, 64, 80); s.inst(3, 11, 72, 30, 60); s.inst(9, 0, 96, 64, 40)
        s.hits(0, 66, 57, [0], 3.9); s.lead(3, 62, 0); s.hits(1, 60, 53, [0, 1.5, 3], .4); s.hits(2, 48, 65, [0], 3.8); s.drums([(36, 74, [0, 1.5, 2]), (38, 52, [1, 3]), (49, 40, [0])]); return s
    s.inst(0, 79, 100, 62, 55, 'ocarina', 1.1); s.inst(1, 9, 74, 80, 60, 'glock'); s.inst(2, 25, 82, 40, 35, 'uke', 1.15); s.inst(3, 45, 84, 90, 45); s.inst(4, 32, 100, 64, 15); s.inst(5, 48, 52, 70, 70); s.inst(6, 12, 78, 34, 45, 'marimba'); s.inst(9, 0, 92, 64, 30, 'drums')
    s.lead(0, 88); s.lead(1, 62, 12, 8, 16); s.lead(6, 70, 0, 16, 32, .5); s.hits(2, 60, 53, [0, 1.5, 2.5, 3], .5, strum=.02); s.arp(3, 62, 60, [None, 0, None, 2, None, 1, None, 2], .5, d=.25)
    s.arp(6, 50, 60, [0, 2, 1, 3, 2, 1, 2, 1], .5, 0, 16, .3); s.hits(5, 44, 57, [0], 3.9, 16); s.bass(4, 86, 29, [(0, 'r'), (1.5, 'r'), (2, '5'), (3, 'o'), (3.5, 'n')], d=.45)
    s.drums([(36, 78, [0, 2]), (37, 52, [1, 3]), (70, 42, [0, .5, 1, 1.5, 2, 2.5, 3, 3.5])]); s.drums([(54, 46, [1, 3]), (76, 40, [1.5, 3.5])], 16); s.drums([(49, 46, [0])], 16, 17); s.drums([(38, 52, [3, 3.25, 3.5, 3.75])], 15, 16); return s

def night():
    s = Song(80, 4, 'EbM7 Cm9 AbM7 Bbs7 Gm7 Cm7 Fm7 Bb7 EbM7 G7 Cm7 Eb7 AbM7 Abm6 EbM7 Bb7', '''
r/.5 G4/.5 Bb4/.5 D5/.5 F5/2
Eb5/1.5 D5/.5 G4/2
r/.5 C5/.5 Eb5/.5 G5/.5 F5/1 Eb5/1
F5/3 r/1
D5/1 F5/.5 Bb5/.5 G5/.5 F5/.5 D5/1
Eb5/2 G5/1 C5/1
Ab4/1 C5/.5 Eb5/.5 G5/1 F5/1
D5/1 F5/1 Ab5/1 F5/1
G5/3 Bb5/1
B4/1 D5/1 F5/1 G5/1
Eb5/2 D5/.5 C5/.5 G4/1
Db5/1.5 Eb5/.5 G5/2
C5/1 Eb5/1 G5/1 Bb5/1
B5/1.5 Ab5/.5 F5/2
G5/1.5 F5/.5 Eb5/2
r/2 D5/.5 F5/.5 Ab5/1''')
    s.inst(0, 0, 100, 60, 75, 'piano'); s.inst(1, 24, 92, 40, 60, 'harp', .9); s.inst(2, 89, 46, 80, 90); s.inst(3, 32, 88, 64, 30); s.inst(4, 11, 66, 90, 85, 'vibes'); s.inst(9, 40, 58, 64, 60)
    s.lead(0, 66, legato=1.15); s.lead(4, 48, 12, 8, 16, 1.3); s.arp(1, 56, 51, [0, 2, 1, 3, 2, 3, 1, 2], .5); s.hits(2, 48, 58, [0], 3.9); s.bass(3, 66, 31, [(0, 'r'), (2.5, '5')], d=1.6)
    s.drums([(42, 26, [0, 1, 2, 3]), (37, 30, [2])], 4); return s

def rain():
    s = Song(104, 4, 'Dm7 G7 CM7 A7 Dm7 G7 Em7 A7 Dm7 G7 CM7 Am7 D7 D7 Dm7 G7 FM7 Fm6 Em7 A7 Dm7 G7 C6 A7', '''
r/.5 A4/.5 C5/.5 E5/.5 F5/1 D5/1
B4/1.5 D5/.5 F5/2
E5/.5 G5/.5 B5/1 G5/1 E5/1
C#5/2 E5/1 G5/1
F5/1.5 E5/.5 D5/.5 C5/.5 A4/1
B4/1 D5/.5 F5/.5 A5/2
G5/3 E5/1
C#5/.5 E5/.5 G5/.5 Bb5/.5 A5/2
r/.5 A4/.5 C5/.5 E5/.5 F5/1 A5/1
G5/1.5 F5/.5 D5/2
E5/1 G5/.5 C6/.5 B5/2
A5/1 G5/.5 E5/.5 C5/2
F#5/1.5 E5/.5 F#5/1 A5/1
C6/1 B5/.5 A5/.5 F#5/2
F5/1 A5/1 C6/1 A5/1
G5/.5 F5/.5 D5/.5 B4/.5 r/2
A5/1.5 C6/.5 E6/2
D6/1 C6/.5 Ab5/.5 F5/2
G5/1 B5/1 D6/1 B5/1
C#6/.5 B5/.5 A5/1 G5/2
F5/.5 A5/.5 C6/1 A5/.5 F5/.5 D5/1
B4/1 D5/1 G5/.5 F5/.5 D5/1
E5/1 G5/.5 A5/.5 G5/2
r/1 E5/.5 G5/.5 C#5/1 r/1''', .15)
    s.inst(0, 71, 90, 58, 60); s.inst(1, 0, 78, 44, 50, 'piano'); s.inst(2, 32, 104, 64, 20); s.inst(3, 11, 78, 86, 65, 'vibes'); s.inst(9, 40, 74, 64, 40)
    s.lead(0, 74, 0, 0, 16); s.lead(3, 74, 0, 16, 24, 1.1); s.hits(1, 50, 53, [.5, 2.5], .4); s.hits(1, 44, 53, [3.5], .3, 8); s.bass(2, 82, 28, [(0, 'r'), (1, '3'), (2, '5'), (3, 'n')], d=.9)
    s.drums([(51, 44, [0, 1, 1.5, 2, 3, 3.5]), (44, 40, [1, 3]), (38, 26, [1, 3])]); return s

def rose(layer=0):
    """먹골의 낮: 장미길 왈츠"""
    s = Song(148, 3, 'G D/F# Em G/D C G/B Am7 D7 G D/F# Em G/D C Cm G D7 Em Bm C G/B Am7 D7 GM7 E7 Am7 Cm G Em A7 D7 G D7', '''
D5/1 G5/1 B5/1
A5/2 F#5/1
G5/1 B5/1 E6/1
D6/3
E6/1 D6/.5 C6/.5 G5/1
D6/1 B5/2
C6/1 B5/.5 A5/.5 E5/1
A5/2 r/1
D5/1 G5/1 B5/1
D6/2 A5/1
B5/1 E6/1 G6/1
D6/3
E6/1.5 D6/.5 C6/1
Eb6/1 C6/1 G5/1
B5/1 D6/1 B5/1
A5/2 D5/1
G5/1.5 F#5/.5 G5/1
B5/2 F#5/1
E5/1 G5/1 C6/1
B5/3
A5/1 C6/1 E6/1
D6/1 C6/1 A5/1
B5/2 D6/1
G#5/2 B5/1
C6/1.5 B5/.5 A5/1
G5/1 C6/1 Eb6/1
D6/2 B5/1
G5/3
C#6/1 B5/.5 A5/.5 G5/1
F#5/1 A5/1 C6/1
G5/3
r/1 D5/1 F#5/1''')
    if layer:
        s.inst(0, 48, 96, 50, 80); s.inst(1, 9, 78, 84, 70, 'glock'); s.inst(2, 40, 74, 40, 70); s.inst(9, 0, 80, 64, 40, 'drums')
        s.hits(0, 62, 57, [0], 2.9); s.lead(1, 58, 12, 0, 99, .5); s.lead(2, 60, 0, 16, 32); s.drums([(39, 46, [1, 2]), (54, 40, [0])]); return s
    s.inst(0, 22, 92, 58, 60, 'harmonica', 1.0); s.inst(1, 46, 84, 88, 70, 'harp'); s.inst(2, 25, 84, 40, 40, 'uke'); s.inst(3, 48, 56, 64, 80); s.inst(4, 32, 96, 64, 25); s.inst(5, 73, 74, 74, 60, 'recorder', .8); s.inst(9, 0, 70, 64, 40, 'drums')
    s.lead(0, 84, -12, 0, 16); s.lead(5, 76, 0, 16, 32); s.lead(0, 60, -12, 24, 32); s.hits(2, 56, 55, [1, 2], .8, strum=.03); s.arp(1, 52, 55, [0, 1, 2, 3, 4, 3], .5, 8, 32); s.hits(3, 44, 57, [0], 2.9, 16); s.bass(4, 80, 31, [(0, 'r')], d=1.6); s.bass(4, 58, 31, [(2, '5')], 16, 32, .8)
    s.drums([(36, 50, [0]), (70, 34, [1, 2])]); s.drums([(81, 40, [0])], 16); return s

def metro():
    """지하철역 안: 느긋한 보사노바"""
    s = Song(112, 4, 'CM7 Am7 Dm7 G7 Em7 A7 Dm7 G7 FM7 Fm6 Em7 Am7 Dm7 G7 C6 G7', '''
r/.5 G4/.5 B4/.5 E5/1 D5/.5 B4/1
C5/1.5 A4/.5 E5/2
F5/.5 E5/.5 D5/1 A4/1 C5/1
B4/1.5 D5/.5 F5/2
G5/.5 F#5/.5 G5/1 E5/1 B4/1
C#5/1.5 E5/.5 G5/2
F5/.5 A5/1 F5/.5 D5/1 A4/1
B4/1 D5/1 G5/2
A5/1.5 G5/.5 E5/1 C5/1
Ab5/1.5 F5/.5 D5/2
G5/1 B5/.5 G5/.5 E5/2
C5/.5 E5/.5 A5/1 G5/1 E5/1
F5/1 D5/.5 F5/.5 A5/1 F5/1
G5/.5 F5/.5 D5/1 B4/2
C5/.5 E5/.5 G5/1 A5/1 G5/1
r/2 B4/.5 D5/.5 F5/1''')
    s.inst(0, 11, 96, 58, 80, 'vibes'); s.inst(1, 24, 88, 42, 50); s.inst(2, 32, 100, 64, 25); s.inst(3, 0, 60, 88, 60, 'piano', .8); s.inst(9, 0, 76, 64, 35, 'drums')
    s.lead(0, 78, legato=1.3); s.hits(1, 54, 52, [0, 1.5, 2.5], .5, strum=.01); s.bass(2, 80, 28, [(0, 'r'), (1.5, '5'), (2, '5'), (3.5, 'r')], d=.6); s.arp(3, 40, 67, [None, None, 2, None, None, 1, None, 3], .5, 8, 16, .4); s.drums([(70, 40, [0, .5, 1, 1.5, 2, 2.5, 3, 3.5]), (37, 40, [0, 1.5, 3]), (36, 48, [0, 2])]); return s

def shop():
    s = Song(138, 4, 'G G C D7 G Em Am D7 G B7 Em A7 C Cm G D7', '''
D5/.5 G5/.5 r/.5 G5/.5 B5/.5 A5/.5 G5/1
B5/.5 r/.5 B5/.5 A5/.5 G5/.5 r/.5 D5/1
E5/.5 G5/.5 C6/1 B5/.5 A5/.5 G5/1
F#5/.5 r/.5 F#5/.5 G5/.5 A5/2
D5/.5 G5/.5 r/.5 G5/.5 B5/.5 D6/.5 B5/1
E6/.5 D#6/.5 E6/.5 B5/.5 G5/1 E5/1
C6/.5 B5/.5 A5/.5 r/.5 E5/.5 r/.5 A5/1
F#5/.5 A5/.5 C6/.5 A5/.5 D6/2
B5/1 G5/.5 D5/.5 G5/1 B5/1
D#6/.5 r/.5 B5/.5 A5/.5 F#5/2
G5/.5 B5/.5 E6/1 D6/.5 B5/.5 G5/1
C#6/.5 A5/.5 G5/.5 E5/.5 C#5/2
E5/.5 G5/.5 C6/.5 E6/.5 D6/.5 C6/.5 A5/1
Eb6/1 C6/.5 G5/.5 Eb5/2
D5/.5 G5/.5 B5/.5 D6/.5 G6/1 r/1
F#5/.5 A5/.5 D6/.5 C6/.5 A5/.5 F#5/.5 D5/1''')
    s.inst(0, 71, 92, 58, 40); s.inst(1, 13, 80, 84, 45, 'marimba'); s.inst(2, 45, 92, 44, 40); s.inst(3, 58, 78, 64, 25); s.inst(4, 75, 82, 72, 50); s.inst(9, 0, 74, 64, 25, 'drums')
    s.lead(0, 82, 0, 0, 8, .6); s.lead(4, 80, 0, 8, 16, .7); s.lead(1, 66, 12, 0, 16, .3); s.hits(2, 64, 57, [1, 3], .25); s.bass(3, 74, 31, [(0, 'r'), (2, '5')], d=.4); s.drums([(76, 50, [1, 3]), (77, 44, [1.5]), (70, 34, [0, .5, 1, 1.5, 2, 2.5, 3, 3.5])]); return s

def finish():
    s = Song(144, 4, 'C G/B Am Em F C/E Dm7 G7 C C', '''
G5/.5 G5/.25 G5/.25 C6/1 E6/1 G6/1
D6/1.5 E6/.5 D6/2
C6/.5 D6/.5 E6/1 A5/1 C6/1
B5/1 G5/3
A5/.5 B5/.5 C6/1 F6/1 E6/1
E6/1 C6/1 G5/2
A5/.5 C6/.5 F6/.5 E6/.5 D6/2
B5/.5 D6/.5 G6/1 F6/1 D6/1
C6/1 r/.5 G5/.5 C6/1 r/1
C6/3 r/1''')
    s.inst(0, 56, 88, 58, 55); s.inst(1, 9, 86, 80, 65, 'glock'); s.inst(2, 48, 84, 44, 70); s.inst(3, 61, 70, 86, 55); s.inst(4, 32, 100, 64, 20); s.inst(9, 0, 100, 64, 45)
    s.lead(0, 88, -12); s.lead(1, 80, 0); s.hits(2, 70, 57, [0], 3.8); s.hits(3, 66, 53, [0, 1.5, 3], .5, 0, 9); s.bass(4, 90, 29, [(0, 'r'), (1.5, 'r'), (2, '5'), (3, 'o')], 0, 9, .5)
    s.drums([(36, 86, [0, 1.5, 2]), (38, 70, [1, 3]), (54, 52, [.5, 1.5, 2.5, 3.5])], 0, 8); s.drums([(49, 84, [0])], 0, 1); s.drums([(49, 84, [0]), (36, 90, [0, 2])], 8, 10); return s

def synth(s, loops, keep, n):
    if not keep: return np.zeros((n, 2), np.float32)
    with tempfile.TemporaryDirectory() as d:
        open(d+'/a.mid', 'wb').write(s.midi(loops, keep))
        subprocess.run(['fluidsynth', '-ni', '-g', '.5', '-r', str(SR), '-o', 'synth.reverb.room-size=.4', '-o', 'synth.cpu-cores=2', '-F', d+'/a.wav', SF, d+'/a.mid'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(d+'/a.wav') as w: a = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2).astype(np.float32)/32768
    a = a[:n]; return np.pad(a, ((0, n-len(a)), (0, 0)))
def bake(name, s, loop=True, loud=.11):
    beat = 60/s.bpm; loops = 2 if loop else 1; n = round(s.len*beat*SR); full = n*loops+SR*3; real = {c: r for c, r in s.real.items() if r[0]}
    a = synth(s, loops, {c for c in s.prog if c not in real or c == 9}, full)
    for c, (kind, gain) in real.items():                       # 녹음 악기는 같은 줄을 합성한 크기에 맞춰 얹는다
        box = Real.get(kind); x = np.zeros((full, 2), np.float32); hit = 0
        for r in range(loops):
            for cc, t, m, d, v in s.ev:
                if cc == c: hit += box.play(x, max(0, (t+r*s.len)*beat), m, d*beat, v)
        if not hit: continue
        ref = synth(s, loops, {c}, full); lv = np.sqrt((ref**2).mean())/max(1e-6, np.sqrt((x**2).mean())); p = s.prog[c][2]/127; x *= lv*gain; x[:, 0] *= min(1, 2*(1-p))**.5; x[:, 1] *= min(1, 2*p)**.5; a += x+hall(x, .05+s.prog[c][3]/127*.42, seed=c+3)-x
    a = hall(a, .06)
    if loop: a = a[n:2*n]                                      # 둘째 바퀴를 잘라 앞 바퀴의 울림이 자연스럽게 이어지게
    else: a = a[:n+SR]; a[-SR:] *= np.linspace(1, 0, SR)[:, None]
    F = np.fft.rfft(a, axis=0); f = np.fft.rfftfreq(len(a), 1/SR)[:, None]; a = np.fft.irfft(F*(f/(f+28))*(1+.28*(f/(f+5200))), len(a), axis=0)      # 아주 낮은 웅웅거림을 덜고 위를 살짝 연다
    a *= loud/np.sqrt((a**2).mean()); a = np.tanh(a*1.1)/1.1; peak = abs(a).max(); os.makedirs(OUT, exist_ok=True); o = f'{OUT}/bgm_{name}.ogg'
    with tempfile.TemporaryDirectory() as d:
        soundfile.write(d+'/b.wav', np.clip(a, -.99, .99), SR, subtype='PCM_16'); subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', d+'/b.wav', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '2.2', o], check=True)
    # 강박에서 멜로디가 화음과 부딪히는 비율
    clash = [1 for t, m, dd in s.mel if t % 1 == 0 and dd >= 1 and min((m-q) % 12 for q in s.ch[int(t//s.beats)][1]) == 1]
    print(f'{name:7} {len(a)/SR:5.1f}s {os.path.getsize(o)//1024:4}KB peak {peak:.2f} seam {abs(a[0]-a[-1]).max():.3f} clash {len(clash)}', {k: r.off for k, r in Real.cache.items() if k != 'drums'}, flush=True)
if __name__ == '__main__':
    pick = sys.argv[1:]
    for f in (title, day, rose, night, rain, shop, metro, finish):
        if not pick or f.__name__ in pick: bake(f.__name__, f(), f is not finish)
    if not pick or 'day' in pick: bake('day1', day(1), loud=.05); bake('day2', day(2), loud=.065)
    if not pick or 'rose' in pick: bake('rose1', rose(1), loud=.06)
