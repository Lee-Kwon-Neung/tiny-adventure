#!/usr/bin/env python3
"""0.7 인물 굽기: python tools/cast.py  (Pillow, numpy 필요)
사자, 토끼, 주민을 코드로 그려 game/toon/cast.png(72×84 칸)와 bust.png(대화 컷인)에 저장한다.
같은 얼굴 함수를 배율만 바꿔 쓰므로 표정을 한 번 고치면 거리와 컷인이 함께 바뀐다.
화풍: 바깥선 두 도트, 안쪽 선 한 도트, 음영 없는 바랜 색, 큰 머리와 짧은 팔다리. 모두 자체 디자인이다."""
from PIL import Image, ImageDraw
import numpy as np, os, math
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'toon')
INK = (62, 40, 48); SS = 6
CW, CH, SOLE, MID = 72, 84, 80, 36
BASE, LAUGH, SHOCK, POUT, SWEAT, SLEEPY, SPARK, EAT, BLINK = range(9)
def rgb(h): return h if isinstance(h, tuple) else tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

class Cel:
    """좌표는 72×84 기준. s배로 키우고 (ox, oy)만큼 옮겨 그린다."""
    def __init__(c, w, h, s=1.0, ox=0, oy=0):
        c.w, c.h, c.s, c.ox, c.oy = w, h, s, ox, oy; c.a = np.zeros((h, w, 4), np.uint8); c.lw = max(1, round(s*.9))
        c.sx = c.sy = 1.0; c.px, c.py = MID, SOLE; c.em = np.zeros((h, w), bool); c.late = []
    def sq(c, x, y): return c.px+(x-c.px)*c.sx, c.py+(y-c.py)*c.sy      # 발바닥을 기준으로 늘이고 누르기
    def pt(c, x, y): x, y = c.sq(x, y); return ((x*c.s+c.ox)*SS, (y*c.s+c.oy)*SS)
    def mask(c, *shapes):
        im = Image.new('L', (c.w*SS, c.h*SS)); d = ImageDraw.Draw(im); k = c.s*SS; kx, ky = k*c.sx, k*c.sy
        for q in shapes:
            t, v = q[0], q[1:]
            if t == 'E': x, y = c.pt(v[0], v[1]); d.ellipse([x-v[2]*kx, y-v[3]*ky, x+v[2]*kx-1, y+v[3]*ky-1], fill=255)
            if t == 'R': x, y = c.pt(v[0], v[1]); d.rounded_rectangle([x, y, x+v[2]*kx-1, y+v[3]*ky-1], v[4]*min(kx, ky), fill=255)
            if t == 'P': d.polygon([c.pt(*p) for p in v], fill=255)
            if t == 'L':
                w = v[0]*k; p = [c.pt(*q) for q in v[1:]]; d.line(p, fill=255, width=int(w), joint='curve')
                for x, y in p: d.ellipse([x-w/2, y-w/2, x+w/2-1, y+w/2-1], fill=255)
        return np.asarray(im.resize((c.w, c.h), Image.BOX)) > 127
    def grow(c, m, n=1):
        for _ in range(n):
            o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; m = o
        return m
    def fill(c, m, col): c.a[m] = (*rgb(col), 255); c.em[m] = False
    def glow(c, m, col): c.fill(m, col); c.em |= m            # 밤에 스스로 빛나는 칸
    def lit(c, col, *shapes): m = c.shape(col, *shapes); c.em |= m; return m
    def wash(c, m, seed=0, size=26, amt=9):
        """수채 물감처럼 옅고 짙은 얼룩 두 단계"""
        rng = np.random.default_rng(seed); g = Image.fromarray((rng.random((c.h//size+3, c.w//size+3))*255).astype(np.uint8)).resize((c.w, c.h), Image.BICUBIC)
        n = np.asarray(g, np.int16); a = c.a[..., :3].astype(np.int16)
        a[m & (n > 158)] += amt; a[m & (n < 92)] -= amt; c.a[..., :3] = np.clip(a, 0, 255).astype(np.uint8)
    def wobble(c, seed=0, amp=1.3, size=30):
        """자로 그은 선을 손으로 그은 것처럼 살짝 흔든다"""
        rng = np.random.default_rng(seed)
        def f(): return (np.asarray(Image.fromarray(rng.random((c.h//size+3, c.w//size+3)).astype(np.float32)).resize((c.w, c.h), Image.BICUBIC))-.5)*2*amp
        y, x = np.mgrid[0:c.h, 0:c.w]; yy = np.clip(np.rint(y+f()*(y < c.h-6)), 0, c.h-1).astype(int); xx = np.clip(np.rint(x+f()), 0, c.w-1).astype(int)
        c.a = c.a[yy, xx]; c.em = c.em[yy, xx]
    def image(c, thick=True):
        for f in c.late: f()                                  # 글씨는 선 흔들기 뒤에 찍어 또렷하게
        if thick: c.finish()
        a = c.a.copy(); a[c.em & (a[..., 3] > 0), 3] = 250; return Image.fromarray(a)
    def shape(c, col, *shapes, line=True):
        m = c.mask(*shapes)
        if line: c.fill(c.grow(m, c.lw) & ~m, INK)
        c.fill(m, col); return m
    def pen(c, pts, col=None, w=1):
        """안쪽 가는 선: 계단이 끊기지 않게 실제 해상도에서 긋는다"""
        im = Image.new('L', (c.w, c.h)); d = ImageDraw.Draw(im)
        col = INK if col is None else col; pts = [c.sq(x, y) for x, y in pts]; p = [((x*c.s+c.ox), (y*c.s+c.oy)) for x, y in pts]
        n = max(1, round(w*c.s*.9)); d.line([(round(x), round(y)) for x, y in p], fill=255, width=n, joint='curve')
        if n > 2:
            for x, y in p: d.ellipse([x-n/2, y-n/2, x+n/2-1, y+n/2-1], fill=255)
        c.fill(np.asarray(im) > 127, col)
    def arc(c, x, y, rx, ry, a, b, col=None, w=1):
        c.pen([(x+rx*math.cos(math.radians(a+(b-a)*i/12)), y+ry*math.sin(math.radians(a+(b-a)*i/12))) for i in range(13)], col, w)
    def finish(c):
        """전체 실루엣 바깥에 한 겹 더 둘러 바깥선을 굵게"""
        m = c.a[..., 3] > 0; c.fill(c.grow(m, c.lw) & ~m, INK); return c.a

def E(*v): return ('E', *v)
def R(x, y, w, h, r=0): return ('R', x, y, w, h, r)
def P(*v): return ('P', *v)
def L(*v): return ('L', *v)

def star(c, x, y, r, col):
    c.fill(c.mask(P(*[(x+(r if i % 2 == 0 else r*.42)*math.cos(i*math.pi/5-math.pi/2), y+(r if i % 2 == 0 else r*.42)*math.sin(i*math.pi/5-math.pi/2)) for i in range(10)])), col)
def drop(c, x, y, k=1):
    c.shape('bfe6f2', E(x, y, 2.4*k, 2.8*k), P((x-2*k, y-1*k), (x+.4*k, y-6*k), (x+2.2*k, y-1*k)))

def mouth(c, x, y, e, k=1.0):
    """k는 입 크기. 표정마다 모양이 확실히 다르게"""
    if e == BASE: c.arc(x, y-2*k, 4.5*k, 3.5*k, 25, 155)
    if e in (LAUGH, SPARK):
        g = 1.0 if e == LAUGH else .72
        m = c.mask(P(*[(x+7.5*k*g*math.cos(math.radians(a)), y-2.5*k+9*k*g*math.sin(math.radians(a))) for a in range(0, 181, 12)]))
        c.fill(c.grow(m, c.lw) & ~m, INK); c.fill(m, 'b8434a')
        c.fill(m & c.mask(E(x, y+6*k*g, 5*k*g, 3.6*k*g)), 'f29a92'); c.fill(m & c.mask(R(x-9*k, y-3*k, 18*k, 2.6*k*g)), 'fffaf0')
    if e == SHOCK: c.shape('b8434a', E(x, y+1.5*k, 3*k, 4.6*k))
    if e == POUT: c.arc(x, y+3*k, 4*k, 3.4*k, 205, 335)
    if e == SWEAT: c.pen([(x-6*k, y), (x-4*k, y-1.6*k), (x-1.5*k, y+1*k), (x+1*k, y-1.6*k), (x+3.5*k, y+1*k), (x+6*k, y-.8*k)])
    if e == SLEEPY: c.shape('b8434a', E(x+1*k, y+1*k, 2.2*k, 2.6*k))
    if e == EAT: c.arc(x, y-1.6*k, 2.4*k, 1.9*k, -90, 90); c.arc(x, y+2*k, 2.4*k, 1.9*k, -90, 90)

def cheeks(c, xs, y, e):
    for x in xs: c.fill(c.mask(E(x, y, 3.6 if e not in (POUT, EAT) else 4.4, 2.3 if e not in (POUT, EAT) else 3.2)), 'f2958a' if e != POUT else 'ea7a70')

MANE, FUR, FUR2 = 'dd7f3e', 'f7cd6b', 'fbe0a0'
def lion_head(c, x, y, view, e):
    """x, y는 머리 중심. view 0 앞, 1 옆(오른쪽), 2 뒤"""
    sx = -2 if view == 1 else 0
    c.shape(MANE, E(x+sx, y, 18, 16.5), *[E(x+sx+17*math.cos(i*math.tau/12-1.57), y+15.5*math.sin(i*math.tau/12-1.57), 6, 6) for i in range(12)])
    # 갈기 결은 짧은 선 몇 개만
    for a in ((-140, -115, -65, -40, 35, 145) if view != 2 else (-150, -120, -90, -60, -30, 20, 160)):
        q = math.radians(a); c.pen([(x+sx+15.5*math.cos(q), y+14*math.sin(q)), (x+sx+19*math.cos(q), y+17.5*math.sin(q))], 'a9562c')
    if view == 2:
        for d in (-1, 1): c.shape(MANE, E(x+d*14, y-13, 4.5, 4.5))
        c.arc(x, y+2, 8, 7, 200, 340, 'a9562c'); c.arc(x, y+8, 8, 6, 200, 340, 'a9562c'); return
    for d in ((-1, 1) if view == 0 else (-1,)):
        ex = x+sx+d*13.5; c.shape(FUR, E(ex, y-12.5, 4.8, 4.8)); c.fill(c.mask(E(ex, y-12, 2.4, 2.4)), 'e59a80')
    fx = x+(5 if view == 1 else 0)
    c.shape(FUR, R(fx-14.5, y-10, 29, 24, 11.5)); c.fill(c.mask(E(fx+(4 if view else 0), y+7, 8, 5.4)), FUR2)
    gx = fx+(4 if view else 0); gy = y-2.5
    if e == SHOCK: gy = y-11
    if e == SLEEPY: gy = y+1.5
    lens = [(gx-11.5, 10), (gx+1.5, 10)] if view == 0 else [(gx-6, 9.5), (gx+5.5, 7)]
    if e in (SHOCK, SLEEPY):
        for i, (lx, lw) in enumerate(lens):
            mx = lx+lw/2
            if e == SHOCK: c.shape('fffaf0', E(mx, y-1, 3.6, 4.4)); c.fill(c.mask(E(mx, y-1, 1.1, 1.3)), INK)
            else: c.arc(mx, y-5, 3, 1.6, 10, 170)
    if view == 1: c.pen([(gx-6, gy-1), (fx-14, gy-2)], INK, 1.2)
    c.pen([(lens[0][0]+lens[0][1]-1, gy-1.4), (lens[1][0]+1, gy-1.4)], INK, 1.4)
    for lx, lw in lens:
        c.fill(c.mask(R(lx, gy-3.4, lw, 7.4, 3)), (46, 36, 54))
        if e == SPARK: star(c, lx+lw/2, gy+.4, 3.4, 'ffe27a')
        else: c.pen([(lx+2.2, gy+.6), (lx+4.2, gy-1.6)], 'b9c7dd', 1.1)
    if e in (POUT, SWEAT, LAUGH):
        for i, (lx, lw) in enumerate(lens):
            q = (1 if i == 0 else -1)*{POUT: 1.8, SWEAT: -1.8, LAUGH: 0}[e]
            if e == LAUGH: c.arc(lx+lw/2, gy-4.4, 3.4, 2.2, 200, 340, INK, 1.2)
            else: c.pen([(lx+1, gy-6-q), (lx+lw-1, gy-6+q)], INK, 1.6)
    c.shape('8a4a3c', E(gx, y+4, 2.1, 1.4), line=False)
    cheeks(c, (fx-10.5, fx+10.5) if view == 0 else (fx-6,), y+6, e)
    mouth(c, gx, y+8.2, e, .8)
    if e == SWEAT: drop(c, fx-15, y-3, 1.1)

WHITE = 'fdf6ea'
def bunny_head(c, x, y, view, e, lag=0):
    droop = {POUT: 5, SWEAT: 3, SLEEPY: 6, SHOCK: -1.5}.get(e, 0)
    ears = ((-9, -1), (9, 1)) if view != 1 else ((-4, -1), (5, -1))
    for dx, d in ears:
        top = -30+abs(droop)*.4
        p = [(x+dx, y-11), (x+dx+d*(1+droop*.35)-(2 if view == 1 else 0), y-21), (x+dx+d*(1.5+droop*1.1)-((5+lag) if view == 1 else -d*lag*.5), y+top+(droop*.9 if droop > 0 else 0))]
        c.shape(WHITE, L(8.6, *p))
        if view != 2: c.fill(c.mask(L(3.6, *p)), 'f3a9a0')
    fx = x+(2 if view == 1 else 0)
    c.shape(WHITE, R(fx-19, y-13, 38, 28, 6.5))
    if view == 2: return
    k = fx+(5 if view else 0); ex = (k-9.5, k+9.5) if view == 0 else (k-5, k+8.5)
    for i, q in enumerate(ex):
        s = 1 if i == 0 else -1; yy = y-1
        if e == BASE: c.fill(c.mask(E(q, yy, 1.7, 2.5)), INK)
        if e == BLINK: c.arc(q, yy-.6, 2.6, 1.6, 10, 170, INK, 1.2)
        if e in (LAUGH, EAT): c.arc(q, yy+1.6, 3.4, 3.4, 200, 340, INK, 1.3)
        if e == SHOCK: c.shape('ffffff', E(q, yy-.5, 4, 5)); c.fill(c.mask(E(q, yy, 1.2, 1.4)), INK)
        if e == POUT: c.pen([(q-4, yy-1.6-s*1.2), (q+4, yy-1.6+s*1.2)], INK, 1.4); c.fill(c.mask(E(q+1, yy+.6, 1.5, 1.7)), INK)
        if e == SWEAT: c.fill(c.mask(E(q, yy+.4, 1.3, 1.5)), INK)
        if e == SLEEPY: c.arc(q, yy-.6, 3.2, 1.9, 10, 170, INK, 1.2)
        if e == SPARK:
            c.shape(INK, E(q, yy, 3.7, 4.5), line=False); c.fill(c.mask(E(q-1.1, yy-1.6, 1.5, 1.6)), 'ffffff'); c.fill(c.mask(E(q+1.4, yy+2, .9, .9)), 'ffffff')
        if e in (BASE, LAUGH, SHOCK, SWEAT, SPARK):
            lift = {BASE: 0, LAUGH: 1.4, SHOCK: 3, SWEAT: .8, SPARK: 1.6}[e]; q2 = s*1.3 if e == SWEAT else 0
            c.pen([(q-2.6, yy-6.2-lift+q2), (q+2.6, yy-6.2-lift-q2)], '9a736c')
    cheeks(c, (fx-14, fx+14) if view == 0 else (k-9,), y+5, e)
    c.shape('e8776f', E(k, y+3.4, 1.6, 1.1), line=False)
    if e in (BASE, BLINK):
        c.arc(k-2.3, y+4.6, 2.3, 2.2, 10, 170); c.arc(k+2.3, y+4.6, 2.3, 2.2, 10, 170); c.shape('ffffff', R(k-1.7, y+7.4, 3.6, 2.8, .5))
    else: mouth(c, k, y+7.4, e, .8)
    if e == SWEAT: drop(c, fx-19, y-4, 1.2)

def hand(c, x, y, skin, d=1):
    c.shape(skin, E(x, y, 3.3, 3.2)); c.pen([(x+d*.4, y+.6), (x+d*2, y+.9)])      # 엄지 하나로 손을 표시

def outfit(c, who, x, top, w, h, view, twist=0):
    x0 = x-w/2
    if who == 'lion':
        m = c.shape('fbf3e2', R(x0, top, w, h, 7)); 
        for yy in (top+3.2, top+8.4): c.fill(m & c.mask(R(x0-2, yy, w+4, 2.8)), 'd9584e')
        c.fill(m & c.mask(R(x0-2, top+h-8, w+4, 10)), '4c5f92'); c.pen([(x0+1, top+h-8), (x0+w-1, top+h-8)])
        if view == 0: c.pen([(x, top+h-5), (x, top+h-1)]); c.pen([(x-w*.28, top+13.4), (x-w*.36, top+14.8)], 'b9a99a')
    else:
        m = c.shape('6fb08c', R(x0, top, w, h, 7)); c.fill(m & c.mask(R(x0-2, top+8, w+4, 30)), 'dd6a66')
        if view != 1:
            for d in (-1, 1): c.fill(m & c.mask(R(x+d*6-1.6, top-1, 3.2, 10)), 'dd6a66')
        else: c.fill(m & c.mask(R(x-1.8, top-1, 3.6, 10)), 'dd6a66')
        if view == 0:
            for d in (-1, 1): c.fill(c.mask(E(x+d*6, top+9.4, 1.2, 1.2)), 'ffe08a')
            c.pen([(x-4, top+13), (x-4, top+17), (x+4, top+17), (x+4, top+13), (x-4, top+13)], 'a84a4c')

LOOK = {'lion': (FUR, 'd9584e', 'fbf3e2'), 'bunny': (WHITE, '6fb08c', 'd9584e')}
def hero(who, row, step, e=BASE, pose=None, c=None, tick=0):
    """row 0 앞, 1 옆, 2 뒤 / step 0~3 걷기, 4 눈 감고 서기 / pose blow·tie·yawn·hold"""
    c = c or Cel(CW, CH); skin, sleeve, shoe = LOOK[who]; x = MID
    sw = [1, 0, -1, 0, 0][step]; b = -1.4*abs(sw); head = lion_head if who == 'lion' else bunny_head
    hy = 30+b if who == 'lion' else 36+b; top = 47+b; hip = 66
    if pose == 'tie':                                          # 쪼그려 앉아 신발끈
        c.shape(shoe, R(x-13, SOLE-6, 11, 5.4, 2.4)); c.shape(shoe, R(x+2, SOLE-6, 13, 5.4, 2.4))
        outfit(c, who, x-2, 56, 25, 20, 1)
        c.shape(sleeve, L(6.4, (x+4, 61), (x+9, 66+tick))); hand(c, x+10, SOLE-10+tick*1.5, skin)
        c.pen([(x+8, SOLE-6), (x+5-tick*3, SOLE-11), (x+10, SOLE-7), (x+15+tick*3, SOLE-11)], 'fffaf0' if who != 'lion' else 'd9584e')
        head(c, x+2, hy+13, 1, BASE); return c.finish()
    if who == 'lion' and row != 2:                             # 꼬리
        t = -1 if row == 1 else 1; tx = x+t*21; s2 = sw*2
        c.shape(skin, L(2.6, (x+t*8, 68), (x+t*16, 70), (tx, 63+s2))); c.shape(MANE, E(tx+t, 60+s2, 4, 4.4))
    def leg(px, py, fx, fy, w=6.4, fw=10):
        c.shape(skin, L(w, (px, py), (fx, fy-4))); c.shape(shoe, R(fx-fw/2+(1.5 if row == 1 else 0), fy-5, fw, 5, 2.3))
    if row == 1:
        lean = 2                                              # 구부정하게 앞으로 기운 걸음
        def arm(d):
            a = -sw*9*d; c.shape(sleeve, L(6.6, (x, 53+b), (x+a*.45, 57+b))); c.shape(skin, L(4.6, (x+a*.6, 59+b), (x+a, 63+b-abs(sw)*2))); hand(c, x+a+(1 if a >= 0 else -1), 64+b-abs(sw)*2, skin)
        if sw: arm(-1)
        leg(x-1, hip, x-sw*8-1, SOLE-(2 if sw > 0 else 0)); 
        if sw: leg(x+1, hip, x+sw*8+1, SOLE-(2 if sw < 0 else 0))
        outfit(c, who, x, top, 22, 23, 1); 
        if sw: arm(1)
        else: c.shape(sleeve, L(6.6, (x-1, 54), (x, 58))); hand(c, x+.5, 63, skin)
        head(c, x+lean, hy+1, 1, e, *([sw] if who == 'bunny' else [])); return c.finish()
    for d in (-1, 1):
        up = 3 if d*sw > 0 else 0; leg(x+d*6, hip, x+d*6.5, SOLE-up)
    def arm(d, ex, ey, hx, hy2):
        c.shape(sleeve, L(6.8, (x+d*11, top+6), (x+d*ex, ey))); c.shape(skin, L(4.6, (x+d*ex, ey+1), (x+d*hx, hy2))); hand(c, x+d*hx, hy2, skin, -d)
    late = []
    if pose in ('blow', 'yawn', 'cheer', 'cross', 'gasp', 'hold'): late = [pose]
    else:
        for d in (-1, 1): arm(d, 15, 57+b-d*sw*2, 16.5+abs(sw), 63+b-d*sw*4)
    outfit(c, who, x, top, 25, 23, row)
    if who == 'bunny' and row == 2: c.shape(WHITE, E(x, 68, 4.6, 4.4))
    if who == 'lion' and row == 2: c.shape(skin, L(2.6, (x, 66), (x+2, 71))); c.shape(MANE, E(x+3, 74, 4, 4.4))
    if 'cheer' in late:
        for d in (-1, 1): arm(d, 18, 50, 25, 43)
    head(c, x, hy, row, e, *([sw] if who == 'bunny' else []))
    m_y = hy+9
    if 'cross' in late:
        for d in (-1, 1): c.shape(sleeve, L(6.6, (x+d*12, 56), (x+d*3, 61)))
        for d in (-1, 1): hand(c, x-d*6, 62-d, skin, d)
    if 'gasp' in late:
        for d in (-1, 1): c.shape(sleeve, L(6.6, (x+d*13, 56), (x+d*17, 52))); hand(c, x+d*15, 46, skin, -d)
    if 'hold' in late:
        arm(-1, 15, 57, 16.5, 63); c.shape(sleeve, L(6.8, (x+11, top+6), (x+17, 57))); hand(c, x+20, 53, skin)
    if 'blow' in late:                                        # 두 손으로 붕어빵, 호호
        for d in (-1, 1): c.shape(sleeve, L(6.4, (x+d*12, 56), (x+d*9, 60)))
        fy = 58-tick; c.shape('d98b3f', E(x, fy, 7, 4.4), P((x+5, fy), (x+11, fy-4), (x+11, fy+4))); c.fill(c.mask(E(x-1, fy-1.2, 4.4, 1.8)), 'efb163')
        c.fill(c.mask(E(x-4, fy-1, .9, .9)), INK); c.arc(x, fy, 2.4, 3, -70, 70, '9a5a2c'); 
        for d in (-1, 1): hand(c, x+d*7, fy+3, skin, -d)
    if 'yawn' in late:
        arm(-1, 15, 57, 16.5, 63); c.shape(sleeve, L(6.6, (x+12, 55), (x+13, 51))); hand(c, x+7, m_y+3-tick, skin, -1)
    return c.finish()

# ------------------------------------------------------------ 주민
SK = 'f4cfa8'
def face(c, x, y, eyes='dot', nose=True, m='smile'):
    if eyes == 'dot': [c.fill(c.mask(E(q, y, 1.4, 2.1)), INK) for q in (x-2, x+7)]
    if eyes == 'shut': [c.arc(q, y, 2.8, 1.8, 10, 170, INK, 1.2) for q in (x-2.5, x+7.5)]
    if eyes == 'joy': [c.arc(q, y+1.4, 2.8, 2.8, 200, 340, INK, 1.2) for q in (x-2.5, x+7.5)]
    c.fill(c.mask(E(x-5, y+5.5, 3.2, 2.1)), 'ef9a86')
    if nose: c.arc(x+3, y+3, 1.8, 1.5, -60, 120)
    if m == 'smile': c.arc(x+3, y+6, 3.4, 2.6, 20, 160)
    if m == 'open': c.shape('b8434a', E(x+3, y+8.4, 2.8, 3))
    if m == 'flat': c.pen([(x+1, y+8), (x+5, y+8)])

def folk(kind, step):
    """옆으로 걷는 배달 기사, 책가방 학생, 장보고 오는 할머니"""
    c = Cel(CW, CH); sw = [1, 0, -1, 0][step]; b = -1.2*abs(sw); x = 35; hy = 27+b
    top, pant, shoe = [('6b94bd', '5a5a70', 'f7efdf'), ('f2e2b4', '7c8cb5', 'd9584e'), ('b48abb', '86677c', 'f7efdf')][kind]
    lean = [3, 2, 6][kind]
    def leg(d):
        fx = x+sw*8*d; c.shape(pant, L(7.4, (x, 63), (fx, 73))); c.shape(shoe, R(fx-4, 75-(2 if d*sw < 0 else 0), 11, 5, 2.3))
    leg(-1)
    if kind == 1: c.shape('d99a4e', R(x-21, 45+b, 14, 20, 5)); c.pen([(x-19, 53+b), (x-9, 53+b)], 'a56f30')
    leg(1); c.shape(top, R(x-11, 43+b, 24 if kind != 2 else 27, 24, 8))
    if kind == 0: c.pen([(x+4, 45+b), (x+4, 65+b)]); c.fill(c.mask(R(x+6, 49+b, 5, 4)), 'fbf3e2')
    if kind == 2: [c.fill(c.mask(E(q, w+b, 1.4, 1.4)), 'f0d9ec') for q, w in ((x-6, 50), (x+2, 48), (x+8, 54), (x-3, 58), (x+4, 61))]
    a = -sw*7; hx, hh = x+a+3, 62+b
    c.shape(top, L(7, (x, 50+b), (x+a*.5+1, 56+b))); c.shape(SK, L(4.4, (x+a*.6+1, 58+b), (hx, hh))); 
    if kind == 0: c.shape('c59664', R(hx-6, hh-1, 15, 12, 1)); c.fill(c.mask(R(hx, hh-1, 3, 12)), 'ead3a4')
    if kind == 2:
        c.shape('8ec07c', L(2.6, (hx+3, hh+2), (hx+7, hh-9))); c.shape('8ec07c', L(2.6, (hx+1, hh+2), (hx+2, hh-10))); c.shape('f1ead8', P((hx-6, hh+2), (hx+8, hh+2), (hx+7, hh+13), (hx-5, hh+13)))
    c.shape(SK, E(hx, hh, 3, 2.9)); hx = x+lean
    c.shape(SK, R(hx-14, hy-10, 28, 25, 11.5))
    if kind == 0:
        c.shape('4b3a40', R(hx-14.5, hy-4, 5, 10, 2)); c.shape('d9584e', R(hx-15, hy-15, 28, 12, 7)); c.shape('b8453f', R(hx+4, hy-6.5, 16, 3.6, 1.6)); c.fill(c.mask(R(hx-3, hy-12, 7, 4, 1)), 'fbf3e2')
        face(c, hx+2, hy+1.5, m='smile')
    if kind == 1:
        c.shape('54414e', E(hx-1.5, hy-7, 15.5, 9.5), R(hx-16, hy-8, 10, 18, 4.5)); face(c, hx+2, hy+2, m='open')
        c.pen([(hx-8, hy-13), (hx, hy-14)], '8a7486', 1.4)
    if kind == 2:
        c.shape('d3cdd2', E(hx-15, hy-11, 6, 6)); c.shape('d3cdd2', E(hx-3, hy-7.5, 14, 8), R(hx-16, hy-8, 9, 15, 4)); face(c, hx+2, hy+1.5, 'shut')
        for q in (hx-.5, hx+9.5): c.arc(q, hy+1.5, 4, 3.6, 0, 360, '8a6f5a')
    return c.finish()

def ladies(step):
    """전봇대 앞에서 수다 떠는 두 사람 (자체 디자인: 챙모자 단발, 안경과 올림머리)"""
    c = Cel(CW*2-24, CH); talk = step % 2
    for i, (x, top, pant) in enumerate(((36, 'dba65a', '6f7f86'), (84, '7fae9f', '9a6f78'))):
        d = 1 if i == 0 else -1; hy = 32-(1 if (i == talk) else 0)
        for q in (-5, 5): c.shape(pant, L(8, (x+q, 64), (x+q, 74))); c.shape('f7efdf', R(x+q-5, 75, 10, 5, 2.3))
        c.shape(top, R(x-14, 46, 28, 23, 9))
        for q, w in ((-8, 53), (0, 57), (7, 52), (-3, 64), (8, 62)): c.fill(c.mask(E(x+q, w, 1.5, 1.5)), 'f7e6c4' if i == 0 else 'e6f0df')
        up = i == talk; c.shape(top, L(7, (x+d*10, 53), (x+d*15, 57 if not up else 52))); c.shape(SK, E(x+d*17, 60 if not up else 46, 3.2, 3.1))
        c.shape(top, L(7, (x-d*11, 53), (x-d*13, 59))); c.shape(SK, E(x-d*13, 64, 3.1, 3))
        c.shape(SK, R(x-15, hy-11, 30, 26, 12)); f = x-3 if i == 0 else x-3
        if i == 0:
            c.shape('6b4a44', R(x-17, hy-9, 8, 20, 4), E(x, hy-9, 15, 7)); c.shape('f1ead8', R(x-13, hy-14, 29, 7, 3.4)); c.shape('f1ead8', R(x+8, hy-9.5, 15, 3.4, 1.6))
        else:
            c.shape('54474c', E(x+2, hy-20, 7, 6)); c.shape('54474c', E(x, hy-9.5, 16, 7.5), R(x+9, hy-9, 8, 15, 4))
        face(c, f+(3 if i == 0 else -4), hy+1.5, 'joy' if up else 'dot', m='open' if up else 'smile')
        if i == 1: [c.arc(q, hy+1.8, 4.2, 3.8, 0, 360, 'a5564e') for q in (f-6.5, f+3.5)]
    return c.finish()

def keeper(step):
    """의자에서 꾸벅꾸벅 조는 가게 주인"""
    c = Cel(CW, CH); n = step*2; x = 34
    c.shape('9c6a4a', R(x-16, 62, 30, 4, 1.5)); [c.shape('9c6a4a', L(3, (x+q, 66), (x+q*1.1, 79))) for q in (-12, 10)]; c.shape('9c6a4a', L(3.4, (x-15, 40), (x-15, 64)))
    c.shape('8a7a66', L(8.4, (x-2, 62), (x+12, 63), (x+13, 74))); c.shape('f7efdf', R(x+9, 75, 12, 5, 2.3))
    c.shape('ead9b8', R(x-13, 42, 25, 23, 8)); c.shape('6f8f78', R(x-6, 48, 18, 17, 3)); c.pen([(x-4, 48), (x-7, 43)], '6f8f78', 2)
    c.shape('ead9b8', L(7, (x-2, 50), (x+4, 57), (x+10, 58))); c.shape(SK, E(x+12, 58, 3.2, 3))
    hx, hy = x+3+n*.8, 27+n; c.shape(SK, R(hx-14, hy-11, 28, 26, 12)); c.shape('5d4c4c', R(hx-15, hy-6, 6, 12, 3)); c.pen([(hx-5, hy-12), (hx-2, hy-15), (hx+2, hy-12), (hx+5, hy-15)], INK, 1.2)
    face(c, hx+2, hy+2, 'shut', m='flat'); c.shape('cfe9f2', E(hx+13, hy+8, 2.6+step*1.2, 2.6+step*1.2))
    return c.finish()

def cat(step):
    c = Cel(48, 40); t = [0, 4, 0][step]; f = 'e8a860'
    c.shape(f, L(4, (12, 34), (6, 28), (6+t, 19))); c.shape(f, R(11, 19, 21, 18, 8)); [c.shape('fbf3e2', E(q, 36, 3.4, 2.2)) for q in (20, 28)]
    c.shape(f, P((21, 12), (21, 2), (29, 8)), P((33, 8), (41, 2), (41, 12)), R(19, 6, 24, 17, 7.5)); c.fill(c.mask(E(31, 18, 7, 4)), 'fbf3e2')
    for q in (27, 31, 35): c.pen([(q, 7), (q, 10)], 'b06f34')
    for q in (26, 36):
        if step == 2: c.arc(q, 13.5, 2.4, 1.8, 10, 170)
        else: c.fill(c.mask(E(q, 14, 1.2, 1.9)), INK)
    c.fill(c.mask(E(31, 16.6, 1.2, .9)), 'd9736a'); c.arc(29.6, 17.6, 1.5, 1.4, 10, 170); c.arc(32.4, 17.6, 1.5, 1.4, 10, 170)
    return c.finish()

def umbrella(k):
    c = Cel(84, 78); col, dark = [('d9584e', 'b8453f'), ('6fb08c', '578f71'), ('e3b04f', 'c08f36')][k]
    m = c.shape(col, P(*[(42+37*math.cos(math.radians(a)), 32+26*math.sin(math.radians(a))) for a in range(180, 361, 6)]))
    for q in (17, 42, 67): c.a[c.mask(E(q, 33, 12.4, 4))] = 0
    m = c.a[..., 3] > 0
    c.fill(c.grow(m) & ~m, INK)
    keep = c.a.copy(); c.shape('8a6f5a', L(2, (44, 24), (44, 74))); on = keep[..., 3] > 0; c.a[on] = keep[on]
    for q in (30, 54): c.pen([(42, 7), (42+(q-42)*.8, 18), (q, 30)], dark)
    c.shape(col, R(40.6, 2, 3, 5, 1)); return c.finish()

EX = [(BASE, None), (LAUGH, 'cheer'), (SHOCK, 'gasp'), (POUT, 'cross'), (SWEAT, None), (SLEEPY, None), (SPARK, 'cheer'), (EAT, 'blow')]
def main():
    os.makedirs(OUT, exist_ok=True); C = 10; sheet = np.zeros((CH*9, CW*C, 4), np.uint8)
    def put(a, col, row, x=0): sheet[row*CH:row*CH+a.shape[0], col*CW+x:col*CW+x+a.shape[1]] = a
    for k, w in enumerate(('lion', 'bunny')):
        for r in range(3):
            for s in range(5): put(hero(w, r, s, BLINK if (s == 4 and r < 2 and w == 'bunny') else BASE), s, k*3+r)
        for i, (e, p) in enumerate(EX): put(hero(w, 0, 1, e, p), 5+i % 5, k*3+i//5)
        for i, (e, p, t) in enumerate(((EAT, 'blow', 1), (BASE, 'tie', 0), (BASE, 'tie', 1), (SLEEPY, 'yawn', 0), (SLEEPY, 'yawn', 1), (BASE, 'hold', 0))):
            i += 8; put(hero(w, 0, 1, e, p, tick=t), 5+i % 5, k*3+i//5) if i < 15 else None
    for k in range(3):
        for s in range(4): put(folk(k, s), k*4+s if k < 2 else s, 6 if k < 2 else 7)
    for s in range(2): put(ladies(s), 4+s*2, 7, 0); put(keeper(s), 8+s, 6) ; put(umbrella(s), s*2, 8)
    put(umbrella(2), 4, 8)
    for s in range(3): put(cat(s), 6+s, 8)
    Image.fromarray(sheet).save(os.path.join(OUT, 'cast.png'))
    BW, BH, K = 150, 152, 2.45; bust = np.zeros((BH*2, BW*8, 4), np.uint8)
    for k, w in enumerate(('lion', 'bunny')):
        for i, (e, p) in enumerate(EX):
            c = Cel(BW, BH, K, BW/2-MID*K, 2-(8 if w == 'lion' else 2)*K); bust[k*BH:(k+1)*BH, i*BW:(i+1)*BW] = hero(w, 0, 1, e, p, c)
    Image.fromarray(bust).save(os.path.join(OUT, 'bust.png'))
    print('cast', sheet.shape, 'bust', bust.shape)
if __name__ == '__main__': main()
