#!/usr/bin/env python3
"""1.1 음악 굽기: python tools/music.py
필요한 것: fluidsynth, ffmpeg(libvorbis), FluidR3_GM.sf2(MIT, Frank Wen). numpy.
여섯 곡 모두 이 게임을 위해 새로 쓴 멜로디다. 악보를 고치고 다시 실행하면 game/sound/bgm_*.ogg가 바뀐다.
음표는 '이름/박자', r은 쉼표. 한 줄이 한 마디이고 박자 합이 맞지 않으면 멈춘다."""
import subprocess, struct, os, random, tempfile, wave, sys
import numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'sound')
SF = os.environ.get('SF2', '/usr/share/sounds/sf2/FluidR3_GM.sf2')
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)
QUAL = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'M7': (0, 4, 7, 11), 'm6': (0, 3, 7, 9), '6': (0, 4, 7, 9), 'm9': (0, 3, 10, 14), 's7': (0, 5, 7, 10)}
def note(s):
    a = 1 + (len(s) > 2 and s[1] in '#b'); return STEP[s[0]] + (1 if s[1:a] == '#' else -1 if s[1:a] == 'b' else 0) + 12*(int(s[a:])+1)
def chord(s):
    s, _, bass = s.partition('/'); a = 1 + (len(s) > 1 and s[1] in '#b'); root = note(s[:a]+'0') % 12
    return root, [root+q for q in QUAL[s[a:]]], note((bass or s[:a])+'0') % 12

class Song:
    def __init__(s, bpm, beats, chords, melody, swing=0.0):
        s.bpm, s.beats, s.swing = bpm, beats, swing; s.ch = [chord(c) for c in chords.split()]; s.ev = []; s.prog = {}; s.len = len(s.ch)*beats; s.mel = []; s.rng = random.Random(bpm)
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
    def inst(s, c, p, vol, pan=64, rev=50): s.prog[c] = (p, vol, pan, rev)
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
    def midi(s, loops):
        tr = []
        for c, (p, vol, pan, rev) in s.prog.items():
            if c != 9: tr.append((0, 0, bytes([0xC0 | c, p])))
            for k, v in ((7, vol), (10, pan), (91, rev), (93, 20)): tr.append((0, 0, bytes([0xB0 | c, k, v])))
        for r in range(loops):
            for c, t, n, d, v in s.ev:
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
    s.inst(0, 10, 112, 60, 80); s.inst(1, 73, 92, 74, 75); s.inst(2, 46, 88, 44, 70); s.inst(3, 48, 62, 84, 80); s.inst(4, 32, 88, 64, 30); s.inst(5, 45, 78, 90, 60); s.inst(9, 0, 60, 64, 50)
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
        s.inst(0, 9, 84, 84, 65); s.inst(1, 78, 74, 40, 70); s.inst(2, 13, 78, 96, 40); s.inst(9, 0, 88, 64, 35)
        s.lead(0, 66, 12, 0, 99, .5); s.lead(1, 58, 12, 16, 32); s.arp(2, 62, 65, [0, 2, 3, 1, 2, 4, 3, 2], .5, d=.2); s.drums([(39, 62, [1, 3]), (54, 48, [.5, 1.5, 2.5, 3.5])]); return s
    if layer == 2:                                             # 행복 2층: 현악, 금관, 큰 북
        s.inst(0, 48, 92, 50, 75); s.inst(1, 61, 72, 84, 60); s.inst(2, 52, 60, 64, 80); s.inst(3, 11, 72, 30, 60); s.inst(9, 0, 96, 64, 40)
        s.hits(0, 66, 57, [0], 3.9); s.lead(3, 62, 0); s.hits(1, 60, 53, [0, 1.5, 3], .4); s.hits(2, 48, 65, [0], 3.8); s.drums([(36, 74, [0, 1.5, 2]), (38, 52, [1, 3]), (49, 40, [0])]); return s
    s.inst(0, 79, 100, 62, 55); s.inst(1, 9, 74, 80, 60); s.inst(2, 25, 82, 40, 35); s.inst(3, 45, 84, 90, 45); s.inst(4, 32, 100, 64, 15); s.inst(5, 48, 52, 70, 70); s.inst(6, 12, 78, 34, 45); s.inst(9, 0, 92, 64, 30)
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
    s.inst(0, 0, 100, 60, 75); s.inst(1, 24, 92, 40, 60); s.inst(2, 89, 46, 80, 90); s.inst(3, 32, 88, 64, 30); s.inst(4, 11, 66, 90, 85); s.inst(9, 40, 58, 64, 60)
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
    s.inst(0, 71, 90, 58, 60); s.inst(1, 0, 78, 44, 50); s.inst(2, 32, 104, 64, 20); s.inst(3, 11, 78, 86, 65); s.inst(9, 40, 74, 64, 40)
    s.lead(0, 74, 0, 0, 16); s.lead(3, 74, 0, 16, 24, 1.1); s.hits(1, 50, 53, [.5, 2.5], .4); s.hits(1, 44, 53, [3.5], .3, 8); s.bass(2, 82, 28, [(0, 'r'), (1, '3'), (2, '5'), (3, 'n')], d=.9)
    s.drums([(51, 44, [0, 1, 1.5, 2, 3, 3.5]), (44, 40, [1, 3]), (38, 26, [1, 3])]); return s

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
    s.inst(0, 71, 92, 58, 40); s.inst(1, 13, 80, 84, 45); s.inst(2, 45, 92, 44, 40); s.inst(3, 58, 78, 64, 25); s.inst(4, 75, 82, 72, 50); s.inst(9, 0, 74, 64, 25)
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
    s.inst(0, 56, 88, 58, 55); s.inst(1, 9, 86, 80, 65); s.inst(2, 48, 84, 44, 70); s.inst(3, 61, 70, 86, 55); s.inst(4, 32, 100, 64, 20); s.inst(9, 0, 100, 64, 45)
    s.lead(0, 88, -12); s.lead(1, 80, 0); s.hits(2, 70, 57, [0], 3.8); s.hits(3, 66, 53, [0, 1.5, 3], .5, 0, 9); s.bass(4, 90, 29, [(0, 'r'), (1.5, 'r'), (2, '5'), (3, 'o')], 0, 9, .5)
    s.drums([(36, 86, [0, 1.5, 2]), (38, 70, [1, 3]), (54, 52, [.5, 1.5, 2.5, 3.5])], 0, 8); s.drums([(49, 84, [0])], 0, 1); s.drums([(49, 84, [0]), (36, 90, [0, 2])], 8, 10); return s

def bake(name, s, loop=True, loud=.11):
    with tempfile.TemporaryDirectory() as d:
        open(d+'/a.mid', 'wb').write(s.midi(2 if loop else 1))
        subprocess.run(['fluidsynth', '-ni', '-g', '.5', '-r', '44100', '-o', 'synth.reverb.room-size=.5', '-F', d+'/a.wav', SF, d+'/a.mid'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(d+'/a.wav') as w: a = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2).astype(np.float32)/32768
        n = round(s.len*60/s.bpm*44100)
        if loop: a = a[n:2*n]                                  # 둘째 바퀴를 잘라 앞 바퀴의 울림이 자연스럽게 이어지게
        else: a = a[:n+44100]; a[-44100:] *= np.linspace(1, 0, 44100)[:, None]
        a *= loud/np.sqrt((a**2).mean()); a = np.tanh(a*1.1)/1.1; peak = abs(a).max()
        with wave.open(d+'/b.wav', 'wb') as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes((np.clip(a, -.99, .99)*32767).astype('<i2').tobytes())
        os.makedirs(OUT, exist_ok=True); f = f'{OUT}/bgm_{name}.ogg'; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', d+'/b.wav', '-ar', '32000', '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', '1.5', f], check=True)
        # 강박에서 멜로디가 화음과 부딪히는 비율
        clash = [1 for t, m, dd in s.mel if t % 1 == 0 and dd >= 1 and min((m-q) % 12 for q in s.ch[int(t//s.beats)][1]) == 1]
        print(f'{name:7} {len(a)/44100:5.1f}s {os.path.getsize(f)//1024:4}KB peak {peak:.2f} seam {abs(a[0]-a[-1]).max():.3f} clash {len(clash)}')
if __name__ == '__main__':
    for f in (title, day, night, rain, shop, finish):
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: bake(f.__name__, f(), f is not finish)
    if len(sys.argv) < 2 or 'day' in sys.argv[1:]: bake('day1', day(1), loud=.05); bake('day2', day(2), loud=.065)
