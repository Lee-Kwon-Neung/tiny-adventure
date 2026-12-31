#!/usr/bin/env python3
"""2.0 인물 굽기: python tools/cast.py  (Pillow, numpy, opencv-python 필요)
사자, 토끼, 주민을 코드로 그려 game/toon/cast.png(72×84 좌표를 HD배로 촘촘하게)와 bust.png(대화 컷인)에 저장한다.
같은 얼굴 함수를 배율만 바꿔 쓰므로 표정을 한 번 고치면 거리와 컷인이 함께 바뀐다.
화풍: TV 만화 셀화. 굵기가 변하는 붓펜 선, 얼룩과 광택 없는 밝은 단색, 큰 머리와 짧은 팔다리. 모두 자체 디자인이다.
OS배로 크게 그린 뒤 줄여서 선이 매끈하다."""
from PIL import Image, ImageDraw
import numpy as np, os, sys, math, cv2
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'toon')
INK = (62, 40, 48); SS = 1
FOLK = False          # 주민을 그리는 중인지
HD = 2               # 인물 원화 배율. ink.gd의 HD와 같아야 한다
OS = 3; DR = HD*OS   # 그릴 때의 배율. 다 그린 뒤 OS로 나눠 매끈하게 줄인다
TONE = None          # 색을 통째로 밝게 바꾸는 함수. 배경은 art.py가 정한다
CW, CH, SOLE, MID = 72, 84, 80, 36
BASE, LAUGH, SHOCK, POUT, SWEAT, SLEEPY, SPARK, EAT, BLINK, BULGE, PALE, HUGE, CRY, DIZZY, LOVE, BLANK, SMIRK, ROAR = range(18)
def rgb(h):
    if isinstance(h, tuple): return h
    v = tuple(int(h[i:i+2], 16) for i in (0, 2, 4)); return TONE(v) if TONE else v
def pastel(mix, vivid):
    """바랜 갈색 기를 빼고 맑게: 흰색을 섞고 채도를 조금 올린다"""
    def f(v): g = sum(v)/3; return tuple(int(min(255, max(0, (g+(q-g)*vivid)*(1-mix)+255*mix))) for q in v)
    return f
def settle(a, em=None):
    """OS배 그림을 곱한 알파로 줄인다. 빛나는 칸은 알파 250으로 남긴다"""
    h, w = a.shape[0]//OS, a.shape[1]//OS; f = a[:h*OS, :w*OS].astype(np.float32); al = f[..., 3:]/255; f[..., :3] *= al
    s = cv2.resize(f, (w, h), interpolation=cv2.INTER_AREA); k = np.maximum(s[..., 3:]/255, 1e-4); s[..., :3] /= k; o = np.clip(np.rint(s), 0, 255).astype(np.uint8)
    al = o[..., 3]; al[al > 243] = 255; al[al < 6] = 0
    if em is not None: e = cv2.resize(em[:h*OS, :w*OS].astype(np.float32), (w, h), interpolation=cv2.INTER_AREA); al[(e > .5) & (al == 255)] = 250
    return o

class Cel:
    """좌표는 72×84 기준. s배로 키우고 (ox, oy)만큼 옮겨 그린다."""
    def __init__(c, w, h, s=1.0, ox=0, oy=0):
        c.w, c.h, c.s, c.ox, c.oy = w, h, s, ox, oy; c.a = np.zeros((h, w, 4), np.uint8); c.lw = max(1, round(s*.9))
        c.sx = c.sy = 1.0; c.px, c.py = MID, SOLE; c.em = np.zeros((h, w), bool); c.late = []; c.say = c.wink = False; c.press = None; c.look = (0, 0); c.sway = c.tilt = 0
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
        return np.asarray(im) > 127
    def hand(c):
        """붓펜 굵기: 자리마다 .72~1.3배로 천천히 변한다"""
        if c.press is None:
            g = max(3, round(9*c.s)); rng = np.random.default_rng(c.w*7+c.h); c.press = .72+.58*cv2.resize(rng.random((c.h//g+3, c.w//g+3)).astype(np.float32), (c.w, c.h), interpolation=cv2.INTER_CUBIC)
        return c.press
    def grow(c, m, n=1):
        if not m.any(): return m
        ys, xs = np.where(m.any(1))[0], np.where(m.any(0))[0]; p = int(n*1.6)+3; y0, y1, x0, x1 = max(0, ys[0]-p), min(c.h, ys[-1]+p), max(0, xs[0]-p), min(c.w, xs[-1]+p); q = m[y0:y1, x0:x1]
        o = m.copy(); o[y0:y1, x0:x1] = q | (cv2.distanceTransform((~q).astype(np.uint8), cv2.DIST_L2, 3) <= n*c.hand()[y0:y1, x0:x1]); return o
    def fill(c, m, col): c.a[m] = (*rgb(col), 255); c.em[m] = False
    def glow(c, m, col): c.fill(m, col); c.em |= m            # 밤에 스스로 빛나는 칸
    def lit(c, col, *shapes): m = c.shape(col, *shapes); c.em |= m; return m
    def wash(c, m, seed=0, size=26, amt=9):
        """수채 물감처럼 옅고 짙은 얼룩 두 단계"""
        size = round(size*c.s); rng = np.random.default_rng(seed); g = Image.fromarray((rng.random((c.h//size+3, c.w//size+3))*255).astype(np.uint8)).resize((c.w, c.h), Image.BICUBIC)
        n = np.asarray(g, np.int16); a = c.a[..., :3].astype(np.int16)
        a[m & (n > 158)] += amt; a[m & (n < 92)] -= amt; c.a[..., :3] = np.clip(a, 0, 255).astype(np.uint8)
    def wobble(c, seed=0, amp=1.3, size=30):
        """자로 그은 선을 손으로 그은 것처럼 살짝 흔든다"""
        size = round(size*c.s); amp *= c.s; rng = np.random.default_rng(seed)
        def f(): return (np.asarray(Image.fromarray(rng.random((c.h//size+3, c.w//size+3)).astype(np.float32)).resize((c.w, c.h), Image.BICUBIC))-.5)*2*amp
        y, x = np.mgrid[0:c.h, 0:c.w]; yy = np.clip(np.rint(y+f()*(y < c.h-6*c.s)), 0, c.h-1).astype(int); xx = np.clip(np.rint(x+f()), 0, c.w-1).astype(int)
        c.a = c.a[yy, xx]; c.em = c.em[yy, xx]
    def image(c, thick=True):
        for f in c.late: f()                                  # 글씨는 선 흔들기 뒤에 찍어 또렷하게
        if thick: c.finish()
        return Image.fromarray(settle(c.a, c.em))
    def shape(c, col, *shapes, line=True):
        m = c.mask(*shapes)
        if line: c.fill(c.grow(m, c.lw) & ~m, INK)
        c.fill(m, col)
        # 겨울 주민: 몸통이면 누빔을 넣어 패딩으로 바꾼다
        if SEASON == 2 and FOLK and len(shapes) == 1 and shapes[0][0] == 'R' and 19 < shapes[0][3] < 32 and 18 < shapes[0][4] < 28 and shapes[0][2] > 37 and shapes[0][5] > 5: q = shapes[0]; quilt(c, m, q[1]+q[3]/2, q[2], q[3], q[4], col)
        return m
    def pen(c, pts, col=None, w=1):
        """안쪽 가는 선: 계단이 끊기지 않게 실제 해상도에서 긋는다"""
        im = Image.new('L', (c.w, c.h)); d = ImageDraw.Draw(im)
        col = INK if col is None else col; pts = [c.sq(x, y) for x, y in pts]; p = [((x*c.s+c.ox), (y*c.s+c.oy)) for x, y in pts]
        n = max(1.0, w*c.s*.9); seg = [math.dist(p[i], p[i+1]) for i in range(len(p)-1)]; total = sum(seg); ring = math.dist(p[0], p[-1]) < n*1.5; tip = min(total*.34, n*4.5); run = 0
        for i, l in enumerate(seg):                            # 붓을 대고 떼는 양 끝은 가늘게
            k = max(1, int(l/max(1.0, n*.28)))
            for j in range(k+1):
                u = j/k; x, y = p[i][0]+(p[i+1][0]-p[i][0])*u, p[i][1]+(p[i+1][1]-p[i][1])*u; e = min(run+l*u, total-run-l*u); r = n/2*(1 if ring or tip < 1 else .42+.58*min(1, e/tip)); d.ellipse([x-r, y-r, x+r, y+r], fill=255)
            run += l
        c.fill(np.asarray(im) > 127, col)
    def arc(c, x, y, rx, ry, a, b, col=None, w=1):
        c.pen([(x+rx*math.cos(math.radians(a+(b-a)*i/12)), y+ry*math.sin(math.radians(a+(b-a)*i/12))) for i in range(13)], col, w)
    brow = ear_beat = 0.
    quarter = 0
    def finish(c):
        """전체 실루엣 바깥에 한 겹 더 둘러 바깥선을 굵게"""
        m = c.a[..., 3] > 0; c.fill(c.grow(m, c.lw) & ~m, INK); return c.a

def E(*v): return ('E', *v)
def R(x, y, w, h, r=0): return ('R', x, y, w, h, r)
def P(*v): return ('P', *v)
def L(*v): return ('L', *v)

def popeyes(c, xs, y, k=1.0):
    """튀어나온 눈: 눈알이 얼굴 밖으로 뿅"""
    for x in xs: c.shape('ffffff', E(x, y-3*k, 6.4*k, 9*k)); c.fill(c.mask(E(x, y-1*k, 1.3*k, 1.6*k)), INK); c.arc(x-1*k, y-6*k, 3*k, 4*k, 200, 260, 'd98a86')
def tears(c, xs, y, h):
    for x in xs:
        m = c.shape('9fd3ea', P((x-3.6, y), (x+3.6, y), (x+5.4, y+h), (x-5.4, y+h))); c.fill(m & c.mask(L(1.8, (x-1, y+2), (x-1.6, y+h-1))), 'd8f0f8'); c.arc(x, y-1, 4.4, 2.4, 190, 350, w=1.4)
def gloom(c, x0, x1, y, h):
    for i, x in enumerate(np.linspace(x0, x1, 7)): c.pen([(x, y), (x, y+h*(.6+.4*(i % 2)))], '7f8fb0', 1.1)

def star(c, x, y, r, col):
    c.fill(c.mask(P(*[(x+(r if i % 2 == 0 else r*.42)*math.cos(i*math.pi/5-math.pi/2), y+(r if i % 2 == 0 else r*.42)*math.sin(i*math.pi/5-math.pi/2)) for i in range(10)])), col)
def heart(c, x, y, r, col='ee5f78'):
    c.fill(c.mask(E(x-r*.5, y-r*.3, r*.58, r*.58), E(x+r*.5, y-r*.3, r*.58, r*.58), P((x-r, y-r*.05), (x+r, y-r*.05), (x, y+r*1.1))), col)
def swirl(c, x, y, r, col=None, turn=0):
    c.pen([(x+r*(i/26)*math.cos(i*.55+turn), y+r*(i/26)*math.sin(i*.55+turn)) for i in range(27)], col, 1.3)
def vein(c, x, y, k=1.0):
    """화났을 때 이마에 뜨는 핏줄"""
    for a in range(4): q = a*math.pi/2+.78; c.pen([(x+k*(1.4*math.cos(q)-3.2*math.sin(q)), y+k*(1.4*math.sin(q)+3.2*math.cos(q))), (x+k*2*math.cos(q), y+k*2*math.sin(q)), (x+k*(1.4*math.cos(q)+3.2*math.sin(q)), y+k*(1.4*math.sin(q)-3.2*math.cos(q)))], 'd9483f', 1.7)
def drop(c, x, y, k=1):
    c.shape('bfe6f2', E(x, y, 2.4*k, 2.8*k), P((x-2*k, y-1*k), (x+.4*k, y-6*k), (x+2.2*k, y-1*k)))

def mouth(c, x, y, e, k=1.0):
    """k는 입 크기. 표정마다 모양이 확실히 다르게. say면 말하는 도중의 다른 입"""
    if c.say == 2:   # 오/우
        c.shape('9b3644', E(x,y+1.2*k,2.6*k,3.5*k))
        c.fill(c.mask(E(x,y+2.6*k,1.65*k,1.1*k)), 'fa9691')
        return
    if c.say == 3:   # 이/에
        m=c.shape('a5313d',R(x-5*k,y-1.2*k,10*k,4.1*k,1.9*k))
        c.fill(m & c.mask(R(x-5*k,y-1.4*k,10*k,2.55*k)), 'fff8ea')
        return
    if c.say:
        if e in (LAUGH, SPARK, HUGE, CRY, BULGE, LOVE, ROAR):                # 크게 벌린 입은 잠깐 오므린다
            w = {HUGE: 9, LAUGH: 6, SPARK: 5, CRY: 6, BULGE: 5, LOVE: 5, ROAR: 9}[e]*k; m = c.shape('b8434a', R(x-w, y-1.5*k, w*2, 5.5*k, 2.4*k)); c.fill(m & c.mask(R(x-w, y-1.5*k, w*2, 2*k)), 'fffaf0'); return
        c.shape('b8434a', E(x, y+1.6*k, 3.6*k, 3.8*k)); c.fill(c.mask(E(x, y+3.4*k, 2.2*k, 1.4*k)), 'f29a92'); return
    if e == BASE: c.arc(x, y-2*k, 4.5*k, 3.5*k, 25, 155)
    if e in (LAUGH, SPARK, HUGE, LOVE):
        g = {LAUGH: 1.0, SPARK: .72, HUGE: 1.75, LOVE: .85}[e]; y -= 3*k if e == HUGE else 0
        m = c.mask(P(*[(x+7.5*k*g*math.cos(math.radians(a)), y-2.5*k+9*k*g*math.sin(math.radians(a))) for a in range(0, 181, 12)]))
        c.fill(c.grow(m, c.lw) & ~m, INK); c.fill(m, 'b8434a')
        c.fill(m & c.mask(E(x, y-1*k, 9*k*g, 4.4*k*g)), '8f2f3a'); c.fill(m & c.mask(E(x, y+6*k*g, 5*k*g, 3.6*k*g)), 'f29a92'); c.fill(m & c.mask(E(x-1*k, y+4.6*k*g, 2.4*k*g, .9*k*g)), 'fbc4bc'); c.fill(m & c.mask(R(x-9*k, y-3*k, 18*k, 2.6*k*g)), 'fffaf0')
    if e == BLANK: c.pen([(x-2.4*k, y+1*k), (x+2.4*k, y+1*k)], w=1.5)
    if e == SMIRK: c.arc(x+1*k, y-3*k, 7*k, 5*k, 20, 130, w=1.5); c.arc(x+8*k, y-1.4*k, 1.6*k, 2*k, 100, 260)
    if e == DIZZY: c.shape('b8434a', P(*[(x-8*k+i*1.6*k, y+1.5*k+(1.9 if i % 2 else -1.9)*k) for i in range(11)], *[(x+8*k-i*1.6*k, y+5*k+(1.9 if i % 2 else -1.9)*k) for i in range(11)]))
    if e == ROAR:
        m = c.shape('b8434a', R(x-14*k, y-6*k, 28*k, 20*k, 6*k)); c.fill(m & c.mask(E(x, y+11*k, 9*k, 5*k)), 'f29a92')
        c.fill(m & c.mask(*[P((x-14*k+i*5.6*k, y-7*k), (x-8.4*k+i*5.6*k, y-7*k), (x-11.2*k+i*5.6*k, y-.6*k)) for i in range(5)]), 'fffaf0'); c.fill(m & c.mask(*[P((x-11*k+i*5.6*k, y+15*k), (x-5.4*k+i*5.6*k, y+15*k), (x-8.2*k+i*5.6*k, y+9.4*k)) for i in range(4)]), 'fffaf0')
    if e == BULGE: c.shape('b8434a', E(x, y+4*k, 6*k, 8*k)); c.fill(c.mask(E(x, y+8*k, 4*k, 3*k)), 'f29a92')
    if e == CRY: c.shape('b8434a', P(*[(x+9*k*math.cos(math.radians(a)), y+8*k+9*k*math.sin(math.radians(a))) for a in range(180, 361, 12)])); c.fill(c.mask(E(x, y+6.6*k, 4.6*k, 2*k)), 'f29a92')
    if e == SHOCK: c.shape('b8434a', E(x, y+1.5*k, 3*k, 4.6*k))
    if e == POUT: c.arc(x, y+3*k, 4*k, 3.4*k, 205, 335)
    if e in (SWEAT, PALE): c.pen([(x-6*k, y), (x-4*k, y-1.6*k), (x-1.5*k, y+1*k), (x+1*k, y-1.6*k), (x+3.5*k, y+1*k), (x+6*k, y-.8*k)])
    if e == SLEEPY: c.shape('b8434a', E(x+1*k, y+1*k, 2.2*k, 2.6*k))
    if e == EAT: c.arc(x, y-1.6*k, 2.4*k, 1.9*k, -90, 90); c.arc(x, y+2*k, 2.4*k, 1.9*k, -90, 90)

def cheeks(c, xs, y, e):
    for x in xs: c.fill(c.mask(E(x, y, 3.6 if e not in (POUT, EAT) else 4.4, 2.3 if e not in (POUT, EAT) else 3.2)), 'f2958a' if e != POUT else 'ea7a70'); c.fill(c.mask(E(x, y+.3, 2.1, 1.2)), 'ee7f78' if e != POUT else 'dd625c'); [c.pen([(x+q+.7, y-1.1), (x+q-.5, y+1)], 'fbd0c6', .7) for q in (-1.4, .5)]

MANE, FUR, FUR2 = 'dd7f3e', 'f7cd6b', 'fbe0a0'
def lion_head0(c, x, y, view, e, lag=0):
    """x, y는 머리 중심. view 0 앞, 1 옆(오른쪽), 2 뒤"""
    lag = lag or c.sway; x += c.tilt; sx = (-2 if view == 1 else 0)-lag*(.5 if view == 1 else .42); my = abs(lag)*.18
    mane = c.shape(MANE, E(x+sx, y+my, 18+abs(lag)*.25, 16.5), *[E(x+sx+17*math.cos(i*math.tau/12-1.57)-lag*.22*math.sin(i*math.tau/12), y+my+15.5*math.sin(i*math.tau/12-1.57), 6, 6) for i in range(12)])
    # 다발이 겹치는 아래쪽에만 옅은 그늘
    for i in range(3, 10):
        a = i*math.tau/12-1.57; u = x+sx+17*math.cos(a)-lag*.22*math.sin(i*math.tau/12); v = y+my+15.5*math.sin(a)
        c.fill(mane & c.mask(E(u, v+1, 5.9, 5.3)) & ~c.mask(E(u-1.1, v-1.3, 5.9, 5.4)), 'cb6c32')
    # 갈기 결은 짧은 선 몇 개만
    for a in ((-140, -115, -65, -40, 35, 145) if view != 2 else (-150, -120, -90, -60, -30, 20, 160)):
        q = math.radians(a); c.pen([(x+sx+15.5*math.cos(q), y+14*math.sin(q)), (x+sx+19*math.cos(q), y+17.5*math.sin(q))], 'a9562c')
    if view == 2:
        for d in (-1, 1): c.shape(MANE, E(x+d*14, y-13, 4.5, 4.5))
        c.arc(x, y+2, 8, 7, 200, 340, 'a9562c'); c.arc(x, y+8, 8, 6, 200, 340, 'a9562c'); return
    for d in ((-1, 1) if view == 0 else (-1,)):
        ex = x+sx+d*13.5; c.shape(FUR, E(ex, y-12.5, 4.8, 4.8)); c.fill(c.mask(E(ex, y-12, 2.4, 2.4)), 'e59a80')
    fx = x+(5 if view == 1 else 2.7*c.quarter)
    c.shape(FUR if e != PALE else 'dfe3e2', R(fx-14.5, y-10, 29, 24, 11.5)); c.fill(c.mask(E(fx+(4 if view else 0), y+7, 8, 5.4)), FUR2 if e != PALE else 'eef0ee')
    if e == PALE: gloom(c, fx-11, fx+11, y-9, 7)
    gx = fx+(4 if view else 2.6*c.quarter); gy = y-2.5-getattr(c,"push_up",0)
    gy+=c.brow*.55+getattr(c,'lid',0)*1.45
    gx+=c.look[0]*.44 if e==BASE else 0
    if e == SHOCK: gy = y-11-getattr(c,"pop",0)
    if e == SLEEPY: gy = y+1.5
    if e == BULGE: gy = y-20
    if e in (HUGE, CRY): gy = y-7 if e == HUGE else y-10
    if e in (BLANK, ROAR): gy = y-13
    lens = [(gx-11.5, 10), (gx+1.5, 10)] if view == 0 else [(gx-6, 9.5), (gx+5.5, 7)]
    if c.quarter:
        lens = [(gx-12,10.7),(gx+1.2,8.1)]
        c.pen([(gx-11,gy-1),(fx-14,gy-2.7)],INK,1.5)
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
        elif e == LOVE: c.shape((46, 36, 54), E(lx+lw/2, gy, 6.2, 5.6), line=False); heart(c, lx+lw/2, gy+.2, 4.4, 'ff7f98')
        elif e == DIZZY: c.shape('fffaf0', E(lx+lw/2, gy+.4, 5.6, 5.6)); swirl(c, lx+lw/2, gy+.4, 5, turn=lx)
        elif e == SMIRK: c.fill(c.mask(R(lx, gy-3.6, lw, 3.2, 1)), FUR); c.pen([(lx-.5, gy-.4), (lx+lw+.5, gy-.4)], INK, 1.5); c.pen([(lx+3, gy+2.4), (lx+5, gy+1)], 'b9c7dd', 1.1)
        else: c.fill(c.mask(R(lx+.9, gy+.7, lw-1.8, 2, 1)), '55567c'); c.pen([(lx+2.2, gy+.8), (lx+4.4, gy-1.8)], 'dbe6f6', 1.3); c.pen([(lx+4.2, gy+1), (lx+5.6, gy-.7)], '9fb0d0', .8)
    if e in (POUT, SWEAT, LAUGH, HUGE):
        for i, (lx, lw) in enumerate(lens):
            q = (1 if i == 0 else -1)*{POUT: 1.8, SWEAT: -1.8}.get(e, 0)
            if e in (LAUGH, HUGE): c.arc(lx+lw/2, gy-4.4, 3.4, 2.2, 200, 340, INK, 1.2)
            else: c.pen([(lx+1, gy-6-q), (lx+lw-1, gy-6+q)], INK, 1.6)
    if e == BLANK:
        for q in (gx-7, gx+7): c.fill(c.mask(E(q, y-1, 1.4, 1.6)), INK)
    if e == ROAR:
        for i, q in enumerate((gx-7.5, gx+7.5)): s = 1 if i == 0 else -1; c.shape('ffffff', P((q-5, y-7.5+s*-1.8), (q+5, y-7.5+s*1.8), (q+4, y+.5), (q-4, y+.5))); c.fill(c.mask(E(q+s*1, y-2.4, 1.2, 1.4)), INK); c.pen([(q-6, y-9-s*2.4), (q+6, y-9+s*2.4)], INK, 2.2)
        vein(c, fx+12, y-13, 1.2)
    c.shape('8a4a3c', E(gx, y+4, 2.2, 1.5), line=False); c.fill(c.mask(E(gx-.6, y+3.5, .7, .45)), 'e0a898')
    if e != PALE: cheeks(c, (gx-11,gx+8.5) if c.quarter else (fx-10.5,fx+10.5) if view==0 else (fx-6,), y+6, e)
    mouth(c, gx, y+8.2, e, .8)
    if e == SWEAT: drop(c, fx-15, y-3, 1.1)
    if e == BULGE: popeyes(c, (gx-7, gx+7), y-3)
    if e == CRY: tears(c, (gx-8.5, gx+8.5), y-3, 17)
    if e == PALE: c.pen([(lens[1][0]+2, gy-2), (lens[1][0]+5, gy+1), (lens[1][0]+4, gy+3)], 'e4e8ee')

WHITE = 'fdf6ea'
def bunny_head0(c, x, y, view, e, lag=0):
    if c.wink and e == BASE: e = BLINK
    lag = lag or c.sway; x += c.tilt
    droop = {POUT: 5, SWEAT: 3, SLEEPY: 6, SHOCK: -1.5, PALE: 9, CRY: 8, BULGE: -1.5}.get(e, 0)
    ears = ((-9,-1),(9,1)) if view!=1 else ((-4,-1),(5,-1))
    if c.quarter: ears = ((-10,-1),(6,1))
    for dx, d in ears:
        top = -30+abs(droop)*.4+abs(c.ear_beat)+d*c.ear_beat
        p = [(x+dx, y-11), (x+dx+d*(1+droop*.35)-(2 if view == 1 else 0), y-21), (x+dx+d*(1.5+droop*1.1)-((5+lag*1.5) if view == 1 else -d*lag*.5-lag*.9), y+top+(droop*.9 if droop > 0 else 0)+abs(lag)*.45)]
        # 발을 축으로 몸이 늘어나도 귀 끝과 펜선이 옆 칸에서 잘리지 않게 휜다.
        clearance = c.py+(7.65-c.py)/c.sy
        fold = max(0.,clearance-p[-1][1])
        p[-1] = (p[-1][0]+d*fold*.74,p[-1][1]+fold)
        p = [tuple((1-q)**2*a+2*q*(1-q)*(2*b-(a+z)/2)+q*q*z for a, b, z in zip(*p)) for q in (0, .2, .4, .6, .8, 1)]
        c.shape(WHITE, L(8.6, *p))
        if view != 2: c.fill(c.mask(L(3.6, *p)), 'f3a9a0')
    fx = x+(2 if view == 1 else 0)
    c.shape(WHITE if e != PALE else 'dfe3e6', R(fx-19, y-13, 38, 28, 6.5))
    if e == PALE and view != 2: gloom(c, fx-15, fx+15, y-12, 8)
    if view == 2: return
    k = fx+(5 if view else 4.4*c.quarter); ex = (k-9.5, k+9.5) if view == 0 else (k-5, k+8.5)
    if c.quarter: ex=(k-10,k+7.4)
    for i, q in enumerate(ex):
        s = 1 if i == 0 else -1; yy = y-1
        if e == BASE:
            u,v=q+c.look[0], yy+c.look[1]
            lid=getattr(c,'lid',0)
            c.fill(c.mask(E(u,v+lid,1.95,2.75*(1.-lid))),INK)
            if lid>.2: c.arc(q,yy+.9,2.55,1.12,202,338,INK,1.14)
            else:
                c.fill(c.mask(E(u+.35,v+1.15,1.15,1)), '8a5a5e')
                c.fill(c.mask(E(u-.6,v-1,.72,.85)), 'ffffff')
        if e == BLINK: c.arc(q, yy-.6, 2.6, 1.6, 10, 170, INK, 1.2)
        if e in (LAUGH, EAT, HUGE): c.arc(q, yy+(1.6 if e != HUGE else -2), 3.4, 3.4, 200, 340, INK, 1.3)
        if e == SHOCK: c.shape('ffffff', E(q, yy-.5, 4, 5)); c.fill(c.mask(E(q, yy, 1.2, 1.4)), INK)
        if e == POUT: c.pen([(q-4, yy-1.6-s*1.2), (q+4, yy-1.6+s*1.2)], INK, 1.4); c.fill(c.mask(E(q+1, yy+.6, 1.5, 1.7)), INK)
        if e == SWEAT: c.fill(c.mask(E(q, yy+.4, 1.3, 1.5)), INK)
        if e == BLANK: c.fill(c.mask(E(q, yy, 1.1, 1.2)), INK)
        if e == LOVE: heart(c, q, yy-.4, 6.2)
        if e == DIZZY: swirl(c, q, yy, 6.4, turn=i*2)
        if e == SMIRK: c.pen([(q-4.4, yy-1.6), (q+4.4, yy-1.6)], INK, 1.5); c.fill(c.mask(E(q+1.6, yy+.4, 1.9, 1.6)), INK); c.pen([(q-3, yy-6), (q+3, yy-7.4)], '9a736c')
        if e == ROAR: c.shape('ffffff', P((q-5.4, yy-5-s*2), (q+5.4, yy-5+s*2), (q+4, yy+3), (q-4, yy+3))); c.fill(c.mask(E(q+s*1, yy, 1.3, 1.5)), INK); c.pen([(q-6, yy-7-s*2.6), (q+6, yy-7+s*2.6)], INK, 2.2)
        if e == PALE: c.shape('ffffff', E(q, yy, 3.6, 3.6)); c.fill(c.mask(E(q, yy, .9, .9)), INK)
        if e == SLEEPY: c.arc(q, yy-.6, 3.2, 1.9, 10, 170, INK, 1.2)
        if e == SPARK:
            c.shape(INK, E(q, yy, 3.7, 4.5), line=False); c.fill(c.mask(E(q-1.1, yy-1.6, 1.5, 1.6)), 'ffffff'); c.fill(c.mask(E(q+1.4, yy+2, .9, .9)), 'ffffff')
        if e in (BASE, LAUGH, SHOCK, SWEAT, SPARK):
            lift = {BASE: c.brow*s, LAUGH: 1.4, SHOCK: 3, SWEAT: .8, SPARK: 1.6}[e]; q2 = s*1.3 if e == SWEAT else 0
            c.pen([(q-2.6, yy-6.2-lift+q2), (q+2.6, yy-6.2-lift-q2)], '9a736c')
    if e != PALE: cheeks(c, (k-13,k+10.5) if c.quarter else (fx-14,fx+14) if view==0 else (k-9,), y+5, e)
    y += getattr(c,'sniff',0)
    c.shape('e8776f', E(k, y+3.4, 1.7, 1.2), line=False); c.fill(c.mask(E(k-.5, y+3, .55, .35)), 'fbd0c6')
    if c.say in (2,3): mouth(c,k,y+7,e,.95)
    elif e in (BASE, BLINK) and c.say: c.shape('b8434a', E(k, y+8, 3.6, 3.6)); c.shape('ffffff', R(k-1.7, y+5, 3.6, 2.6, .5))
    elif e in (BASE, BLINK):
        c.arc(k-2.3, y+4.6, 2.3, 2.2, 10, 170); c.arc(k+2.3, y+4.6, 2.3, 2.2, 10, 170); c.shape('ffffff', R(k-1.7, y+7.4, 3.6, 2.8, .5))
    else: mouth(c, k, y+7.4, e, .8)
    if e == ROAR: vein(c, fx+15, y-11, 1.2)
    if e == SWEAT: drop(c, fx-19, y-4, 1.2)
    if e == BULGE: popeyes(c, (k-9.5, k+9.5), y-2, 1.1)
    if e == CRY: tears(c, (k-11, k+11), y-3, 18)

# ------------------------------------------------------------ 2.7 계절 옷과 털결
SEASON = 0             # 0 봄가을 옷, 1 여름(반팔, 밀짚모자), 2 겨울(패딩, 목도리). 여름과 겨울 판은 python tools/cast.py wear
BARE = False           # 모자를 안 쓴 주민만 여름에 밀짚모자를 쓴다
STRAW, STRAW2 = 'f3d892', 'd9b45f'
WEAR = {('lion', 1): ('62c0b8', 'f2f0e0'), ('bunny', 1): ('fff3c4', 'f2f0e0'), ('lion', 2): ('4a68a6', '7a5240'), ('bunny', 2): ('f2a8b8', '8a5f4c')}
def strokes(c, col, tones, n, length, seed, down=.9, w=.8):
    """그 색으로 칠한 곳에만 짧은 털결을 심는다. 자리는 몸에 맞춰 정해져 움직여도 함께 간다"""
    m = (np.abs(c.a[..., :3].astype(np.int16)-np.array(rgb(col), np.int16)).max(2) < 3) & (c.a[..., 3] > 250)
    if m.sum() < 60: return
    ys, xs = np.where(m); x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max(); rng = np.random.default_rng(seed); mx, my = (x0+x1)/2, (y0+y1)/2
    for t, tone in enumerate(tones):
        im = Image.new('L', (c.w, c.h)); d = ImageDraw.Draw(im)
        for i in range(n):
            x = x0+(x1-x0)*rng.random(); y = y0+(y1-y0)*rng.random(); ax = (x-mx)/max(1, x1-x0)*1.6; ay = down+(y-my)/max(1, y1-y0); k = length*c.s*(.7+.6*rng.random())/max(.3, math.hypot(ax, ay))
            d.line([(x, y), (x+ax*k*.5+c.s*.25, y+ay*k*.5), (x+ax*k, y+ay*k)], fill=255, width=max(1, round(w*c.s*.8)), joint='curve')
        c.a[(np.asarray(im) > 127) & m, :3] = rgb(tone)
def straw(c, x, y, w=16, ribbon='d9584e', tip=0):
    """밀짚모자: y는 챙 높이"""
    c.shape(STRAW, R(x-w*.58+tip, y-w*.62, w*1.16, w*.7, w*.3)); c.fill(c.mask(R(x-w*.57+tip, y-w*.2, w*1.14, w*.2)), ribbon); c.shape(STRAW, E(x, y+.6, w*1.18, w*.25))
    [c.arc(x+tip, y-w*.42+q, w*.46, 2, 15, 165, STRAW2, .8) for q in (0, 3)]; c.arc(x, y+1.2, w*.9, w*.12, 10, 170, STRAW2, .9)
def muffler(c, x, y, w, col, stripe, d=1, tail=True):
    """털목도리: 짜임이 보이게 짧은 빗금을 넣는다"""
    if tail: m = c.shape(col, R(x+d*w*.2-3.4, y+2, 6.8, 13, 2)); c.fill(m & c.mask(R(x+d*w*.2-5, y+9, 10, 2.4)), stripe); [c.pen([(x+d*w*.2+q, y+14.6), (x+d*w*.2+q, y+17)], col, 1.2) for q in (-2, 0, 2)]
    m = c.shape(col, R(x-w/2, y-1, w, 7.6, 3.6)); [c.fill(m & c.mask(P((x-w/2+q, y-2), (x-w/2+q+3, y-2), (x-w/2+q+1, y+8), (x-w/2+q-2, y+8))), stripe) for q in range(4, int(w), 9)]
    [c.pen([(x-w/2+q, y+1.4), (x-w/2+q+1.2, y+3.4)], stripe, .7) for q in range(2, int(w)-1, 3)]
def quilt(c, m, x, top, w, h, col):
    """패딩 누빔: 볼록한 칸마다 위쪽에 밝은 빛"""
    a = np.array(rgb(col), float); dk = tuple((a*.8).astype(int)); lt = tuple(np.clip(a*1.13+10, 0, 255).astype(int)); keep = c.a.copy()
    for yy in np.arange(top+5.5, top+h-2, 6.2): c.pen([(x-w/2-1, yy-.8), (x-w*.2, yy+.5), (x+w*.2, yy+.5), (x+w/2+1, yy-.8)], dk, 1.1); c.pen([(x-w*.36, yy-3.6), (x-w*.04, yy-3.2)], lt, 1.1)
    c.a[~m] = keep[~m]

def hand(c, x, y, skin, d=1):
    c.shape(skin, E(x,y,3.35,3.3), E(x+d*2.65,y-.9,1.55,1.75))
    c.arc(x+d*2.6,y-.8,1.5,1.5,58,131,INK,.8)

def outfit(c, who, x, top, w, h, view, twist=0):
    x0 = x-w/2
    if SEASON == 1 and who == 'lion':                          # 꽃무늬 남방과 반바지
        m = c.shape('62c0b8', R(x0, top, w, h, 7)); [[c.fill(m & c.mask(E(x+a+1.5*math.cos(q), top+b+1.5*math.sin(q), 1.1, 1.1)), z) for q in np.arange(0, 6, 1.26)] for a, b, z in ((-8, 4, 'fff3c4'), (1, 8, 'ffb0a0'), (8, 3, 'fff3c4'), (-4, 12, 'ffb0a0'), (9, 11, 'fff3c4'))]
        c.fill(m & c.mask(R(x0-2, top+h-8, w+4, 10)), 'f0d9a8'); c.pen([(x0+1, top+h-8), (x0+w-1, top+h-8)])
        if view == 0: c.pen([(x, top+1), (x, top+h-9)], '3f8f8a', 1); c.pen([(x, top+h-5), (x, top+h-1)])
        return
    if SEASON == 1:                                            # 멜빵 청치마와 민소매
        m = c.shape('fff3c4', R(x0, top, w, h, 7)); c.fill(m & c.mask(R(x0-2, top+7, w+4, 30)), '6f9fd0'); [c.fill(m & c.mask(R(x+d*6-1.6, top-1, 3.2, 10)), '6f9fd0') for d in ((-1, 1) if view != 1 else (0,))]
        [c.pen([(x0+2+q, top+h-4), (x0+4+q, top+h-4)], 'dcebf8', .8) for q in range(0, int(w)-4, 4)]
        if view == 0: [c.fill(c.mask(E(x+d*6, top+8.4, 1.2, 1.2)), 'ffe08a') for d in (-1, 1)]; c.pen([(x-4, top+12), (x-4, top+16.5), (x+4, top+16.5), (x+4, top+12), (x-4, top+12)], '4a76a6')
        return
    if SEASON == 2:                                            # 빵빵한 패딩
        col = WEAR[who, 2][0]; m = c.shape(col, R(x0-1.6, top-1, w+3.2, h-1.5, 8)); quilt(c, m, x, top-1, w+3, h, col)
        if view == 0: c.pen([(x, top+1), (x, top+h-4)], 'fbf3e2' if who == 'lion' else 'fff6f0', 1.3)
        return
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

def lion_head(c, x, y, view, e, lag=0):
    lion_head0(c, x, y, view, e, lag); strokes(c, MANE, ('f0a262', 'bb6430'), 34, 4.6, 5)
    if SEASON == 1: straw(c, x+c.tilt-lag*.3+(1 if view == 1 else 0), y-(10 if e not in (SHOCK, BULGE, HUGE, ROAR) else 17), 16, 'd9584e')
    if SEASON == 2: muffler(c, x+(3 if view == 1 else 0), y+14, 27, 'd9584e', 'fbf3e2', -1 if view == 1 else 1, view != 2)
def bunny_head(c, x, y, view, e, lag=0):
    bunny_head0(c, x, y, view, e, lag); strokes(c, WHITE, ('eee0cc',), 26, 3.4, 9, .8); strokes(c, 'f3a9a0', ('f8c4bb',), 10, 4, 3, 1.4)
    if SEASON == 1: straw(c, x+c.tilt+(1 if view == 1 else 0), y-(10.5 if e not in (SHOCK, BULGE, HUGE, ROAR) else 14), 13.5, '6f9fd0')
    if SEASON == 2:
        muffler(c, x+(3 if view == 1 else 0), y+12.4, 28, '7fc2a8', 'f7f5e6', -1 if view == 1 else 1, view != 2)
        for d in ((-1, 1) if view != 1 else (-1,)): c.shape('f7f0e2', E(x+d*18.5, y-1, 5, 5.6)); strokes(c, 'f7f0e2', ('dccfb8',), 12, 2.6, 4)
LOOK = {'lion': (FUR, 'd9584e', 'fbf3e2'), 'bunny': (WHITE, '6fb08c', 'd9584e')}
def look(who): a = LOOK[who]; return a if not SEASON else (a[0], *WEAR[who, SEASON])
def hero(who, row, step, e=BASE, pose=None, c=None, tick=0, squash=None, diagonal=False):
    """row 0 앞, 1 옆, 2 뒤 / step 0~7.99 걷기(소수도 된다), 8 서기, 9 눈 감고 서기 / pose blow·tie·yawn·hold"""
    c = c or Cel(CW*DR, CH*DR, DR); skin, sleeve, shoe = look(who); x = MID
    c.actor = True
    c.quarter = int(diagonal)
    ph = step*math.pi/4; go = step < 8; sw = math.sin(ph) if go else 0; up = math.cos(ph) if go else 0     # sw 다리 벌림, up 드는 발
    b = -2.6*abs(up); jig = -2.6*abs(math.cos(ph-.55)) if go else 0; lag = 2.4*math.sin(ph-.9) if go else 0; head = lion_head if who == 'lion' else bunny_head
    c.sx, c.sy = squash or (1+.035*abs(sw), 1-.04*abs(sw))                                             # 디딜 때 눌리고 뜰 때 펴진다
    if go:
        # 다리와 다른 박자로 눈동자·눈썹과 갈기가 뒤따라온다.
        c.look=((.92 if row==1 or diagonal else .44*math.sin(ph-.7)),.46*math.cos(ph+.33))
        c.brow=1.05*math.sin(ph*2-.45)
        c.ear_beat=1.8*math.cos(ph*2-.73)
        c.tilt=.84*math.sin(ph-.57)
    if go and who=='bunny':
        jig = -3.85*abs(math.cos(ph-.31))**2.2
        c.ear_beat=2.7*math.sin(ph*2-.92)
        c.tilt+=.7*math.sin(ph+.62)
        lag *= 1.28
        b *= 1.19
    elif go:
        c.tilt+=1.28*math.sin(ph-.42)
        jig *= .74
        lag *= .83
    wet=getattr(c,'wet',False)
    reach=12 if who=='lion' else 10.5
    lift=4.5 if who=='lion' else 6
    if wet:
        reach,lift=(11,10) if who=='lion' else (7,5.5)
        if who=='bunny': jig+=1.1
    hy = 30+jig if who == 'lion' else 36+jig; top = 47+b; hip = 66
    if pose == 'tie':                                          # 쪼그려 앉아 신발끈
        c.shape(shoe, R(x-13, SOLE-6, 11, 5.4, 2.4)); c.shape(shoe, R(x+2, SOLE-6, 13, 5.4, 2.4))
        outfit(c, who, x-2, 56, 25, 20, 1)
        c.shape(sleeve, L(6.4, (x+4, 61), (x+9, 66+tick))); hand(c, x+10, SOLE-10+tick*1.5, skin)
        c.pen([(x+8, SOLE-6), (x+5-tick*3, SOLE-11), (x+10, SOLE-7), (x+15+tick*3, SOLE-11)], 'fffaf0' if who != 'lion' else 'd9584e')
        head(c, x+2, hy+13, 1, BASE); return c.finish()
    if who == 'lion' and row != 2:                             # 꼬리
        t = -1 if row == 1 else 1; tx = x+t*21+(1.6*math.sin(ph-1.6) if go else c.sway*.5); s2 = 3.2*math.sin(ph*2-1.2) if go else c.sway*.8
        c.shape(skin, L(2.6, (x+t*8, 68), (x+t*16, 70), (tx, 63+s2))); c.shape(MANE, E(tx+t, 60+s2, 4, 4.4))
    def leg(px, py, fx, fy, w=6.4, fw=10):
        c.shape(skin, L(w, (px, py), (fx, fy-4))); u=fx+(1.5 if row==1 or diagonal else 0)
        sole = c.shape(shoe,R(u-fw/2,fy-5,fw,5,2.3))
        c.fill(sole & c.mask(R(u-6,fy-1.5,12,2)), 'ba7361' if who=='lion' else 'b54e49')
        if row!=2:
            for q in (-1,1): c.pen([(u+q-1,fy-4.5),(u+q+.2,fy-3.2)],'fff9e5',.78)
        elif fy<77:
            c.fill(sole & c.mask(E(u,fy-2.6,3.7,1.75)),'996454')
            for q in (-1.6,0,1.6): c.pen([(u+q-.4,fy-3.3),(u+q+.4,fy-2)],'edac83',.66)
    # 지지하는 발은 일정하게 뒤로, 올라가는 발은 무릎부터 가볍게.
    planted=math.asin(max(-1.,min(1.,sw)))*2/math.pi
    def travel(d): return d*(sw if d*up>0. else planted)
    if row == 1:
        lean = 2                                              # 구부정하게 앞으로 기운 걸음
        def arm(d):
            a = -sw*9*d; c.shape(sleeve, L(6.6, (x, 53+b), (x+a*.45, 57+b))); c.shape(skin, L(4.6, (x+a*.6, 59+b), (x+a, 63+b-abs(sw)*2))); hand(c, x+a+(1 if a >= 0 else -1), 64+b-abs(sw)*2, skin)
        if go: arm(-1)
        leg(x-1, hip, x+travel(-1)*reach-1, SOLE-lift*max(0, -up))
        if go: leg(x+1, hip, x+travel(1)*reach+1, SOLE-lift*max(0, up))
        outfit(c, who, x, top, 22, 23, 1); 
        if go: arm(1)
        else: c.shape(sleeve, L(6.6, (x-1, 54), (x, 58))); hand(c, x+.5, 63, skin)
        head(c, x+lean+(sw*.8 if go else 0), hy+1, 1, e, *[lag]); return c.finish()
    for d in (-1, 1):
        leg(x+d*6, hip, x+d*6.5+(travel(d)*7 if diagonal else 0), SOLE-(5.4*max(0,d*up) if go else 0))
    def arm(d, ex, ey, hx, hy2):
        c.shape(sleeve, L(6.8, (x+d*11, top+6), (x+d*ex, ey))); c.shape(skin, L(4.6, (x+d*ex, ey+1), (x+d*hx, hy2))); hand(c, x+d*hx, hy2, skin, -d)
    late = []
    if pose in ('blow', 'yawn', 'cheer', 'cross', 'gasp', 'hold', 'wave0', 'wave1', 'five') or (pose or '').startswith('dance'): late = [pose]
    else:
        for d in (-1, 1):
            if d==1 and getattr(c,'gesture',None) is not None: continue
            arm(d, 15, 57+b-d*sw*3, 16.5+abs(sw), 63+b-d*sw*6)
    outfit(c,who,x+(1 if diagonal else 0),top,23 if diagonal else 25,23,row)
    if who == 'bunny' and row == 2 and not diagonal: c.shape(WHITE, E(x, 68, 4.6, 4.4))
    if who == 'lion' and row == 2 and not diagonal: c.shape(skin, L(2.6, (x, 66), (x+2, 71))); c.shape(MANE, E(x+3, 74, 4, 4.4))
    if 'cheer' in late:
        for d in (-1, 1): arm(d, 18, 50, 25, 43)
    if pose in ('wave0', 'wave1', 'five'): arm(-1, 15, 57, 16.5, 63); u = {'wave0': 0, 'wave1': 5, 'five': 7}[pose]; arm(1, 18, 51, 20+u, 41 if pose != 'five' else 46)
    if (pose or '').startswith('dance'):
        n = int(pose[-1]); a, b2 = [((17, 50, 24, 42), (17, 58, 12, 64)), ((18, 50, 25, 43), (18, 50, 25, 43)), ((17, 58, 12, 64), (17, 50, 24, 42)), ((19, 55, 27, 57), (19, 55, 27, 57))][n]; arm(-1, *a); arm(1, *b2)
        hy += [1, -1.5, 1, 2][n]; x += [-3, 0, 3, 0][n]
    if diagonal and row==2:
        if who=='bunny': c.shape(WHITE,E(x-6,67,4.7,4.5))
        else: c.shape(skin,L(2.5,(x-4,66),(x-13,70),(x-18,65)));c.shape(MANE,E(x-19,63,4,4))
    head(c,x+(sw*1.2 if go else 0)+(2.2 if diagonal else 0),hy,row,e,lag)
    if getattr(c,'gesture',None) is not None:
        q,amount,beat=c.gesture
        hx=16.5-amount*(3 if q==0 else 13+3*math.sin(beat))
        hy2=63-amount*(36+c.push_up if q==0 else 2+3*math.cos(beat))
        arm(1,15+5*amount if not q else 15,57-(11 if not q else -4)*amount,hx,hy2)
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
    face0(c, x, y, eyes, nose, m); n = round(x/3) % 5
    if SEASON == 2: muffler(c, x-1, y+10.6, 25, ('d9584e', '6f9fc4', 'e8b04a', '8a76b8', '5f9f80')[n], 'fbf3e2', -1)
    if SEASON == 1 and BARE: straw(c, x-3, y-11, 14, ('6f9fc4', 'd9584e', '5f9f80')[n % 3])
def face0(c, x, y, eyes='dot', nose=True, m='smile'):
    c.actor=True
    if eyes == 'dot': [c.arc(q,y-3.6,2.1,.85,195,330,'985950',.76) for q in (x-2,x+7)]
    if eyes == 'dot': [c.fill(c.mask(E(q, y, 1.4, 2.1)), INK) for q in (x-2, x+7)]
    if eyes == 'dot': [c.fill(c.mask(E(q-.35,y-.72,.64,.68)),'fff8da') for q in (x-2,x+7)]
    if eyes == 'shut': [c.arc(q, y, 2.8, 1.8, 10, 170, INK, 1.2) for q in (x-2.5, x+7.5)]
    if eyes == 'joy': [c.arc(q, y+1.4, 2.8, 2.8, 200, 340, INK, 1.2) for q in (x-2.5, x+7.5)]
    c.fill(c.mask(E(x-5, y+5.5, 3.2, 2.1)), 'ef9a86')
    if nose: c.arc(x+3, y+3, 1.8, 1.5, -60, 120)
    if m == 'smile': c.arc(x+3, y+6, 3.4, 2.6, 20, 160)
    if m == 'open': c.shape('b8434a', E(x+3, y+8.4, 2.8, 3))
    if m == 'flat': c.pen([(x+1, y+8), (x+5, y+8)])

def folk(kind, step):
    """옆으로 걷는 배달 기사, 책가방 학생, 장보고 오는 할머니, 장바구니 수레 아주머니, 식빵 물고 뛰는 학생, 강아지와 산책하는 아저씨"""
    if kind > 2: return folk2(kind, step)
    c = Cel(CW*DR, CH*DR, DR); ph = step*math.pi/4; sw = math.sin(ph); up = math.cos(ph); b = -2*abs(up); x = 35; hy = 27-2*abs(math.cos(ph-.5)); c.sx, c.sy = 1+.03*abs(sw), 1-.035*abs(sw)
    top, pant, shoe = [('6b94bd', '5a5a70', 'f7efdf'), ('f2e2b4', '7c8cb5', 'd9584e'), ('b48abb', '86677c', 'f7efdf')][kind]
    lean = [3, 2, 6][kind]
    def leg(d):
        fx = x+sw*8*d; c.shape(pant, L(7.4, (x, 63), (fx, 73))); c.shape(shoe, R(fx-4, 75-4*max(0, d*up), 11, 5, 2.3))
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

def folk2(kind, step):
    solo = kind == 6; kind = 5 if solo else kind
    c = Cel(CW*DR, CH*DR, DR); ph = step*math.pi/4; sw = math.sin(ph); up = math.cos(ph); run = kind == 4; b = -(5 if run else 2)*abs(up); x = 37 if kind != 5 else 25; big = 1.7 if run else 1
    c.sx, c.sy = 1+(.05 if run else .03)*abs(sw), 1-(.05 if run else .035)*abs(sw); hy = 27+b*.9; top, pant, shoe = [('d98a9a', '6d6a86', 'f7efdf'), ('f4efe0', '4f5f86', 'fbf6ea'), ('9aa677', '8a7562', '6a4a3a')][kind-3]; lean = [2, 7, 1][kind-3]
    def leg(d):
        fx = x+sw*8*d*big; lift = (9 if run else 4)*max(0, d*up); c.shape(pant, L(7.4, (x, 63+b*.6), (x+(fx-x)*.55+(3 if run and lift else 0), 69-lift*.3), (fx, 73-lift))); c.shape(shoe, R(fx-4, 75-lift, 11, 5, 2.3))
    if kind == 3:                                              # 바퀴 달린 장바구니를 끌고 간다
        j = abs(up)*1.2; c.pen([(x-6, 58+b), (x-17, 52)], '7a7470', 2.2); c.shape('6fa0a8', R(x-32, 50-j, 17, 22, 2)); [c.fill(c.mask(R(x-31, q-j, 15, 2.4)), 'f3ead2') for q in (55, 63)]; c.shape('8ec07c', L(2.4, (x-27, 50-j), (x-30, 40-j)), L(2.4, (x-25, 50-j), (x-24, 39-j))); c.shape('e8c27a', L(3.6, (x-20, 50-j), (x-17, 42-j))); c.shape('5a5054', E(x-27, 76, 4, 4)); c.fill(c.mask(E(x-27, 76, 1.4, 1.4)), 'd8d4c8')
    leg(-1)
    if kind == 4: c.shape('6f93b5', R(x-19, 43+b, 13, 19, 5)); c.shape('f0c04f', E(x-14, 60+b+2*sw, 2, 2.6))
    leg(1); c.shape(top, R(x-11, 43+b, 25, 24, 8))
    if kind == 3: c.shape('fbf3e2', R(x-1, 50+b, 14, 17, 2)); c.pen([(x-1, 52+b), (x-9, 48+b)])
    if kind == 4: c.fill(c.mask(P((x+4, 45+b), (x+12, 45+b), (x+8, 56+b))), 'c9574c')
    if kind == 5: c.pen([(x+5, 45+b), (x+5, 66+b)]); [c.fill(c.mask(E(x+8, q+b, 1, 1)), 'f3ead2') for q in (51, 57, 63)]
    a = -sw*(12 if run else 6); hx, hh = x+a+3, 61+b-(6*abs(sw) if run else 0)
    if kind == 5: hx, hh = x+13, 58+b
    if solo: hx, hh = x+15, 47+b+3*sw
    c.shape(top, L(7, (x, 50+b), (x+(hx-x)*.55, 56+b))); c.shape(SK, L(4.4, (x+(hx-x)*.6, 57+b), (hx, hh)), E(hx, hh, 3, 2.9)); fx = x+lean
    if kind == 5 and not solo:                                 # 앞서 가는 강아지
        dx, dy = 56, 70-abs(math.sin(ph*2))*1.5; c.pen([(hx, hh), ((hx+dx)/2, hh+7), (dx-2, dy-4)], 'c9574c', 1.4); [c.shape('f3e6cf', L(3, (dx+q, dy+3), (dx+q+3*sw*d, 78))) for q, d in ((-6, 1), (3, -1))]; c.shape('f3e6cf', L(2.6, (dx-8, dy), (dx-12, dy-6+2*sw))); c.shape('f3e6cf', R(dx-9, dy-4, 16, 9, 4)); c.shape('f3e6cf', E(dx+6, dy-6, 6, 5.4)); c.shape('c58a5c', E(dx+2, dy-7, 2.4, 4)); c.fill(c.mask(E(dx+8, dy-7, 1, 1.3), E(dx+11, dy-5, 1.3, 1)), INK)
    c.shape(SK, R(fx-14, hy-10, 28, 25, 11.5))
    if kind == 3:                                              # 뽀글 단발 위로 묶은 두건
        c.shape('7a5648', *[E(fx+q, hy-9+w, 6, 5.6) for q, w in ((-13, 5), (-14, -1), (-9, -6), (-2, -8), (6, -7), (11, -3), (-11, 11))]); c.shape('e8b04a', R(fx-14, hy-10, 28, 5, 2.4)); c.shape('e8b04a', E(fx-15, hy-10, 3, 2.4), E(fx-17, hy-6, 2.4, 3)); face(c, fx+2, hy+3, 'joy', m='open')
    if kind == 4:                                              # 머리카락이 뒤로 날린다
        c.shape('4a3d48', E(fx-1, hy-7, 15, 9), P((fx-12, hy-10), (fx-24, hy-8+sw), (fx-13, hy-3)), P((fx-13, hy-4), (fx-23, hy+1-sw), (fx-12, hy+4))); face(c, fx+2, hy+2, 'dot', m=None); c.shape('e8b46a', R(fx+3, hy+6, 14, 9, 2.5)); c.fill(c.mask(R(fx+5, hy+8, 10, 5, 1.5)), 'fbe8c0'); drop(c, fx-19, hy-14, .9)
    if kind == 5:
        c.shape('8d8078', R(fx-15, hy-5, 6, 11, 3)); c.shape('7d6a52', R(fx-13, hy-18, 25, 10, 4)); c.shape('7d6a52', R(fx-18, hy-10, 36, 4, 2)); c.fill(c.mask(R(fx-12, hy-12, 23, 2)), 'c9a35f'); face(c, fx+2, hy+2, 'dot' if solo else 'shut', m='open' if solo else 'smile'); c.shape('8d8078', E(fx+4, hy+6.4, 4.4, 1.7), line=False)
    return c.finish()

def ladies(step):
    """전봇대 앞에서 수다 떠는 두 사람 (자체 디자인: 챙모자 단발, 안경과 올림머리)"""
    c = Cel((CW*2-24)*DR, CH*DR, DR); talk = step % 2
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
    look = step; step = min(step, 1) if step < 2 else step
    """의자에서 꾸벅꾸벅 조는 가게 주인"""
    c = Cel(CW*DR, CH*DR, DR); n = step*2 if step < 2 else -2; x = 34
    c.shape('9c6a4a', R(x-16, 62, 30, 4, 1.5)); [c.shape('9c6a4a', L(3, (x+q, 66), (x+q*1.1, 79))) for q in (-12, 10)]; c.shape('9c6a4a', L(3.4, (x-15, 40), (x-15, 64)))
    c.shape('8a7a66', L(8.4, (x-2, 62), (x+12, 63), (x+13, 74))); c.shape('f7efdf', R(x+9, 75, 12, 5, 2.3))
    c.shape('ead9b8', R(x-13, 42, 25, 23, 8)); c.shape('6f8f78', R(x-6, 48, 18, 17, 3)); c.pen([(x-4, 48), (x-7, 43)], '6f8f78', 2)
    c.shape('ead9b8', L(7, (x-2, 50), (x+4, 57), (x+10, 58))); c.shape(SK, E(x+12, 58, 3.2, 3))
    hx, hy = x+3+n*.8, 27+n; c.shape(SK, R(hx-14, hy-11, 28, 26, 12)); c.shape('5d4c4c', R(hx-15, hy-6, 6, 12, 3)); c.pen([(hx-5, hy-12), (hx-2, hy-15), (hx+2, hy-12), (hx+5, hy-15)], INK, 1.2)
    if step == 2: c.pen([(hx-8, hy-13), (hx-10, hy-18)], w=1.4); [c.shape('ffffff', E(q, hy, 4.4, 5)) for q in (hx-2, hx+9)]; [c.fill(c.mask(E(q, hy, 1.1, 1.3)), INK) for q in (hx-2, hx+9)]; c.shape('b8434a', E(hx+4, hy+10, 4, 4.6)); return c.finish()
    if step == 3: face(c, hx+2, hy+2, 'joy', m='open'); return c.finish()
    face(c, hx+2, hy+2, 'shut', m='flat'); c.shape('cfe9f2', E(hx+13, hy+8, 2.6+step*1.2, 2.6+step*1.2))
    return c.finish()

def dog(step, fish=False):
    """혼자 뛰는 콩이. fish면 붕어빵을 물었다"""
    c = Cel(CW*DR, CH*DR, DR); ph = step*math.pi/2; s = math.sin(ph); f = 'f3e6cf'; y = 66-2.5*abs(math.cos(ph)); x = 34
    for q, d in ((-10, 1), (-6, -1), (8, -1), (12, 1)): c.shape(f, L(4.2, (x+q, y+3), (x+q+6*s*d, 78)))
    c.shape(f, L(4, (x-14, y-2), (x-21, y-11+3*s))); c.shape(f, R(x-16, y-8, 32, 15, 7)); c.shape('c9574c', R(x+7, y-11, 5, 12, 2)); c.shape(f, E(x+15, y-15, 12, 11)); c.shape('c58a5c', E(x+6, y-14+s, 4.6, 8.4)); c.fill(c.mask(E(x+18, y-17, 1.5, 2)), INK); c.shape(INK, E(x+26, y-13, 2.2, 1.7), line=False); c.fill(c.mask(E(x+13, y-10, 2.6, 1.7)), 'f2a08e')
    if fish: c.shape('d98b3f', E(x+26, y-6, 8, 5), P((x+17, y-6), (x+10, y-11), (x+10, y-1))); c.fill(c.mask(E(x+27, y-7.6, 5, 2)), 'efb163'); c.fill(c.mask(E(x+30, y-7, 1, 1)), INK)
    else: c.shape('f29a92', L(2.6, (x+22, y-8), (x+23, y-4)))
    return c.finish()

def ghost(who):
    """입에서 빠져나온 영혼"""
    c = Cel(CW*DR, CH*DR, DR); x = MID; c.shape('f4f7fb', E(x, 44, 17, 17), P((x-17, 44), (x+17, 44), (x+12, 62), (x+2, 74), (x-6, 78), (x-2, 68), (x-12, 60)))
    if who == 'lion': [c.shape('f4f7fb', E(x+15*math.cos(a), 43+14*math.sin(a), 5, 5)) for a in (-2.6, -2, -1.57, -1.1, -.5)]
    else: [c.shape('f4f7fb', L(7, (x+d*6, 30), (x+d*9, 14))) for d in (-1, 1)]
    c.fill(c.mask(E(x, 45, 15.6, 15)), 'f4f7fb'); [c.arc(x+q, 42, 3, 2, 200, 340, w=1.3) for q in (-6, 6)]; c.shape('8f9ab8', E(x, 50, 2.4, 3.2)); [c.fill(c.mask(E(x+q, 48, 2.8, 1.8)), 'e4c8d4') for q in (-10, 10)]; return c.finish()

def melt(a, phase):
    """녹아내리기: 아래로 갈수록 퍼지고 옆으로 흘러내리게 그림을 휜다"""
    h, w = a.shape[:2]; out = np.zeros_like(a); foot = SOLE*DR; ys, xs = np.mgrid[0:h, 0:w]; top = foot*.46; v = (ys-top)/(foot-top); sy = np.clip(v, 0, 1)**.8*foot*.94+foot*.03
    wide = 1+.75*np.clip(v, 0, 1)**4; mid = MID*DR; sx = mid+(xs-mid-4*OS*np.sin(ys/15/OS+phase*2.4)*(1-v*.6))/wide; ok = (v >= 0) & (v <= 1) & (sx >= 0) & (sx < w); o = a[np.clip(sy, 0, h-1).astype(int), np.clip(sx, 0, w-1).astype(int)]; out[ok] = o[ok]
    return out

def burnt(a):
    """새까맣게 탄 몸: 윤곽과 흰 눈만 남는다"""
    o = a.copy(); g = a[..., :3].astype(np.int32).sum(-1)//3; on = a[..., 3] > 0; o[on, 0] = 44+g[on]//11; o[on, 1] = 38+g[on]//13; o[on, 2] = 46+g[on]//12
    c = Cel(CW*DR, CH*DR, DR); c.a = o
    for q in (MID-8, MID+8): c.fill(c.mask(E(q, 32, 4.4, 4.8)), 'fffaf0'); c.fill(c.mask(E(q, 32, 1.2, 1.4)), INK)
    c.shape('fffaf0', E(MID, 43, 2.2, 1.6)); return c.a

def cat(step):
    c = Cel(48*DR, 40*DR, DR); f = 'e8a860'
    if step == 3:                                              # 배 보이고 발라당
        c.shape(f, L(4, (38, 30), (44, 34), (46, 28))); c.shape(f, E(26, 27, 15, 9)); c.fill(c.mask(E(26, 24, 10, 5)), 'fbf3e2'); [c.shape(f, L(4, (q, 21), (q+d, 13))) for q, d in ((18, -2), (24, 1), (32, -1), (36, 3))]; [c.fill(c.mask(E(q, 13, 1.4, 1.2)), 'f2958a') for q in (16, 25, 31, 39)]
        c.shape(f, P((3, 24), (1, 33), (8, 32)), P((14, 33), (17, 38), (8, 37)), E(10, 27, 9, 8)); c.fill(c.mask(E(8, 25, 4, 3)), 'fbf3e2'); c.arc(6, 28, 2, 1.8, 180, 360); c.arc(13, 29, 2, 1.8, 180, 360); c.arc(9, 24, 1.6, 1.4, 10, 170); return c.finish()
    if step == 4:                                              # 털 곤두선 채 펄쩍
        c.shape(f, L(6, (12, 22), (7, 15), (9, 7))); c.shape(f, P(*[(24+(15 if i % 2 else 12)*math.cos(i*math.pi/9), 21+(11 if i % 2 else 8)*math.sin(i*math.pi/9)) for i in range(18)])); [c.shape(f, L(3.6, (q, 27), (q+d, 36))) for q, d in ((14, -4), (20, -1), (29, 2), (34, 5))]
        c.shape(f, P((26, 12), (25, 3), (32, 7)), P((37, 7), (45, 3), (44, 12)), R(24, 6, 21, 17, 7)); [c.shape('ffffff', E(q, 13, 3.6, 4)) for q in (30, 39)]; [c.fill(c.mask(E(q, 13, .9, 1.4)), INK) for q in (30, 39)]; c.shape('b8434a', E(34.5, 19.6, 2.6, 2.4)); return c.finish()
    if step == 5:                                              # 식빵 자세로 골골
        c.shape(f, R(8, 18, 33, 19, 9)); c.shape(f, P((22, 16), (22, 6), (29, 12)), P((33, 12), (41, 6), (41, 16)), R(20, 10, 23, 17, 7)); c.fill(c.mask(E(31.5, 22, 7, 4)), 'fbf3e2'); [c.arc(q, 17, 2.4, 1.8, 200, 340) for q in (26, 37)]; c.arc(30, 21, 1.5, 1.4, 10, 170); c.arc(33, 21, 1.5, 1.4, 10, 170); [c.fill(c.mask(E(q, 21, 2, 1.3)), 'f2958a') for q in (23, 40)]; [c.pen([(q, 19), (q-2, 24)], 'b06f34') for q in (13, 17)]; return c.finish()
    t = [0, 4, 0][step]
    c.shape(f, L(4, (12, 34), (6, 28), (6+t, 19))); c.shape(f, R(11, 19, 21, 18, 8)); [c.shape('fbf3e2', E(q, 36, 3.4, 2.2)) for q in (20, 28)]
    c.shape(f, P((21, 12), (21, 2), (29, 8)), P((33, 8), (41, 2), (41, 12)), R(19, 6, 24, 17, 7.5)); c.fill(c.mask(E(31, 18, 7, 4)), 'fbf3e2')
    for q in (27, 31, 35): c.pen([(q, 7), (q, 10)], 'b06f34')
    for q in (26, 36):
        if step == 2: c.arc(q, 13.5, 2.4, 1.8, 10, 170)
        else: c.fill(c.mask(E(q, 14, 1.2, 1.9)), INK)
    c.fill(c.mask(E(31, 16.6, 1.2, .9)), 'd9736a'); c.arc(29.6, 17.6, 1.5, 1.4, 10, 170); c.arc(32.4, 17.6, 1.5, 1.4, 10, 170)
    return c.finish()

def umbrella(k):
    c = Cel(84*DR, 78*DR, DR); col, dark = [('d9584e', 'b8453f'), ('6fb08c', '578f71'), ('e3b04f', 'c08f36')][k]
    m = c.shape(col, P(*[(42+37*math.cos(math.radians(a)), 32+26*math.sin(math.radians(a))) for a in range(180, 361, 6)]))
    for q in (17, 42, 67): c.a[c.mask(E(q, 33, 12.4, 4))] = 0
    m = c.a[..., 3] > 0
    c.fill(c.grow(m, c.lw) & ~m, INK)
    keep = c.a.copy(); c.shape('8a6f5a', L(2, (44, 24), (44, 74))); on = keep[..., 3] > 0; c.a[on] = keep[on]
    for q in (30, 54): c.pen([(42, 7), (42+(q-42)*.8, 18), (q, 30)], dark)
    c.shape(col, R(40.6, 2, 3, 5, 1)); return c.finish()

# ------------------------------------------------------------ 가게 주인 컷인 (모두 자체 디자인)
def npc(c, kind, joy):
    """0 붕어빵 할머니, 1 분식집 사장님, 2 편의점 알바, 3 문구점 주인, 4 콩이네 아저씨, 5 지각한 학생"""
    x, y = MID, 34; skin = ('f4cfa8', 'efc199', 'f8d8b8', 'f0c8a0', 'f0c8a0', 'f8d8b8')[kind]; top = ('b48abb', 'fbf3e2', '4f9aa0', 'c9a06a', '9aa677', 'f4efe0')[kind]
    c.shape(top, R(x-19, 52, 38, 40, 10))
    if kind == 0: c.shape('f7eed9', R(x-12, 58, 24, 34, 4)); c.pen([(x-10, 59), (x-13, 53)], w=1.4); c.pen([(x+10, 59), (x+13, 53)], w=1.4); c.shape('d99a4e', E(x-1, 68, 6, 3.8), P((x+4, 68), (x+8, 65), (x+8, 71)))
    if kind == 1: c.shape('c9483d', R(x-13, 58, 26, 34, 3)); c.pen([(x-10, 59), (x-6, 52)], 'c9483d', 2.6); c.pen([(x+10, 59), (x+6, 52)], 'c9483d', 2.6)
    if kind == 2: c.shape('fbf3e2', P((x-6, 51), (x+6, 51), (x, 62))); c.fill(c.mask(R(x+6, 62, 9, 5, 1)), 'ffe08a'); c.pen([(x, 62), (x, 90)])
    if kind == 3: c.shape('fbf3e2', P((x-7, 51), (x+7, 51), (x, 66))); c.shape('6f8468', P((x-7, 53), (x, 56), (x-7, 60)), P((x+7, 53), (x, 56), (x+7, 60)))
    if kind == 4: c.pen([(x, 54), (x, 92)]); [c.fill(c.mask(E(x+4, q, 1.4, 1.4)), 'f3ead2') for q in (62, 72)]
    if kind == 5: c.shape('c9574c', P((x-8, 53), (x+8, 53), (x, 72))); [c.shape('6f93b5', R(x+d*15-3, 52, 6, 40, 2)) for d in (-1, 1)]
    # 뒷머리
    if kind == 4: c.shape('8d8078', E(x-20, y, 6, 10), E(x+20, y, 6, 10))
    if kind == 5: c.shape('4a3d48', R(x-22, y-14, 44, 22, 12), P((x+18, y-10), (x+34, y-12), (x+20, y-2)), P((x+18, y-2), (x+33, y+2), (x+18, y+6)))
    if kind == 0: c.shape('d3cdd2', E(x, y-6, 24, 19))
    if kind == 2: c.shape('5a4650', R(x-22, y-14, 44, 32, 15), E(x+22, y+2, 8, 15))
    if kind == 3: c.shape('c9c3bd', E(x-20, y-1, 6, 9), E(x+20, y-1, 6, 9))
    c.shape(skin, R(x-20, y-17, 40, 38, (18, 13, 17, 16, 16, 17)[kind])); c.shape(skin, E(x-20, y+3, 3.4, 4.4), E(x+20, y+3, 3.4, 4.4)); c.fill(c.mask(R(x-19, y-2, 38, 10)), skin)
    if kind == 0:
        c.shape('d3cdd2', E(x-9, y-14, 11, 6), E(x+9, y-14, 11, 6)); c.shape('c9574c', E(x, y-19, 21, 10)); c.shape('b0483f', R(x-21, y-16, 42, 6, 3)); c.shape('f7eed9', E(x+2, y-29, 4, 3.6))
    if kind == 1: c.shape('4f4248', R(x-20, y-19, 40, 9, 4)); c.shape('fbf3e2', R(x-21, y-14, 42, 7, 2)); c.fill(c.mask(*[R(x-17+i*9, y-13, 4, 5) for i in range(4)]), 'd9584e'); c.shape('fbf3e2', P((x+20, y-12), (x+29, y-17), (x+28, y-9)))
    if kind == 2: c.shape('5a4650', E(x-8, y-13, 14, 8), E(x+10, y-14, 11, 7)); c.shape('e8877a', E(x+20, y-9, 3.4, 3))
    if kind == 3: c.pen([(x-6, y-17), (x-3, y-22), (x+2, y-17), (x+6, y-22)], 'a39a94', 1.6)
    if kind == 4: c.shape('7d6a52', R(x-18, y-31, 36, 16, 6)); c.shape('7d6a52', R(x-28, y-18, 56, 6, 3)); c.fill(c.mask(R(x-17, y-22, 34, 3.4)), 'c9a35f')
    if kind == 5: c.shape('4a3d48', E(x-6, y-15, 17, 9), E(x+11, y-14, 11, 7), P((x-10, y-12), (x-2, y-3), (x+4, y-12))); drop(c, x-25, y-16, 1.5)
    ex = (x-9, x+9); yy = y-1
    for i, q in enumerate(ex):
        if (joy or kind == 0) and kind != 5: c.arc(q, yy+1.8, 3.8, 3.8, 200, 340, w=1.4)
        else: c.fill(c.mask(E(q, yy, 1.8, 2.6)), INK)
        k = 1 if i == 0 else -1; c.pen([(q-4, yy-7+(k if kind == 1 else 0)), (q+4, yy-7-(k if kind == 1 else 0))], '8a807a' if kind in (0, 3, 4) else INK, 2.2 if kind == 1 else 1.4)
        if kind == 3: c.arc(q, yy, 6.6, 6.2, 0, 360, '7d5a4a', 1.3)
        if kind == 0: c.pen([(q+(-6 if i == 0 else 6), yy+4), (q+(-9 if i == 0 else 9), yy+5)], 'd9a886')
    if kind == 3: c.pen([(x-2.4, yy), (x+2.4, yy)], '7d5a4a', 1.3)
    [c.fill(c.mask(E(q, y+8, 4, 2.6)), 'ef9a86') for q in (x-14, x+14)]; c.arc(x, y+4, 2.4, 2, -40, 200, w=1.2)
    if kind == 4: c.shape('8d8078', E(x-4, y+9, 6, 2.6), E(x+4, y+9, 6, 2.6), line=False)
    if kind == 1: c.shape('4f4248', E(x-4, y+9, 5, 2.4), E(x+4, y+9, 5, 2.4), line=False)
    mouth(c, x, y+13, LAUGH if joy else BASE, .85)
    if kind == 4 and joy:                                      # 품에 안은 콩이
        dx, dy = x+13, 58; c.shape('f3e6cf', E(dx, dy+10, 13, 14)); c.shape('f3e6cf', E(dx, dy-4, 11, 9.6)); [c.shape('c58a5c', E(dx+q, dy-3, 3.6, 7)) for q in (-10.5, 10.5)]; [c.fill(c.mask(E(dx+q, dy-5, 1.3, 1.7)), INK) for q in (-4, 4)]; c.fill(c.mask(E(dx, dy-1.6, 1.8, 1.3)), INK); c.shape('f29a92', E(dx, dy+2.4, 1.8, 2.4)); c.shape(top, L(8, (x-17, 62), (x-2, 74), (x+12, 77))); c.shape(skin, E(x+17, 76, 4.6, 4.4))
    elif kind == 5:                                            # 문 식빵
        c.shape('e8b46a', R(x-9, y+11, 18, 14, 3.4)); c.fill(c.mask(R(x-6.4, y+13.6, 12.8, 8.6, 2)), 'fbe8c0')
        if joy: [(c.shape(top, L(8, (x+d*17, 60), (x+d*26, 56))), c.shape(skin, E(x+d*28, 49, 5, 4.8))) for d in (-1, 1)]
    elif joy: [(c.shape(top, L(8, (x+d*17, 60), (x+d*26, 56))), c.shape(skin, E(x+d*28, 49, 5, 4.8))) for d in (-1, 1)]
    elif kind == 1: c.shape(skin, L(5, (x+19, 74), (x+25, 62))); c.shape('c9cdc9', R(x+22, 34, 3, 24, 1)); c.shape('c9cdc9', E(x+23.5, 32, 6, 7)); c.shape(skin, E(x+25, 60, 4.6, 4.4))
    elif kind == 2: c.shape('d9b98f', R(x+17, 58, 17, 19, 1)); c.shape(skin, E(x+18, 70, 4.4, 4.2))
    elif kind == 3: c.shape('f3b9b4', P((x+18, 52), (x+36, 56), (x+32, 76), (x+15, 72))); star(c, x+26, 64, 5, 'ffe08a'); c.shape(skin, E(x+19, 72, 4.4, 4.2))
    return c.finish()

# ------------------------------------------------------------ 1.8 새 이웃 여덟과 먹골 가게 주인 (모두 자체 디자인)
def folk3(kind, step):
    """0 뽀글머리 파워 워킹, 1 퇴근길 회사원, 2 노란 모자 유치원생 둘, 3 등산 할아버지, 4 태권도 꼬마, 5 아기 업은 엄마, 6 달리는 언니, 7 자전거 아저씨"""
    c = Cel(CW*DR, CH*DR, DR); ph = step*math.pi/4; sw = math.sin(ph); up = math.cos(ph); fast = kind in (0, 6); b = -(4 if kind == 6 else 2.4)*abs(up); x = 35; hy = 27+b*.9
    if kind != 7: c.sx, c.sy = 1+.035*abs(sw), 1-.04*abs(sw)
    def leg(d, x, pant, shoe, y0=63, k=1.0, w=7.4, lift=4):
        fx = x+sw*8*d*k; up_ = lift*max(0, d*up); c.shape(pant, L(w, (x, y0+b*.5), ((x+fx)/2+1, 69-up_*.3), (fx, 73-up_))); c.shape(shoe, R(fx-4, 75-up_, 11, 5, 2.3))
    def arm(top, x, y, d, k=6, w=7, bend=0): a = -sw*k*d; h = (x+a+3, y+12+b-bend*abs(sw)); c.shape(top, L(w, (x, y+b), (x+a*.5, y+6+b))); c.shape(SK, L(4.4, (x+a*.6, y+8+b), h), E(h[0], h[1], 3, 2.9)); return h
    if kind == 0:
        arm('e0567a', x-3, 50, -1, 12, bend=7); leg(-1, x, '6a5a8a', 'fbf6ea', k=1.3); leg(1, x, '6a5a8a', 'fbf6ea', k=1.3); c.shape('ee7f9a', R(x-15, 42+b, 31, 26, 11)); [c.fill(c.mask(E(x+q, w+b, 2, 2)), z) for q, w, z in ((-8, 50, 'ffe08a'), (1, 47, 'fbf6ea'), (8, 54, 'ffe08a'), (-3, 60, 'fbf6ea'), (6, 63, 'ffe08a'))]; arm('ee7f9a', x+1, 50, 1, 13, bend=8)
        fx = x+3; c.shape('4a3a40', *[E(fx+q, hy+w, 6.4, 6) for q, w in ((-14, 2), (-16, -5), (-12, -11), (-5, -15), (3, -16), (10, -13), (-14, 9))]); c.shape(SK, R(fx-13, hy-9, 28, 24, 11.5)); c.shape('4a3a40', *[E(fx+q, hy-9, 5, 4.4) for q in (-9, -2, 5, 11)]); c.shape('8fd0c0', R(fx-4, hy-9, 24, 4, 2)); c.lit('8a76a8', R(fx-2, hy-4, 17, 7, 3)); c.pen([(fx+1, hy-2), (fx+4, hy-2)], 'd9cfe8', 1.4); c.fill(c.mask(E(fx-4, hy+7, 3.2, 2.1)), 'ef9a86'); c.arc(fx+5, hy+3, 1.8, 1.5, -60, 120); c.shape('c8434a', E(fx+5, hy+10, 3.4, 2.2))
    if kind == 1:
        hy -= 3; leg(-1, x, '4f5670', '5a4640', 62, 1.1, 6.4); leg(1, x, '4f5670', '5a4640', 62, 1.1, 6.4); c.shape('6b7596', R(x-10, 40+b, 21, 28, 7)); c.shape('fbf6ea', P((x+4, 41+b), (x+11, 41+b), (x+9, 52+b))); c.shape('d9584e', P((x+7, 42+b), (x+10, 44+b), (x+12+3*sw, 56+b), (x+8+3*sw, 57+b))); h = arm('6b7596', x-1, 48, 1, 7, 6.4); c.shape('8a5f48', R(h[0]-8, h[1]+1, 17, 12, 2)); c.pen([(h[0]-3, h[1]+1), (h[0]+4, h[1]+1)], 'd9b27c', 1.4)
        fx = x+2; c.shape(SK, R(fx-12, hy-11, 25, 27, 11)); c.shape('3f3840', E(fx-3, hy-9, 12, 7), R(fx-14, hy-9, 6, 14, 3), P((fx+2, hy-14), (fx+13, hy-9), (fx+4, hy-6))); face(c, fx+1, hy+2, 'dot', m='flat'); [c.arc(q, hy+2, 4, 3.6, 0, 360, '5a5a66', 1.1) for q in (fx-1, fx+8)]; drop(c, fx-16, hy-10+abs(sw)*3, .9)
    if kind == 2:
        for d, x0, top, p in ((-1, 21, '7fb4d6', 0), (1, 47, 'f59ab0', 2.4)):
            s2 = math.sin(ph+p); u2 = -3*abs(math.cos(ph+p)); y = 48+u2
            for e in (-1, 1): fx = x0+s2*5*e; c.shape('5f6f9a', L(6, (x0, 68), (fx, 74))); c.shape('fbf6ea', R(fx-3, 76, 8, 4, 2))
            c.shape(top, R(x0-9, 56+u2, 18, 15, 6)); c.shape(SK, R(x0-13, y-12, 27, 23, 11)); c.shape('5a4338', R(x0-13, y-10, 27, 8, 4)) if d < 0 else (c.shape('5a4338', R(x0-14, y-10, 28, 8, 4)), c.shape('5a4338', E(x0-15, y+3, 4.4, 5)))
            c.shape('ffd44f', E(x0, y-11, 13, 8)); c.shape('ffd44f', R(x0-16, y-9, 33, 4, 2)); face(c, x0+1, y+1.5, 'joy' if d > 0 else 'dot', m='open'); c.shape('ffd44f', R(x0-13, 58+u2, 6, 10, 2))
        c.shape(SK, L(4, (30, 63), (34, 60), (38, 63)))
    if kind == 3:
        c.shape('e08a3c', R(x-24, 40+b, 16, 24, 5)); c.shape('5f8f6a', R(x-25, 36+b, 18, 6, 3)); leg(-1, x, '7a6a58', '8a4a3a', k=.9); leg(1, x, '7a6a58', '8a4a3a', k=.9); c.shape('d9483f', R(x-12, 43+b, 25, 24, 8)); c.pen([(x+4, 45+b), (x+4, 66+b)]); c.fill(c.mask(R(x-11, 53+b, 23, 3)), 'ffd257'); px = x+20+3*sw; c.pen([(px-1, 44+b), (px+3-4*sw, 79)], '8d959a', 2); c.shape('d9483f', L(7, (x, 51+b), (x+10, 54+b))); c.shape(SK, E(px-2, 52+b, 3.2, 3))
        fx = x+3; c.shape(SK, R(fx-13, hy-10, 27, 25, 11)); c.shape('d3cdd2', R(fx-14, hy-5, 6, 11, 3)); c.shape('5f8f6a', E(fx, hy-10, 14, 9)); c.shape('5f8f6a', R(fx-18, hy-9, 38, 4.4, 2)); c.fill(c.mask(R(fx-13, hy-12, 27, 2.6)), 'ffd257'); face(c, fx+2, hy+2, 'joy'); c.shape('d3cdd2', E(fx+5, hy+11, 6.6, 4)); c.arc(fx+5, hy+8.4, 3, 1.6, 20, 160)
    if kind == 4:
        hy += 9; leg(-1, x, 'fbf8ee', SK, 66, 1.1, 8); leg(1, x, 'fbf8ee', SK, 66, 1.1, 8); c.shape('fbf8ee', R(x-12, 50+b, 24, 19, 6)); c.pen([(x-3, 51+b), (x+5, 59+b)], w=1.3); c.shape('ffd257', R(x-12, 61+b, 24, 4, 1)); c.shape('ffd257', L(3, (x+3, 64+b), (x+1-3*sw, 72+b))); h = arm('fbf8ee', x, 55, 1, 13, 7.4, 6); fx = x+2; c.shape(SK, R(fx-14, hy-11, 29, 25, 12)); c.shape('3f3840', E(fx-1, hy-9, 14.5, 7.4), R(fx-15, hy-9, 7, 13, 3)); c.pen([(fx-3, hy-15), (fx-6, hy-20)], w=1.6); face(c, fx+2, hy+2, 'dot', m='open'); c.pen([(fx-3, hy-2.6), (fx+2, hy-1.4)], w=1.6); c.pen([(fx+7, hy-1.4), (fx+12, hy-2.6)], w=1.6)
    if kind == 5:
        leg(-1, x+3, '7f8fb0', 'fbf6ea'); leg(1, x+3, '7f8fb0', 'fbf6ea'); c.shape('f6c7cf', E(x-12, 53+b, 11, 13)); c.shape('8fc4b0', R(x-8, 43+b, 24, 24, 8)); c.shape('f6c7cf', L(3.6, (x-6, 60+b), (x+15, 57+b))); c.shape('f6c7cf', L(3, (x-4, 46+b), (x+12, 58+b))); y = 38+b*1.3; c.shape(SK, E(x-15, y, 10, 9)); c.shape('5a4338', P((x-18, y-7), (x-15, y-13), (x-12, y-7))); [c.arc(q, y+1, 1.9, 1.6, 10, 170, INK, 1) for q in (x-18, x-12)]; c.fill(c.mask(E(x-21, y+3, 2, 1.4), E(x-9, y+3, 2, 1.4)), 'ef9a86'); arm('8fc4b0', x+5, 50, 1, 5)
        fx = x+9; c.shape('7a4f42', E(fx-13, hy-10, 6.4, 6)); c.shape(SK, R(fx-12, hy-10, 27, 25, 11.5)); c.shape('7a4f42', E(fx-1, hy-8, 13.4, 7.4), R(fx-14, hy-8, 7, 13, 3)); face(c, fx+2, hy+2, 'dot', m='smile')
    if kind == 6:
        b2 = b; arm('7fc4d6', x-2, 50, -1, 12, 6, 7); leg(-1, x, '4f4a66', 'ff9a5a', k=1.8, w=6.4, lift=11); leg(1, x, '4f4a66', 'ff9a5a', k=1.8, w=6.4, lift=11); c.shape('9adbe6', R(x-9, 43+b2, 21, 23, 8)); c.fill(c.mask(R(x-8, 52+b2, 19, 3)), 'fffaf0'); arm('9adbe6', x+1, 50, 1, 13, 6, 8); fx = x+6; c.shape('b5703f', P((fx-10, hy-12), (fx-27, hy-9+4*sw), (fx-22, hy+3+3*sw), (fx-11, hy-5))); c.shape(SK, R(fx-13, hy-10, 27, 25, 11.5)); c.shape('b5703f', E(fx-1, hy-8, 14, 8), R(fx-14, hy-8, 6, 11, 3)); c.shape('ff7f98', R(fx-14, hy-9, 28, 3.6, 1.6)); face(c, fx+2, hy+3, 'joy', m='open'); drop(c, fx-18, hy-13, .8)
    if kind == 7:
        x, w = 34, 68; [c.arc(q, w, 10, 10, 0, 360, w=2.6) for q in (17, 56)]; [[c.pen([(q, w), (q+9*math.cos(ph*.5+k*1.05), w+9*math.sin(ph*.5+k*1.05))], 'a9a4a8') for k in range(6)] for q in (17, 56)]; c.pen([(17, w), (28, 55), (48, 55), (56, w)], '4f9fc0', 3); c.pen([(28, 55), (34, 69), (48, 55)], '4f9fc0', 3); c.pen([(48, 55), (46, 46), (52, 46)], w=2.4); c.shape('5a5054', R(21, 51, 13, 4, 2)); c.shape('e3c48f', R(50, 44, 17, 12, 2)); c.shape('8ec07c', L(2.6, (56, 44), (58, 35)), L(2.6, (60, 44), (64, 37)))
        for d in (-1, 1): px, py = 34+5*math.cos(ph)*d, 69+5*math.sin(ph)*d; c.shape('7a8f6a', L(6.4, (28, 51), (39, 56+d), (px, py-3))); c.shape('6a4a3a', R(px-4, py-2, 10, 4, 2))
        c.shape('f0c04f', R(18, 30, 22, 23, 8)); c.shape('f0c04f', L(6.4, (32, 36), (42, 42))); c.shape(SK, L(4, (42, 42), (48, 46)), E(49, 46, 3, 2.8)); fx, hy = 34, 17; c.shape(SK, R(fx-13, hy-9, 27, 24, 11)); c.shape('d9584e', E(fx, hy-6, 14.5, 8.6)); [c.pen([(fx+q, hy-13), (fx+q*1.4, hy-5)], 'f7efdf', 1.8) for q in (-6, 0, 6)]; face(c, fx+2, hy+4, 'joy', m='open'); c.shape('5a4640', E(fx+5, hy+7.6, 4.4, 1.6), line=False)
    return c.finish()

def npc2(c, kind, joy):
    """먹골 가게 주인: 0 배 아주머니, 1 만두 사장님, 2 붓글씨 할아버지, 3 꽃집 언니, 4 자전거 아저씨, 5 장미 정원사 할머니"""
    x, y = MID, 34; skin = ('f6d0a8', 'f0c49a', 'f3d0ac', 'f9dcc0', 'e9b98c', 'f4cfa8')[kind]; top = ('b9c86a', 'fbf6ea', 'e6e0d2', 'f2a9b8', 'f0c04f', '8fb0a0')[kind]
    hair = ('5a4038', '3f3840', 'e4e0e2', '8a5540', '4a4048', 'dcd6da')[kind]
    if kind == 0: c.shape(hair, *[E(x+q, y+w, 9, 8.6) for q, w in ((-20, -6), (20, -6), (-22, 6), (22, 6))])
    if kind == 3: c.shape(hair, R(x-23, y-15, 46, 48, 17))
    if kind == 5: c.shape('e9d3a0', E(x, y-12, 35, 9)); c.shape(hair, E(x-19, y+4, 7, 9), E(x+19, y+4, 7, 9))
    if kind == 2: c.shape(hair, E(x-20, y-1, 6, 10), E(x+20, y-1, 6, 10))
    c.shape(top, R(x-(22 if kind in (0, 1) else 19), 52, 44 if kind in (0, 1) else 38, 40, 11))
    if kind == 0: c.shape('fbf3e2', R(x-13, 59, 26, 34, 4)); c.pen([(x-11, 60), (x-14, 53)], w=1.4); c.pen([(x+11, 60), (x+14, 53)], w=1.4)
    if kind == 1: c.shape('d9584e', P((x-9, 53), (x+9, 53), (x, 62))); [c.fill(c.mask(E(x+6, q, 1.4, 1.4)), 'b9aea0') for q in (68, 76)]
    if kind == 2: c.shape('6f7a8a', P((x-19, 53), (x-6, 52), (x-9, 92), (x-19, 92)), P((x+19, 53), (x+6, 52), (x+9, 92), (x+19, 92))); c.pen([(x-6, 53), (x+2, 62)], w=1.6)
    if kind == 3: c.shape('6fae90', R(x-13, 60, 26, 34, 4)); [c.pen([(x+d*10, 61), (x+d*13, 53)], '6fae90', 2.4) for d in (-1, 1)]
    if kind == 4: c.shape('fbf6ea', R(x-19, 66, 38, 5)); c.pen([(x, 54), (x, 92)])
    if kind == 5: c.shape('f3e6c8', R(x-12, 60, 24, 34, 4)); star(c, x, 74, 5, 'e8566c')
    c.shape(skin, R(x-20, y-17, 40, 38, (17, 18, 15, 17, 14, 17)[kind])); c.shape(skin, E(x-20, y+3, 3.4, 4.4), E(x+20, y+3, 3.4, 4.4)); c.fill(c.mask(R(x-19, y-2, 38, 10)), skin)
    if kind == 0: c.shape(hair, *[E(x+q, y+w, 7, 6) for q, w in ((-15, -13), (-6, -17), (5, -17), (15, -13))]); c.shape('e6c56a', R(x-19, y-25, 38, 8, 4)); c.shape('e6c56a', E(x+17, y-27, 5, 4), E(x+22, y-21, 4, 5))
    if kind == 1: c.shape('fbf6ea', R(x-17, y-26, 34, 14, 3)); c.shape('fbf6ea', E(x-10, y-29, 10, 8), E(x+10, y-29, 10, 8), E(x, y-33, 11, 9)); c.fill(c.mask(R(x-15, y-26, 30, 8)), 'fbf6ea')
    if kind == 2: c.shape('4a4448', R(x-12, y-31, 24, 15, 3)); c.shape('4a4448', R(x-24, y-19, 48, 4.4, 2)); c.shape(hair, P((x-7, y+15), (x+7, y+15), (x+1, y+36)))
    if kind == 3: c.shape(hair, E(x-9, y-13, 13, 8), E(x+10, y-14, 11, 7.4)); star(c, x-19, y-13, 5, 'e8566c'); c.fill(c.mask(E(x-19, y-13, 1.6, 1.6)), 'ffe08a')
    if kind == 4: c.shape('d9584e', E(x, y-15, 22, 12)); c.shape('d9584e', R(x-22, y-14, 44, 5, 2)); [c.pen([(x+q, y-25), (x+q*1.5, y-14)], 'fbf6ea', 2.4) for q in (-7, 0, 7)]; [c.pen([(x+d*20, y-9), (x+d*10, y+20)], '5a5054', 1.4) for d in (-1, 1)]
    if kind == 5: c.shape(hair, E(x-9, y-13, 11, 5.4), E(x+9, y-13, 11, 5.4)); c.shape('f1dfb2', E(x, y-19, 20, 11)); c.shape('f1dfb2', R(x-34, y-16, 68, 5, 2.5)); c.fill(c.mask(R(x-19, y-20, 38, 4)), 'e8566c')
    yy = y-1
    for i, q in enumerate((x-9, x+9)):
        k = 1 if i == 0 else -1
        if joy or kind == 5: c.arc(q, yy+1.8, 3.8, 3.8, 200, 340, w=1.4)
        elif kind == 2: c.arc(q, yy-.6, 3.8, 2.4, 10, 170, w=1.4)
        else: c.fill(c.mask(E(q, yy, 1.8, 2.6)), INK)
        if kind == 2: c.shape('f2eef0', E(q-k*1.5, yy-7, 6.4, 2.4), line=False)
        else: c.pen([(q-4, yy-7+(k if kind == 1 else 0)), (q+4, yy-7-(k if kind == 1 else 0))], INK if kind != 5 else '8a807a', 2.4 if kind in (1, 4) else 1.4)
        if kind == 3: [c.pen([(q-k*3, yy-2), (q-k*6, yy-4)], w=1.2)]
    [c.fill(c.mask(E(q, y+8, 4, 2.6)), 'ef9a86') for q in (x-14, x+14)]; c.arc(x, y+4, 2.4, 2, -40, 200, w=1.2)
    if kind == 4: c.shape('5a4640', R(x-8, y+7, 16, 3.6, 1.6), line=False)
    if kind == 2: c.shape('f2eef0', E(x-5, y+9, 6, 2.4), E(x+5, y+9, 6, 2.4), line=False)
    mouth(c, x, y+13, LAUGH if joy else BASE, .85)
    if joy and kind in (1, 4): [(c.shape(top, L(8, (x+d*17, 60), (x+d*26, 56))), c.shape(skin, E(x+d*28, 49, 5, 4.8))) for d in (-1, 1)]
    elif kind == 0: c.shape('e6c56a', E(x+20, 68, 12, 11)); c.fill(c.mask(E(x+16, 64, 4, 3)), 'f7e3a4'); c.pen([(x+20, 58), (x+22, 52)], '7d5a3f', 2); c.shape(skin, E(x+12, 74, 4.6, 4.4))
    elif kind == 1: c.shape('d9b27c', R(x+9, 66, 26, 10, 2)); [c.shape('fffaf0', E(q, 64, 6, 4.6)) for q in (x+16, x+28)]; c.shape(skin, E(x+12, 74, 4.6, 4.4))
    elif kind == 2: c.shape('a9774f', L(3, (x+22, 80), (x+27, 50))); c.shape(INK, P((x+24, 50), (x+31, 51), (x+29, 38))); c.shape(skin, E(x+23, 72, 4.6, 4.4)); [c.fill(c.mask(E(x-15, y+12, 2.6, 1.8), E(x+11, y-3, 1.4, 1.4)), INK) if joy else None]
    elif kind == 3: [(c.pen([(x+23, 78), (x+20+q, 60)], '7fae78', 2), c.shape(z, E(x+20+q, 56-abs(q-4)*.4, 6.4, 6)), swirl(c, x+20+q, 56-abs(q-4)*.4, 4.4)) for q, z in ((-3, 'f59ab0'), (11, 'ffd36e'), (4, 'e8566c'))]; c.shape('fbf6ea', P((x+13, 66), (x+34, 66), (x+25, 86))); c.shape(skin, E(x+20, 77, 4.6, 4.4))
    elif kind == 5: c.pen([(x+18, 72), (x+31, 58)], '8d959a', 3); c.pen([(x+22, 72), (x+34, 63)], '8d959a', 3); c.shape('d9584e', L(4, (x+14, 80), (x+20, 71))); c.shape(skin, E(x+17, 75, 4.6, 4.4))
    return c.finish()

# 달리기, 제동과 방향 전환
def runner(who, i):
    """무릎이 먼저 나가고 발끝과 소매가 따라오는 전력질주."""
    c = Cel(CW*DR, CH*DR, DR); c.actor=True
    skin, sleeve, shoe = look(who); ph = i*math.tau/16; b = -(2.1 if who=='lion' else 3.65)*abs(math.sin(ph*2)); x = MID+1
    c.ear_beat=1.62*math.sin(ph*2-.3)+.55*math.cos(ph)
    c.tilt=.86*math.sin(ph*2)+.83*math.sin(ph-.7)
    c.sway=2*math.sin(ph-.6)
    c.look=(1.,.4*math.cos(ph))
    if who=='bunny': c.shape(WHITE,E(x-13,60+b,5,4.7))
    if who == 'lion': c.shape(skin, L(2.8, (x-9, 64+b), (x-20, 60+b+2*math.sin(ph*2)), (x-28, 57+b-3*math.sin(ph*2-.8)))); c.shape(MANE, E(x-30, 55+b-3*math.sin(ph*2-1.1), 4.2, 4.4))
    for d in (-1,1):
        u,v=math.sin(ph)*d,math.cos(ph)*d
        toe=x-2+u*(16 if who=='lion' else 14)
        base=SOLE-abs(u)*3-max(0,v)*12
        knee=x+u*8+max(0,v)*10
        c.shape(skin,L(6,(x-1,61+b),(knee,68+b-6*max(0,v)),(toe,base-4)))
        c.shape(shoe,L(5.3,(toe-2,base-3),(toe+4,base-3+u*1.6)))
        c.pen([(toe-3,base-1.2),(toe+5,base-1.2+u*1.6)],'a8554d',1)
        c.pen([(toe,base-5),(toe+1.5,base-3.6)],'fff8e4',1)
    top=44+b
    def swing(d):
        s=d*math.sin(ph-.31)
        ex=x-2+s*10+d*1.4
        c.shape(sleeve,L(7,(x,top+7),(ex,top+13)))
        c.shape(skin,L(5,(ex,top+13),(ex+5+s*6,top+7-s*2)))
        hand(c,ex+5+s*6,top+7-s*2,skin)
    swing(1)
    outfit(c,who,x-1,top,23,21,1)
    swing(-1)
    (lion_head if who == 'lion' else bunny_head)(c, x+6, (28 if who == 'lion' else 34)+b, 1, LAUGH, 7+2.4*math.sin(ph*2)); drop(c, x-20-(i % 4)*2, 22+(i % 4), .9); return c.finish()
def skid(who, i):
    """끼익 멈추기: 발뒤꿈치로 버티며 몸이 뒤로 젖혀진다"""
    c = Cel(CW*DR, CH*DR, DR); skin, sleeve, shoe = look(who); x = MID-(5, 3, 1)[i]; k = (1, .7, .35)[i]
    c.actor=True
    c.sx,c.sy=[(1.085,.9),(.97,1.02),(1.02,.98)][i]
    if who == 'lion': c.shape(skin, L(2.6, (x-7, 67), (x-15, 68), (x-17, 58-6*k))); c.shape(MANE, E(x-17, 55-6*k, 4, 4.4))
    for d in (0, 1): c.shape(skin, L(6.4, (x+1, 66), (x+10+7*k-d*7, 74))); c.shape(shoe, L(5.4, (x+11+7*k-d*7, 77-3*k), (x+17+7*k-d*7, 74.5-3*k)))
    c.shape(sleeve, L(6.6, (x-2, 53), (x-10, 48-3*k))); hand(c, x-14, 45-4*k, skin, -1); outfit(c, who, x, 47, 23, 22, 1); c.shape(sleeve, L(6.6, (x+1, 54), (x+11, 50-3*k))); hand(c, x+15, 48-4*k, skin)
    (lion_head if who == 'lion' else bunny_head)(c, x-1*k, 31 if who == 'lion' else 37, 1, SHOCK if i < 2 else BASE, -6*k); return c.finish()
def turning(who, i):
    """방향 바꾸기: 고개가 먼저 돌고 몸이 따라온다"""
    c = Cel(CW*DR, CH*DR, DR); skin, sleeve, shoe = look(who); x = MID; c.sx, c.sy = (.96, 1.03) if i else (1.03, .97)
    c.actor=True
    if who == 'lion': c.shape(skin, L(2.6, (x+5, 68), (x+13, 70), (x+17, 62))); c.shape(MANE, E(x+18, 59, 4, 4.4))
    for d in (-1, 1): c.shape(skin, L(6.4, (x+d*4, 66), (x+d*4, 76))); c.shape(shoe, R(x+d*4-5, SOLE-5, 10, 5, 2.3))
    c.shape(sleeve, L(6.6, (x-10, 53), (x-12, 58))); hand(c, x-12, 63, skin); c.shape(sleeve, L(6.6, (x+10, 53), (x+12, 58))); hand(c, x+12, 63, skin); outfit(c, who, x, 47, 25, 23, 0)
    (lion_head if who == 'lion' else bunny_head)(c, x+(1 if i else -1), 30 if who == 'lion' else 36, 1 if i else 0, BLINK if who == 'bunny' and not i else BASE, -3 if i else 3); return c.finish()
def idle(who, i):
    """숨쉬기 12장: 몸이 부풀고 귀와 꼬리가 한 박자 늦게 따라온다. 뒤 네 칸은 두리번"""
    c = Cel(CW*DR, CH*DR, DR); ph = i*math.tau/12; c.look = [(-1.7, 0), (1.7, 0), (0, -1.6), (0, 0)][i-12] if i >= 12 else (0, 0); c.sway = 0 if i >= 12 else 3*math.sin(ph-.9); c.tilt = c.look[0]*1.1
    return hero(who, 0, 8, BLINK if i == 15 else BASE, c=c, squash=(1+.018*math.sin(ph), 1-.022*math.sin(ph)) if i < 12 else None)
def fountain(who, i):
    """눈물 분수"""
    c = Cel(CW*DR, CH*DR, DR); hero(who, 0, 8, CRY, 'cheer', c, squash=(1.02+.02*(i % 2), .98-.02*(i % 2))); y0 = 27 if who == 'lion' else 34
    for d in (-1, 1):
        for k in range(7): u = ((k+i*.25)/7) % 1; c.shape('a9d9f0', E(MID+d*(9+22*u), y0-34*u+44*u*u*1.35, 3.2-1.1*u, 3.4-1.1*u))
    return c.a
def boil(who, i):
    """머리에서 김이 나는 화"""
    c = Cel(CW*DR, CH*DR, DR); y0 = 14 if who == 'lion' else 22
    for d in (-1, 1):
        for k in range(3): u = ((k+i/3)/3) % 1; c.shape('fffaf0', E(MID+d*(20+8*u), y0+2-9*u, 3.4+2.4*u, 3+2*u))
    hero(who, 0, 8, ROAR, 'cross', c, squash=(1+.03*(i % 2), 1-.03*(i % 2))); return c.a
def blush(who, i):
    """창피하면 발끝부터 새빨개진다"""
    a = hero(who, 0, 8, [BASE, SWEAT, SWEAT, SHOCK][i], [None, None, 'gasp', 'gasp'][i]); h = a.shape[0]; y0 = int(h*(.72, .5, .28, 0)[i]); m = (a[..., 3] > 0) & (a[..., :3].sum(2) > 230); m[:y0] = False
    f = a[..., :3].astype(np.float32); t = np.array((244, 96, 84), np.float32); f[m] = f[m]*.42+t*.58; a[..., :3] = f.astype(np.uint8); return a
def worker(kind, i):
    """가게 앞에서 일하는 이웃: 0 빗자루질, 1 만두 빚기, 2 배 진열, 3 꽃 물 주기"""
    c = Cel(CW*DR, CH*DR, DR); ph = i*math.tau/8; s = math.sin(ph); x = 30; hy = 28+.8*math.cos(ph); top = ('8a9ab8', 'fbf6ea', 'b9c86a', 'f2a9b8')[kind]
    for q in (-5, 5): c.shape(('6a6a80', '5a5a70', '7d6a52', '6d86a8')[kind], L(8, (x+q, 64), (x+q, 74))); c.shape('f7efdf', R(x+q-5, 75, 11, 5, 2.3))
    if kind == 1: c.shape('b0875a', R(34, 60, 34, 5, 1)); [c.shape('9a7448', R(q, 65, 4, 15)) for q in (38, 60)]; [c.shape('fffaf0', E(44+k*8, 57, 4.4, 3.4)) for k in range(3)]
    if kind == 2: c.shape('c39a68', R(38, 62, 30, 17, 1)); [c.shape('e6c56a', E(43+k*7, 59, 4.6, 4.4)) for k in range(4)]; [c.pen([(40, q), (66, q)], '9f7a4d') for q in (68, 74)]
    if kind == 3: [(c.shape('9fc6d6', P((q-5, 70), (q+5, 70), (q+4, 79), (q-4, 79))), c.shape('8fbf82', E(q, 66, 6, 5)), [c.shape(z, E(q+a, 62+b, 3, 2.8)) for a, b, z in ((-3, 0, 'e8566c'), (3, 0, 'f59ab0'), (0, -3, 'ffd36e'))]) for q in (48, 62)]
    c.shape(top, R(x-13, 43, 27, 25, 9))
    if kind in (1, 2, 3): c.shape(('d9584e', 'fbf3e2', '6fae90')[kind-1], R(x-4, 50, 16, 18, 3))
    if kind == 0: hx, hh = x+13+3*s, 53; bx = x+20+13*s; c.shape('a9774f', L(2.6, (x+6+2*s, 34), (bx, 70))); c.shape('d9b46a', P((bx-3, 68), (bx+3, 68), (bx+9+3*s, 80), (bx-7+3*s, 80))); [c.pen([(bx+q, 71), (bx+q*1.7+3*s, 79)], 'a98440') for q in (-2, 1, 4)]; c.shape(top, L(7, (x+2, 50), (hx-3, 54))); c.shape(SK, E(hx, hh+2, 3.2, 3)); c.shape(SK, E(x+8+2*s, 42, 3.2, 3))
    if kind == 1: [(c.shape(top, L(7, (x+2+q, 50), (x+12+q, 54+s*d))), c.shape(SK, E(x+16+q+2*s*d, 55+s*d, 3.2, 3))) for q, d in ((-2, 1), (3, -1))]; c.shape('fffaf0', E(x+18+2*s, 53, 3.6+.8*s, 3))
    if kind == 2: u = max(0, math.sin(ph)); c.shape(top, L(7, (x+2, 50), (x+12, 53-9*u))); c.shape(SK, E(x+17, 54-13*u, 3.2, 3)); c.shape('e6c56a', E(x+19, 49-13*u, 5.4, 5.2)); c.fill(c.mask(E(x+17.4, 47.4-13*u, 1.8, 1.4)), 'f7e3a4')
    if kind == 3: c.shape(top, L(7, (x+2, 50), (x+12, 51+1.6*s))); c.shape(SK, E(x+16, 52+1.6*s, 3.2, 3)); y = 48+1.6*s; c.shape('7fb0c6', R(x+14, y-6, 13, 10, 2)); c.shape('7fb0c6', P((x+26, y-1), (x+36, y-6), (x+36, y-2), (x+26, y+3))); [c.fill(c.mask(E(x+37+k*2, y+((i+k*2) % 8)*1.7, 1, 1.6)), '8fd0e8') for k in range(3)]
    fx = x+3; c.shape(SK, R(fx-14, hy-11, 29, 26, 12))
    if kind == 0: c.shape('8d8078', R(fx-15, hy-5, 6, 12, 3)); c.shape('6b8f78', E(fx, hy-9, 15, 8)); c.shape('6b8f78', R(fx+4, hy-9, 17, 3.6, 1.6)); face(c, fx+3, hy+2, 'dot', m='smile')
    if kind == 1: c.shape('4f4248', R(fx-15, hy-6, 6, 12, 3)); c.shape('fbf6ea', R(fx-13, hy-17, 27, 11, 3)); c.shape('fbf6ea', E(fx-6, hy-19, 9, 6), E(fx+7, hy-19, 9, 6)); face(c, fx+3, hy+2, 'joy', m='smile')
    if kind == 2: c.shape('5a4038', *[E(fx+q, hy+w, 6, 5.6) for q, w in ((-14, 3), (-14, -4), (-8, -10), (0, -12), (8, -10))]); c.shape('e6c56a', R(fx-13, hy-12, 27, 5, 2.4)); face(c, fx+3, hy+2, 'joy' if s > 0 else 'dot', m='open')
    if kind == 3: c.shape('8a5540', E(fx-2, hy-8, 15, 9), R(fx-17, hy-8, 9, 24, 4.5)); c.fill(c.mask(E(fx-10, hy-9, 3.4, 3.2)), 'e8566c'); face(c, fx+3, hy+2, 'dot', m='smile')
    return c.finish()
def gesture_sheet():
    global SEASON
    old=SEASON
    H,W=CH*HD,CW*HD
    sheet=np.zeros((24*H,12*W,4),np.uint8)
    for SEASON in range(3):
        for k,w in enumerate(('lion','bunny')):
            for clip in range(4):
                y=((SEASON*2+k)*4+clip)*H
                for i in range(12):
                    c=Cel(CW*DR,CH*DR,DR)
                    ph=i*math.tau/12
                    amount=math.sin(math.pi*i/11)**2
                    c.sway=4*math.sin(ph-.2)*amount
                    c.ear_beat=4*math.sin(ph*2-.4)*amount
                    c.tilt=1.8*math.sin(ph)*amount
                    c.look=(2*math.sin(ph),-.6*amount)
                    if clip<2:
                        c.sniff=1.1*amount*math.sin(ph*3)
                        c.push_up=3*amount if clip==0 else 0
                        if not k: c.gesture=(clip,amount,ph*2)
                        frame=hero(w,0,8,BLINK if i==8 else BASE,c=c,squash=(1+.02*amount,1-.025*amount))
                    elif clip==2:
                        c.pop=4*math.sin(ph)*amount
                        if SEASON==1 and k: c.pop=0
                        c.ear_beat=4*(1-amount)
                        frame=hero(w,0,8,SHOCK,'gasp',c,squash=(1+.05*math.cos(ph),1-.04*math.cos(ph)-(.065*amount if SEASON==1 else 0)))
                    else:
                        c.wet=True
                        frame=hero(w,1,i*8/12,c=c)
                    sheet[y:y+H,i*W:(i+1)*W]=settle(frame)
    SEASON=old
    Image.fromarray(sheet).save(os.path.join(OUT,'acting.png'))

def moves(tag=''):
    if not tag: gesture_sheet()
    # 한 캐릭터에 240칸. 32장짜리 6동작과 16장짜리 3동작을 20열로 접는다.
    H,W=CH*HD,CW*HD
    sheet=np.zeros((H*24,W*20,4),np.uint8)
    for k,w in enumerate(('lion','bunny')):
        def put(index,a):
            y,x=divmod(240*k+index,20)
            sheet[y*H:(y+1)*H,x*W:(x+1)*W]=settle(a)
        for i in range(32):
            for j,view in enumerate((0,1,2,1,0,2)):
                frame=runner(w,i*.5) if j==3 else hero(w,view,i*.25,diagonal=j>=4)
                put(32*j+i,frame)
        rows=[[lambda i=i: idle(w,i) for i in range(16)]]
        rows += [[lambda i=i: skid(w, i) for i in range(3)]+[lambda i=i: turning(w, i) for i in range(2)]+[lambda: hero(w, 1, 8, squash=(1.13, .82)), lambda: hero(w, 0, 8, squash=(1.13, .82))]+[lambda i=i: fountain(w, i) for i in range(4)]+[lambda i=i: boil(w, i) for i in range(3)], [lambda i=i: blush(w, i) for i in range(4)]]
        def glance():
            c = Cel(CW*DR,CH*DR,DR)
            c.look=(2.1,-.3)
            c.tilt=1.35
            return hero(w,0,8,c=c)
        rows[2].append(glance)
        # 마지막 줄의 빈 11칸: 눈꺼풀, 방향 전환, 출발 전 체중 이동, 멈춘 뒤의 귀와 갈기
        def acting(side, lid=0., tilt=0., lag=0., squash=1., look=0.):
            c=Cel(CW*DR,CH*DR,DR)
            c.lid=lid; c.sway=lag; c.tilt=tilt; c.brow=-lid
            c.ear_beat=lag*.52; c.look=(look,0)
            return hero(w,side,8,BLINK if lid==1 else BASE,c=c,squash=(1.+(1.-squash)*.63,squash))
        rows[2] += [lambda: acting(0,.56),lambda: acting(1,.56),lambda: acting(1,1),
                    lambda: acting(1,tilt=-1.8,lag=-1.2,look=-2.4),
                    lambda: acting(0,tilt=.35,look=2.1),
                    lambda: acting(1,tilt=-1.4,lag=-2.5,squash=.93,look=1.),
                    lambda: acting(1,tilt=2.2,lag=3.7,squash=.89,look=1.5),
                    lambda: acting(1,tilt=1.5,lag=-3.8,squash=.965),
                    lambda: acting(1,tilt=-.7,lag=2.3,squash=1.012),
                    lambda: acting(0,lag=-3.3,squash=.957),
                    lambda: acting(0,lag=1.7,squash=1.012)]
        for r,row in enumerate(rows):
            for i,f in enumerate(row): put(192+r*16+i,f())
    Image.fromarray(sheet).save(os.path.join(OUT, f'move{tag}.png'))

EX = [(BASE, None), (LAUGH, 'cheer'), (SHOCK, 'gasp'), (POUT, 'cross'), (SWEAT, None), (SLEEPY, None), (SPARK, 'cheer'), (EAT, 'blow')]
WILD = [(BULGE, 'cheer'), (PALE, None), (HUGE, 'cheer'), (CRY, None), (DIZZY, None), (LOVE, 'cheer'), (BLANK, None), (SMIRK, 'cross'), (ROAR, 'cheer')]          # 망가지는 표정
STRETCH = {BULGE: (.95, 1.04), HUGE: (1.05, .95), PALE: (.96, 1.0)}
def wear():
    """평소 옷까지 함께: python tools/cast.py all. 여름과 겨울 옷 판만 굽기: python tools/cast.py wear → cast_s, cast_w, cast2_, move_, bust_"""
    global SEASON, INK; keep = INK; INK = (52, 34, 42)
    if sys.argv[1:] == ['all']: main()
    for SEASON, tag in ((1, '_s'), (2, '_w')): main(tag)
    SEASON = 0; INK = keep
def folks(f, k, s, bare=()):
    global FOLK, BARE; FOLK, BARE = True, k in bare; a = f(k, s) if k is not None else f(s); FOLK = BARE = False; return a
def main(tag=''):
    global TONE; keep, TONE = TONE, pastel(.06, 1.08)
    os.makedirs(OUT, exist_ok=True); C = 10; W, H = CW*HD, CH*HD; sheet = np.zeros((H*24, W*C, 4), np.uint8)
    def put(a, col, row):
        a = settle(a); sheet[row*H:row*H+a.shape[0], col*W:col*W+a.shape[1]] = a
    for k, w in enumerate(('lion', 'bunny')):
        for r in range(3):
            for s in range(10): put(hero(w, r, s, BLINK if (s == 9 and r < 2) else BASE), s, k*5+r)
        cells = [hero(w, 0, 8, e, p) for e, p in EX]+[hero(w, 0, 8, EAT, 'blow', tick=1), hero(w, 0, 8, BASE, 'tie'), hero(w, 0, 8, BASE, 'tie', tick=1), hero(w, 0, 8, SLEEPY, 'yawn'), hero(w, 0, 8, SLEEPY, 'yawn', tick=1), hero(w, 0, 8, BASE, 'hold')]
        cells += [hero(w, 0, 8, e, p, squash=STRETCH.get(e)) for e, p in WILD[:4]]+[hero(w, 0, 8, SWEAT, None, squash=(1.12, .84))]
        for i, a in enumerate(cells): put(a, i % 10, k*5+3+i//10)
        # 20번부터: 녹음 2, 하트, 어질, 정색, 음흉, 버럭, 손 흔들기 2, 뾰로통 / 춤 4, 쪼그려 삐짐 2, 손뼉, 나눠 주기, 새까맣게, 영혼
        more = [melt(hero(w, 0, 8, SLEEPY), 0), melt(hero(w, 0, 8, SLEEPY), 1), hero(w, 0, 8, LOVE, 'cheer'), hero(w, 0, 8, DIZZY), hero(w, 0, 8, BLANK), hero(w, 0, 8, SMIRK, 'cross'), hero(w, 0, 8, ROAR, 'cheer'), hero(w, 0, 8, LAUGH, 'wave0'), hero(w, 0, 8, LAUGH, 'wave1'), hero(w, 0, 8, POUT, 'cross')]
        more += [hero(w, 0, [0, 8, 4, 8][n], LAUGH if n % 2 else HUGE, f'dance{n}') for n in range(4)]+[hero(w, 0, 8, BASE, 'tie'), hero(w, 0, 8, BASE, 'tie', tick=1), hero(w, 0, 8, LAUGH, 'five'), hero(w, 0, 8, LAUGH, 'blow'), burnt(hero(w, 0, 8, BASE)), ghost(w)]
        for i, a in enumerate(more): put(a, i % 10, 20+k*2+i//10)
    for s in range(8): put(folks(folk, 6, s), s, 18); put(dog(s % 4, s > 3), s, 19)
    for s in (3, 4, 5): put(cat(s), 4+s, 13)
    for s in (2, 3): put(keeper(s), 4+s, 14)
    for k in range(6):
        for s in range(8): put(folks(folk, k, s, (1, 4)), s, 10+k if k < 3 else 12+k)
    for s in range(2): put(keeper(s), 8+s, 10); put(folks(ladies, None, s), s*2, 13)
    for s in range(3): put(cat(s), 4+s, 13); put(umbrella(s), s*2, 14)
    Image.fromarray(sheet).save(os.path.join(OUT, f'cast{tag}.png'))
    # 세 줄씩 기본 표정, 열린 입, 둥근 입, 옆으로 벌린 입
    BW, BH, K = 225, 228, 3.675; bust = np.zeros((BH*12, BW*17, 4), np.uint8)
    for say in range(4):
        for k, w in enumerate(('lion', 'bunny')):
            for i, (e, p) in enumerate(EX+WILD):
                c = Cel(BW*OS, BH*OS, K*OS, (BW/2-MID*K)*OS, (3-(8 if w == 'lion' else 2)*K)*OS); c.say=say; c.look=(.78 if say else 0,-.24 if say==2 else 0); c.sway=(0.,.85,-.4,.4)[say]; p = 'wave0' if e in (BASE, SWEAT) else p; y = (k+say*3)*BH; bust[y:y+BH, i*BW:(i+1)*BW] = settle(hero(w, 0, 8, e, p, c))
        for i in range(12): c = Cel(BW*OS, BH*OS, 3.15*OS, (BW/2-MID*3.15)*OS, 9*OS); c.say=say; c.actor=True; y = (2+say*3)*BH; bust[y:y+BH, i*BW:(i+1)*BW] = settle(npc(c, i//2, i % 2))
    Image.fromarray(bust).save(os.path.join(OUT, f'bust{tag}.png'))
    moves(tag); town = np.zeros((H*12, W*8, 4), np.uint8); host = np.zeros((BH*4, BW*12, 4), np.uint8)      # 새 이웃과 먹골 주인
    for k in range(8):
        for s in range(8): town[k*H:(k+1)*H, s*W:(s+1)*W] = settle(folks(folk3, k, s, (1, 5, 6)))
    for k in range(4):
        for s in range(8): town[(8+k)*H:(9+k)*H, s*W:(s+1)*W] = settle(folks(worker, k, s, (3,)))
    for say in range(4):
        for i in range(12): c = Cel(BW*OS, BH*OS, 3.15*OS, (BW/2-MID*3.15)*OS, 9*OS); c.say=say; c.actor=True; host[say*BH:(say+1)*BH, i*BW:(i+1)*BW] = settle(npc2(c, i//2, i % 2))
    Image.fromarray(town).save(os.path.join(OUT, f'cast2{tag}.png'))
    if not tag: Image.fromarray(host).save(os.path.join(OUT, 'bust2.png'))
    TONE = keep; print('cast', sheet.shape, 'bust', bust.shape)

def toby():
    """토비(2.5) 굽기: python tools/cast.py toby
    둘이 키우는 강아지 토비와 살림살이를 그려 game/toon/toby.png, 자리표 game/tobycells.gd에 저장한다.
    처진 갈색 귀, 이마의 흰 줄, 까만 단추 눈, 흰 가슴털이 토비의 표시다. 칸은 TW×TH, 발바닥은 (MID, SOLE). PD는 toby.gd의 PD와 같아야 한다."""
    TW, TH, MID, SOLE, PD, COLS = 80, 66, 38, 62, 3, 12
    OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game')
    FUR, CREAM, EAR, EAR2, CHEST, DEEP, MOUTH, TONGUE = 'e9a866', 'fbe3b8', 'b8733f', 'cf8a50', 'fffaf0', 'c98444', 'b8434a', 'f29a92'
    COLLAR, TAG, COAT, COAT2 = '5f9bcb', 'ffd257', 'ffcf4d', 'f0b02f'

    def new():
        c = Cel(TW*PD*OS, TH*PD*OS, PD*OS); c.actor=True; c.lw = max(1, round(c.s*.78)); c.px, c.py = MID, SOLE; return c

    def curls(x, y, rx, ry, a0, a1, n, r):
        """가장자리에 몽글몽글한 털 뭉치"""
        return [E(x+rx*math.cos(math.radians(a0+(a1-a0)*i/(n-1))), y+ry*math.sin(math.radians(a0+(a1-a0)*i/(n-1))), r, r) for i in range(n)]

    def ear(c, x, y, d, swing=0.0, up=0.0, size=1.0):
        """처진 귀. swing 바깥으로 벌어짐, up 들림"""
        p = [(x, y), (x+d*(3.4+swing*.5), y+4-up*3), (x+d*(4.6+swing), y+10-up*9)]
        m = c.shape(EAR, L(8.6*size, *p), *[E(p[2][0]+q*2.6*size, p[2][1]+2.6-abs(q)*.6-up, 2.9*size, 2.9*size) for q in (-1, 0, 1)])
        c.fill(m & c.mask(L(4.2*size, (p[0][0]+d*1, p[0][1]+1), (p[1][0]+d*1.4, p[1][1]), (p[2][0]+d*1.4, p[2][1]-2))), EAR2)
        c.pen([(p[1][0]-d*1.4, p[1][1]+2), (p[2][0]-d*1.8, p[2][1]+1)], '8f552c', .8); c.pen([(p[1][0]+d*1.8, p[1][1]+4), (p[2][0]+d*1, p[2][1]+1.6)], '8f552c', .7)

    def eye(c, x, y, e, s=1, k=1.0):
        if e in ('base', 'talk', 'smile', 'lick', 'tilt'):
            c.fill(c.mask(E(x, y, 2.9*k, 3.3*k)), (44, 30, 40)); c.fill(c.mask(E(x-.9*k, y-1.2*k, 1.1*k, 1.2*k)), 'ffffff'); c.fill(c.mask(E(x+1.1*k, y+1.4*k, .6*k, .6*k)), 'c9b3c4')
        elif e == 'beg':                                           # 불쌍한 척: 촉촉하고 큰 눈
            c.fill(c.mask(E(x, y, 4*k, 4.4*k)), (44, 30, 40)); c.fill(c.mask(E(x-1.2*k, y-1.7*k, 1.6*k, 1.7*k)), 'ffffff'); c.fill(c.mask(E(x+1.4*k, y+1.2*k, 1*k, 1*k)), 'ffffff'); c.arc(x, y+1.6*k, 2.9*k, 2.2*k, 20, 160, '9fd3ea', 1.3)
        elif e == 'spark': c.fill(c.mask(E(x, y, 3.9*k, 4.2*k)), (44, 30, 40)); star(c, x, y, 3.3*k, 'ffe27a')
        elif e == 'love': heart(c, x, y, 4.6*k)
        elif e == 'shock': c.shape('ffffff', E(x, y, 3.9*k, 4.4*k)); c.fill(c.mask(E(x, y, 1.1*k, 1.3*k)), INK)
        elif e == 'dizzy': swirl(c, x, y, 4.2*k, turn=x)
        elif e in ('grin', 'eat'): c.arc(x, y+1.4*k, 3*k, 3*k, 200, 340, INK, 1.3)
        elif e in ('blink', 'sleep', 'bliss'): c.arc(x, y-.8*k, 2.9*k, 1.9*k, 10, 170, INK, 1.2)
        elif e == 'pout': c.fill(c.mask(E(x, y+.6, 2.1*k, 2.2*k)), (44, 30, 40)); c.pen([(x-3.4*k, y-2.2*k-s*1), (x+3.4*k, y-2.2*k+s*1)], INK, 1.3)
        elif e == 'side': c.shape('ffffff', E(x, y, 3.2*k, 3.3*k)); c.fill(c.mask(E(x+1.5*k, y+.3, 1.6*k, 2*k)), INK)

    def snout(c, x, y, e, k=1.0):
        """코와 입. (x, y)는 코 중심"""
        c.shape((58, 40, 48), E(x, y, 3.1*k, 2.3*k), line=False); c.fill(c.mask(E(x-.9*k, y-.8*k, 1*k, .6*k)), 'cdbcc6')
        m = y+3.4*k
        if e in ('talk', 'spark', 'shock', 'love'):
            g = {'talk': 1.0, 'spark': 1.15, 'shock': .8, 'love': 1.0}[e]; q = c.shape(MOUTH, E(x, m+2.2*k*g, 3.4*k*g, 3.5*k*g)); c.fill(q & c.mask(E(x, m+4.2*k*g, 2.5*k*g, 2*k*g)), TONGUE)
        elif e in ('smile', 'grin', 'tilt', 'bliss'):
            for d in (-1, 1): c.arc(x+d*2.5*k, m-1.3*k, 2.5*k, 2.3*k, 10, 170, INK, 1.1)
            if e != 'tilt':
                q = c.shape(TONGUE, R(x-1.9*k, m+.6*k, 3.8*k, 5.4*k, 1.9*k)); c.pen([(x, m+1.8*k), (x, m+4*k)], 'd9736f', .8)
        elif e == 'lick': c.arc(x, m-1.4*k, 4.4*k, 2.6*k, 15, 165, INK, 1.1); c.shape(TONGUE, P((x+1.2*k, m), (x+4.8*k, m-.6*k), (x+5.8*k, m-3.6*k), (x+3.4*k, m-3.4*k)))
        elif e == 'eat': c.arc(x, m+.4*k, 2.2*k, 1.5*k, -100, 260, INK, 1.1)
        elif e == 'pout': c.arc(x, m+2.6*k, 2.9*k, 2.2*k, 205, 335, INK, 1.2)
        elif e == 'sleep': c.arc(x, m-1.2*k, 3*k, 1.8*k, 20, 160, INK, 1.1)
        elif e == 'beg': c.pen([(x-2.8*k, m+1), (x-1.2*k, m-.1), (x, m+.9), (x+1.2*k, m-.1), (x+2.8*k, m+1)], INK, 1.1)
        else:
            for d in (-1, 1): c.arc(x+d*2.1*k, m-1.3*k, 2.1*k, 1.9*k, 10, 170, INK, 1.1)

    def head(c, x, y, e='base', swing=0.0, up=0.0, tilt=0.0, wet=False, hood=False, cheek=True):
        """앞에서 본 머리. tilt는 갸우뚱(도)"""
        keep = (c.sq,); th = math.radians(tilt); old = c.pt; sq0 = c.sq
        if tilt:
            def turn(px, py): dx, dy = px-x, py-(y+8); return x+dx*math.cos(th)-dy*math.sin(th), y+8+dx*math.sin(th)+dy*math.cos(th)
            c.sq = lambda px, py: sq0(*turn(px, py))
        if hood: c.shape(COAT, E(x, y-1.5, 18.4, 17.2), *([] if wet else []))
        top = [] if wet else [E(x+q*4.6, y-12.4+abs(q)*1.1, 3.6, 3.8) for q in (-1.4, -.4, .6, 1.5)]
        m = c.shape(FUR, E(x, y-1, 15.6, 13.2), E(x, y+4, 14.6, 10.4), *top)
        c.fill(m & c.mask(E(x-7.6, y-4.6, 6, 6.6), E(x+7.6, y-4.6, 6, 6.6)), 'f0bb7c')                         # 눈두덩의 밝은 털
        c.fill(m & c.mask(P((x-2.2, y-17), (x+2.2, y-17), (x+1.7, y-6), (x, y-1.4), (x-1.7, y-6)), E(x, y-12.5, 3, 4)), CHEST)     # 이마의 흰 줄
        c.fill(m & c.mask(E(x, y+7.2, 9.4, 6.8), E(x-6.6, y+8, 5, 4.6), E(x+6.6, y+8, 5, 4.6)), CREAM)
        if e != 'shock':
            for d in (-1, 1): c.fill(m & c.mask(E(x+d*7, y-6.4-(1.6 if e in ('spark', 'love') else 0), 1.9, 1.1)), CREAM)
        for d, a in ((-1, (-9.6, -11)), (1, (9.6, -11))): c.pen([(x+a[0], y+a[1]), (x+a[0]+d*2.4, y+a[1]+2.6)], DEEP, .9)
        if cheek and e not in ('shock',):
            for d in (-1, 1): c.fill(m & c.mask(E(x+d*10.4, y+4.4, 2.9 if e != 'pout' else 3.6, 1.9 if e != 'pout' else 2.6)), 'f2958a')
        for i, d in enumerate((-1, 1)): eye(c, x+d*6.7, y-.6, e, 1 if i == 0 else -1)
        snout(c, x, y+4, e)
        if e == 'beg':
            for d in (-1, 1): c.pen([(x+d*4.2, y-8.6), (x+d*8.8, y-6.6)], DEEP, 1.2)
        if e == 'shock': drop(c, x-17, y-3, .9)
        for d in (-1, 1): ear(c, x+d*13.2, y-6.6, d, swing, up, .92 if wet else 1)
        if hood: c.arc(x, y-1.5, 17.6, 16.4, 200, 340, COAT2, 1.6); [c.shape(COAT, E(x+d*11, y-15, 3.6, 3.4)) for d in (-1, 1)]
        c.sq = sq0

    def collar(c, x, y, w=8, tag=True):
        c.shape(COLLAR, R(x-w, y-1.8, w*2, 3.7, 1.8))
        if tag: c.shape(TAG, E(x, y+3.2, 2.2, 2.3))

    def paw(c, x, y, k=1.0, col=CREAM):
        c.shape(col, E(x, y, 3.9*k, 2.9*k)); [c.pen([(x+d*1.3*k, y+.4), (x+d*1.3*k, y+2*k)], 'c9a28a', .8) for d in (-1, 1)]

    def tail(c, x, y, w, d=1, k=1.0):
        """w -1~1로 살랑살랑"""
        a, b = (x+d*(6+w*2)*k, y-4*k), (x+d*(9+w*5)*k, y-(11-abs(w)*2)*k)
        c.shape(FUR, L(5.4*k, (x, y), a, b), E(b[0], b[1], 3.6*k, 3.8*k)); c.fill(c.mask(E(b[0]+d*.6, b[1]-1.4*k, 2*k, 2*k)), CREAM)

    def sit(e='base', wag=0.0, bob=0.0, tilt=0.0, paws='down', swing=0.0, up=0.0, coat=False, wet=False, held=None):
        c = new(); x, S = MID, SOLE; hy = 24+bob
        if not wet: tail(c, x+11, S-7, wag)
        for d in (-1, 1): c.shape(FUR, E(x+d*9.4, S-6, 6.4, 6.6)); paw(c, x+d*11.6, S-2.4, 1.02)
        b = c.shape(COAT if coat else FUR, E(x, S-11, 10.6, 11.4)); c.wash(b, 5, 14, 5)
        if not coat: c.fill(b & c.mask(E(x, S-13, 6.4, 9.4), *([] if wet else curls(x, S-13, 6, 9, 60, 120, 3, 2))), CHEST); [c.pen([(x+q, S-15+abs(q)), (x+q*.7, S-12+abs(q))], 'e3d3bf', .8) for q in (-2.4, 0, 2.4)]
        else: c.pen([(x, S-20), (x, S-1)], COAT2, 1.4); [c.shape('fffaf0', E(x-2.6, S-q, 1.1, 1.1), line=False) for q in (15, 9)]
        for d in (-1, 1):
            if paws == 'up' and d == 1: continue
            if paws == 'both': continue
            c.shape(COAT if coat else FUR, L(5.4, (x+d*4.4, S-10), (x+d*4.6, S-4))); paw(c, x+d*4.7, S-2.2, .92)
        if not wet: collar(c, x, S-20.4+bob*.6, 8.4, not coat)
        head(c, x, hy, e, swing, up, tilt, wet, coat)
        if paws == 'up': c.shape(FUR, L(5.4, (x+7, S-14), (x+13, S-19+bob))); paw(c, x+14.6, S-21+bob, .95)
        if paws == 'both': [(c.shape(FUR, L(5.2, (x+d*5, S-13), (x+d*7, S-17+bob))), paw(c, x+d*7.4, S-18.4+bob, .9)) for d in (-1, 1)]
        if held: held(c, x, hy+11)
        return c

    def side_head(c, x, y, e='base', lag=0.0, up=0.0, hood=False, wet=False):
        """오른쪽을 보는 머리"""
        if hood: c.shape(COAT, E(x-1.6, y-1.4, 15.4, 15))
        top = [E(x+q*4.4-2, y-10.6+abs(q)*1, 3.4, 3.5) for q in (-1.3, -.3, .7, 1.5)]
        m = c.shape(FUR, E(x, y, 13, 11.8), E(x+9, y+4.6, 8, 6), *top)
        c.fill(m & c.mask(E(x+10.6, y+5.6, 8.4, 5.6), E(x+4, y+8, 6, 4)), CREAM); c.fill(m & c.mask(E(x+8.6, y-9.6, 3.6, 4.4), P((x+6, y-12), (x+12.4, y-9), (x+11.6, y-.6), (x+9.4, y-1))), CHEST)
        c.fill(m & c.mask(E(x+3.8, y-6.6, 2, 1.1)), CREAM); c.fill(m & c.mask(E(x-.4, y+5, 3, 2)), 'f2958a')
        eye(c, x+4.6, y-1, e if e != 'beg' else 'beg', 1, .95); nx = x+15.6; c.shape((58, 40, 48), E(nx, y+2, 2.7, 2.3), line=False); c.fill(c.mask(E(nx-.4, y+1.2, .9, .6)), 'cdbcc6')
        if e in ('talk', 'spark', 'shock', 'love'): q = c.shape(MOUTH, P((x+6.4, y+7), (x+14.6, y+7.2), (x+11.4, y+12.4), (x+7.4, y+11))); c.fill(q & c.mask(E(x+9.6, y+11, 3, 1.8)), TONGUE)
        elif e in ('smile', 'grin'): c.arc(x+9.8, y+5.4, 4.6, 3, 20, 165, INK, 1.1); c.shape(TONGUE, L(3.6, (x+10.6, y+8.6), (x+9.8-lag*.5, y+12.6)))
        elif e == 'pout': c.arc(x+10.4, y+10, 3.4, 2.2, 200, 330, INK, 1.1)
        else: c.arc(x+10.4, y+5.6, 4, 2.6, 25, 160, INK, 1.1)
        if e == 'shock': drop(c, x-4, y-13, .9)
        ex = x-6.4; p = [(ex, y-6), (ex-1.8-lag*.5, y-up*3), (ex-2-lag*1.4, y+6.6-up*9)]
        q = c.shape(EAR, L(9.4, *p), *[E(p[2][0]+k*2.7, p[2][1]+2.6-abs(k)*.6, 3, 3) for k in (-1, 0, 1)]); c.fill(q & c.mask(L(4.4, (ex-1, y-5), (p[1][0]-1.4, p[1][1]), (p[2][0]-1.4, p[2][1]-2))), EAR2); c.pen([(p[1][0]+1.6, p[1][1]+2), (p[2][0]+1.6, p[2][1]+1)], '8f552c', .8)
        if hood: c.shape(COAT, E(x-3, y-14.6, 3.6, 3.4))

    def leg(c, x, y, fx, fy, back=False, coat=False):
        c.shape('d4934f' if back else FUR, L(5.2, (x, y), ((x+fx)/2+(1.2 if back else .6), (y+fy)/2), (fx, fy-2.6))); c.shape('eccf9f' if back else CREAM, E(fx+1, fy-2, 3.7, 2.4))

    def side(kind, i=0, e='base', coat=False, held=None, collar_=True):
        """옆모습. walk 8장, run 6장, stand, sniff, bow, flop, pee, drag"""
        c = new(); S = SOLE; x = 33
        if kind == 'walk': ph = i*math.tau/8; a = [6.2*math.sin(ph), 6.2*math.sin(ph+math.pi), 6.2*math.sin(ph+math.pi*.55), 6.2*math.sin(ph+math.pi*1.55)]; l = [max(0, 3.4*math.cos(ph+q)) for q in (0, math.pi, math.pi*.55, math.pi*1.55)]; b = -1.2*abs(math.sin(ph)); lag = 1.6*math.sin(ph*2-.8); w = .6*math.sin(ph*2)
        elif kind == 'run': ph = i*math.tau/6; g = 11*math.sin(ph); a = [-g, -g*.82, g, g*.82]; l = [max(0, 4.5*math.cos(ph+.4))]*2+[max(0, -4.5*math.cos(ph+.4))]*2; b = -4.2*abs(math.cos(ph)); lag = 5+2.4*math.sin(ph-.7); w = .2
        else: a = [0]*4; l = [0]*4; b = 0; lag = 0; w = [0, .8, -.6][int(i) % 3]
        top = S-21+b; body = R(x-15, top, 33, 14.6, 7.2)
        if kind == 'flop':                                         # 배 깔고 납작. 안 간다!
            for d in (0, 1): c.shape('d4934f' if d == 0 else FUR, L(5, (x-10, S-5), (x-21+d*2, S-2.6-(1-d)*1.4)))
            m = c.shape(FUR, R(x-17, S-13, 36, 12.4, 6)); c.fill(m & c.mask(R(x-14, S-4.6, 30, 6, 2)), CREAM); tail(c, x-15, S-9, [-.4, .5][i % 2], -1, .9)
            c.shape(FUR, L(5, (x+12, S-3.4), (x+24, S-2.8))); paw(c, x+26, S-2.6, .9); collar(c, x+13, S-12, 4, False); side_head(c, x+18, S-12.6, e, -1); return c
        if kind == 'bow':                                          # 놀자! 엉덩이만 번쩍
            tail(c, x-13, S-19, [-.9, .9][i % 2], -1); [leg(c, x-10+d*3, S-14, x-11+d*4, S, d == 0) for d in (0, 1)]
            m = c.shape(FUR, L(14, (x-8, S-14), (x+9, S-9))); c.fill(m & c.mask(L(4, (x-4, S-7.4), (x+12, S-3))), CREAM); [c.shape(FUR if d else 'd4934f', L(4.8, (x+11, S-5), (x+22+d*2, S-2.4))) for d in (0, 1)]; paw(c, x+25, S-2.4, .85); side_head(c, x+17, S-17, e, -2); return c
        if kind == 'pee':                                          # 전봇대 앞에서 한쪽 다리 번쩍
            leg(c, x-9, S-12, x-10, S, True); c.shape(FUR, L(5.6, (x-10, S-12), (x-19, S-10), (x-26, S-14))); paw(c, x-27, S-15, .9); c.shape(FUR, L(5.2, (x-12, S-20), (x-14, S-27), (x-11, S-33)), E(x-11, S-34, 3.4, 3.6))
        else:
            tail(c, x-13.5, top+4, w if kind != 'run' else -.7, -1)
            leg(c, x-9.5, S-10+b, x-9.5+a[1], S-l[1], True); leg(c, x+11, S-10+b, x+11+a[3], S-l[3], True)
        if kind == 'pee': leg(c, x+9, S-10, x+8, S, True)
        m = c.shape(COAT if coat else FUR, body, *([] if coat else curls(x+1, top+13.4, 13, 1.6, 0, 180, 6, 2.1))); c.wash(m, 7, 15, 5)
        if not coat: c.fill(m & c.mask(R(x-10, top+11.6, 24, 7, 3)), CREAM); c.fill(m & c.mask(E(x+17, top+8, 5.4, 8)), CHEST)
        else: c.pen([(x-14, top+10.4), (x+17, top+10.4)], COAT2, 1.4); c.shape('fffaf0', E(x-5, top+5, 1.2, 1.2), line=False); c.shape('fffaf0', E(x+4, top+5, 1.2, 1.2), line=False)
        if kind == 'pee': leg(c, x+12.4, S-10, x+12.6, S)
        else: leg(c, x-7, S-10+b, x-7+a[0], S-l[0]); leg(c, x+13.4, S-10+b, x+13.4+a[2], S-l[2])
        hx, hy = {'sniff': (x+22, S-15-[0, 1.5][int(i) % 2])}.get(kind, (x+18, top-6.4+(.5*lag if kind == 'walk' else 0)))
        if kind == 'sniff': c.shape(FUR, L(10, (x+13, top+5), (x+20, S-14)))
        if collar_: collar(c, x+14.6, top+3.6 if kind != 'sniff' else top+5, 4.4, False); c.shape(TAG, E(x+16, top+7.6 if kind != 'sniff' else top+9, 2, 2.1))
        side_head(c, hx, hy, e, lag, .35 if kind == 'run' else 0, coat)
        if held: held(c, hx+13, hy+8)
        return c

    def back(i, stand=False, coat=False):
        """뒷모습 걷기 4장"""
        c = new(); x, S = MID, SOLE; ph = i*math.pi/2; s = 0 if stand else math.sin(ph); b = -1.4*abs(s)
        for d in (-1, 1): c.shape(FUR, L(5.6, (x+d*5.4, S-9), (x+d*5.8, S-3-max(0, d*s)*3))); c.shape(CREAM, E(x+d*5.8, S-2.2-max(0, d*s)*3, 3.6, 2.4))
        m = c.shape(EAR, *[L(8.6, (x+d*13, 18+b), (x+d*16.4, 23+b), (x+d*17, 30+b+s*d)) for d in (-1, 1)]); c.shape(FUR, E(x, 22+b, 15, 13), *[E(x+q*4.6, 10.6+b+abs(q), 3.6, 3.8) for q in (-1.4, -.4, .6, 1.5)]); c.fill(c.mask(E(x, 11+b, 2.4, 3.4)), CHEST)
        if coat: c.shape(COAT, E(x, 20+b, 17, 15)); [c.shape(COAT, E(x+d*11, 7+b, 3.6, 3.4)) for d in (-1, 1)]
        q = c.shape(COAT if coat else FUR, E(x, S-15+b, 11.4, 11.6)); c.wash(q, 9, 14, 5); collar(c, x, S-25+b, 7.6, False); a = math.sin(ph*1+.6)*6; c.shape(FUR, L(5.2, (x, S-13+b), (x+a*.6, S-19+b), (x+a, S-24+b)), E(x+a, S-25+b, 3.4, 3.6)); c.fill(c.mask(E(x+a, S-26+b, 2, 2)), CREAM); return c

    def front(i, e='base', coat=False):
        """앞모습 걷기 4장"""
        c = new(); x, S = MID, SOLE; ph = i*math.pi/2; s = math.sin(ph); b = -1.6*abs(s); tail(c, x+7, S-14, s, 1, .8)
        for d in (-1, 1): c.shape('d4934f', L(5, (x+d*6.4, S-10), (x+d*7, S-4-max(0, -d*s)*2)))
        m = c.shape(COAT if coat else FUR, E(x, S-14+b, 10.4, 9.6)); 
        if not coat: c.fill(m & c.mask(E(x, S-15+b, 6, 8.4)), CHEST)
        for d in (-1, 1): f = S-2.2-max(0, d*s)*4; c.shape(COAT if coat else FUR, L(5.4, (x+d*4.6, S-10+b), (x+d*4.8, f-1.8))); paw(c, x+d*4.8, f, .92)
        collar(c, x, S-22+b, 8, not coat); head(c, x+s*.8, 23.6+b, e, 1.2*abs(s), 0, s*3, False, coat); return c

    def belly(i, e='bliss'):
        """벌러덩 배 보이기"""
        c = new(); x, S = 29, SOLE; k = [0, 1, -1][i % 3]; tail(c, x-15, S-8, k*.7, -1, .8)
        m = c.shape(FUR, E(x-3, S-10, 19, 10)); c.fill(m & c.mask(E(x-3, S-13.4, 14.6, 6.8)), CHEST); [c.fill(c.mask(E(x+q, S-15, .9, .7)), 'f2b5a6') for q in (-9, -2)]
        for q, d, r in ((-13, -1, 0), (-7, 1, 1), (5, -1, 1), (11, 1, 0)): f = (x+q+k*d*2.4, S-25+(2 if r else 0)-k*d*1.6); c.shape(FUR if r else 'd4934f', L(5, (x+q, S-14), f)); c.shape(CREAM, E(f[0], f[1]-1.4, 3.4, 3)); c.shape('ef9a94', E(f[0], f[1]-1.4, 1.4, 1.2), line=False)
        collar(c, x+17, S-12, 3.8, False); head(c, x+24, S-16, e, .6, .2, 66+k*4); return c

    def curl(i):
        """동그랗게 말고 자기"""
        c = new(); x, S = MID, SOLE; b = [0, -.9][i % 2]; m = c.shape(FUR, E(x-1, S-10+b*.5, 20, 10.4-b*.5), *curls(x-1, S-10, 17.6, 9, 200, 330, 7, 3.4)); c.wash(m, 11, 15, 5); c.fill(m & c.mask(E(x+3, S-4, 13, 3.4)), CREAM); c.pen([(x-15, S-6), (x-10, S-12), (x-3, S-14)], DEEP, 1)
        c.shape(FUR, L(6, (x-17, S-5), (x-8, S-2.8), (x+3, S-3))); c.shape(CREAM, E(x+4, S-3.4, 4, 3)); head(c, x+9, S-14.6+b, 'sleep', .6, 0, 7); return c

    def bath(i, e):
        """대야 속 거품 토비(아래쪽은 대야가 가린다)"""
        c = sit(e, 0, [0, 1][i % 2], 0, 'both', wet=True); x = MID
        m = c.shape('ffffff', *[E(x+q, 11+abs(q)*.4, r, r*.9) for q, r in ((-7, 4.4), (0, 5.4), (7, 4.2))], E(x+1, 5.4, 3, 2.8)); c.fill(m & c.mask(E(x-2, 9.6, 2.2, 1.8), E(x+6, 10.6, 1.4, 1.2)), 'dff1f8'); m = c.shape('ffffff', *[E(x+q, SOLE-13+(k % 2)*3, 4.8, 4.6) for k, q in enumerate((-13, -7, 0, 7, 13))]); c.fill(m & c.mask(*[E(x+q, SOLE-14, 1.8, 1.5) for q in (-12, 1, 12)]), 'dff1f8'); return c

    def shake(i):
        c = new(); x, S = MID, SOLE; d = [-1, 1][i % 2]
        for q in (-1, 1): c.shape(FUR, L(5.4, (x+q*6, S-9), (x+q*8, S-3))); paw(c, x+q*8, S-2.2, .9)
        m = c.shape(FUR, E(x+d*1.6, S-15, 11.6, 10.6), *curls(x+d*1.6, S-15, 11, 10, 0, 330, 12, 2.4)); c.fill(m & c.mask(E(x+d*1.6, S-15, 6, 8)), CHEST); head(c, x-d*2, 24, 'dizzy' if i > 1 else 'blink', 7, .9, d*13); return c

    def fluffy(i):
        """빗질하고 나면 몽글몽글 솜뭉치"""
        c = new(); x, S = MID, SOLE; tail(c, x+15, S-8, [-.6, .7][i % 2], 1, 1.1); m = c.shape(FUR, E(x, S-13, 15, 13), *curls(x, S-13, 15, 12, 0, 338, 16, 3.6)); c.fill(m & c.mask(E(x, S-12, 9, 10), *curls(x, S-12, 8, 9, 30, 150, 6, 2.6)), CHEST)
        for d in (-1, 1): paw(c, x+d*5, S-2.2, 1)
        c.shape(FUR, *curls(x, 23, 15.6, 13.4, 150, 390, 15, 3.8), E(x, 23, 15, 13)); head(c, x, 23, 'grin', 1.4, .1); star(c, x+20, 9, 3.4, 'ffe27a'); star(c, x-21, 15, 2.4, 'fffaf0'); return c

    def sock(c, x, y): m = c.shape('e8566c', L(5.4, (x, y), (x+1, y+7), (x+6, y+9))); c.fill(m & c.mask(R(x-4, y-3, 9, 2.6)), 'fffaf0'); c.fill(m & c.mask(E(x+7, y+9.6, 2.6, 2.6)), 'fffaf0')
    def ball(c, x, y): m = c.shape('c3e05a', E(x+1, y+2, 4.8, 4.8)); c.arc(x-3, y+2, 4.2, 4.6, -50, 50, 'fffaf0', 1.1); c.arc(x+5, y+2, 4.2, 4.6, 130, 230, 'fffaf0', 1.1)
    def lead_(c, x, y): c.pen([(x-7, y+1), (x-10, y+9), (x-4, y+13), (x+4, y+12), (x+10, y+6), (x+7, y)], 'd9584e', 2.6); c.shape('d9584e', E(x+11, y+8, 3.4, 4.2)); c.fill(c.mask(E(x+11, y+8, 1.5, 2.2)), CREAM)
    def fishy(c, x, y): c.shape('d98b3f', E(x+4, y, 7, 4.4), P((x-2, y), (x-7, y-4), (x-7, y+4))); c.fill(c.mask(E(x+5, y-1.4, 4.4, 1.6)), 'efb163'); c.fill(c.mask(E(x+8, y-.6, .9, .9)), INK)

    FACES = ['base', 'smile', 'blink', 'love', 'spark', 'beg', 'talk', 'sleep', 'shock', 'pout', 'lick', 'grin']
    def poses():
        """이름: 그림들. toby.gd는 이름으로만 고른다"""
        o = {'sit_'+e: [sit(e, w, 0, 0, 'down', .6 if e in ('shock', 'spark') else 0, .5 if e == 'shock' else 0) for w in ((-.9, 0, .9) if e in ('smile', 'love', 'spark', 'grin', 'base', 'talk', 'lick') else (0,))] for e in FACES}
        o['sit_pant'] = [sit('smile', w, b) for w, b in ((-.6, 0), (.6, .8))]; o['tilt'] = [sit('tilt', .2, 0, q, swing=1) for q in (-13, 13)]
        o['paw'] = [sit(e, w, b, 0, 'up') for e, w, b in (('smile', -.8, 0), ('smile', .8, -1))]; o['stand2'] = [sit('spark', w, b, 0, 'both', 1) for w, b in ((-.9, 0), (.9, -2))]
        o['walk'] = [side('walk', i*.5, 'smile') for i in range(16)]; o['run'] = [side('run', i*.5, 'grin') for i in range(12)]; o['stand'] = [side('stand', i, 'base') for i in range(3)]; o['stand_talk'] = [side('stand', i, 'talk') for i in (1, 2)]
        o['back'] = [back(i*.5) for i in range(8)]; o['front'] = [front(i*.5, 'smile') for i in range(8)]
        o['sniff'] = [side('sniff', i, 'blink') for i in range(2)]; o['bow'] = [side('bow', i, 'spark') for i in range(2)]; o['flop'] = [side('flop', i, e) for i, e in ((0, 'pout'), (1, 'pout'))]; o['flat'] = [side('flop', i, 'smile') for i in range(2)]; o['flop_talk'] = [side('flop', 0, 'talk')]; o['pee'] = [side('pee', 0, 'grin')]
        o['belly'] = [belly(i, 'bliss') for i in range(3)]; o['curl'] = [curl(i) for i in range(2)]; o['bath'] = [bath(i, e) for i, e in ((0, 'pout'), (1, 'pout'), (0, 'bliss'), (1, 'bliss'))]; o['shake'] = [shake(i) for i in range(4)]; o['fluffy'] = [fluffy(i) for i in range(2)]
        o['sock'] = [side('run', i, 'grin', held=sock) for i in np.arange(0, 6, .5)]; o['ball'] = [side('walk', i, 'grin', held=ball) for i in range(8)]; o['leash'] = [sit('spark', w, 0, held=lead_) for w in (-.9, .9)]; o['fish'] = [side('walk', i, 'grin', held=fishy) for i in range(8)]
        o['coat_sit'] = [sit('smile', 0, 0, 0, coat=True), sit('talk', 0, 0, 0, coat=True)]; o['coat_walk'] = [side('walk', i*.5, 'smile', True) for i in range(16)]; o['coat_back'] = [back(i*.5, False, True) for i in range(8)]; o['coat_front'] = [front(i*.5, 'smile', True) for i in range(8)]
        return o

    def goods():
        """토비 살림살이와 둘이 사는 흔적. 아래쪽 가운데가 자리"""
        o = {}
        def n(k, w, h): c = Cel(w*PD*OS, h*PD*OS, PD*OS); c.lw = max(1, round(c.s*.78)); o[k] = c; return c
        c = n('bowl', 34, 18); c.shape('5f9bcb', P((4, 6), (28, 6), (31, 15), (1, 15))); c.shape('b98350', E(16, 6, 12, 3.4)); [c.fill(c.mask(E(q, 5.4+(q % 3)*.4, 1.6, 1.1)), 'd9a470') for q in (8, 12, 16, 20, 24)]; heart(c, 16, 11.4, 2.2, 'fffaf0')
        c = n('bed', 74, 32); c.shape('e8877a', E(36, 19, 33, 11)); m = c.shape('fbeef0', E(36, 15, 25, 7)); c.fill(m & c.mask(E(30, 14, 13, 3.6)), 'fffaf0'); c.shape('f09a8c', P(*[(36+33*math.cos(a), 19+11*math.sin(a)) for a in np.linspace(math.pi, 0, 18)], *[(36+25*math.cos(a), 17+7*math.sin(a)) for a in np.linspace(0, math.pi, 18)])); [c.pen([(q, 25), (q+1, 28.6)], 'c96a60', .9) for q in (16, 28, 40, 52)]
        c = n('ball', 13, 13); c.shape('c3e05a', E(6, 6.4, 5, 5)); c.arc(1.6, 6.4, 4.4, 4.8, -50, 50, 'fffaf0', 1.1); c.arc(10.4, 6.4, 4.4, 4.8, 130, 230, 'fffaf0', 1.1)
        c = n('bone', 24, 12); c.shape('fff3dc', R(5, 3.6, 13, 4.4, 1), *[E(q, y, 2.7, 2.6) for q in (4.6, 18.4) for y in (3.6, 7.8)])
        c = n('treat', 14, 14); c.shape('d9904a', R(2.6, 4.6, 8.6, 4.8, 2.2)); c.pen([(5.6, 5.6), (5, 8.4)], 'b5702f', .9); c.pen([(8.4, 5.6), (7.8, 8.4)], 'b5702f', .9)
        c = n('sock', 16, 16); sock(c, 5, 4)
        c = n('duck', 18, 17); c.shape('ffd64f', E(8.6, 11, 6.8, 4.6), E(11, 5.6, 3.8, 3.7)); c.shape('f2903e', P((14, 5), (17, 6.2), (14, 7.4))); c.fill(c.mask(E(11.8, 5, .8, .9)), INK)
        c = n('shoes', 66, 15)
        for i, (x, k, a) in enumerate(((3, 11, 'fffaf0'), (15, 11, 'fffaf0'), (30, 10, 'd9584e'), (41, 10, 'd9584e'))): m = c.shape(a, R(x, 5, k, 8, 3.6), R(x+1, 2.4, k*.62, 7, 2.4)); c.fill(m & c.mask(R(x-1, 10.6, k+2, 3)), 'b9c4d6' if i < 2 else 'fbf3e2'); c.pen([(x+3, 5), (x+6, 5.6)], 'b9a99a', .9)
        [c.shape(COAT, R(q, 7.2, 5.4, 6, 2)) for q in (54, 60)]
        c = n('scribble', 46, 34); c.pen([(6, 26), (6, 14), (9, 10), (13, 14), (13, 26)], 'e8877a', 1.1); c.arc(20, 19, 5, 5, 0, 360, 'dd7f3e', 1.2); [c.pen([(20+6*math.cos(a), 19+6*math.sin(a)), (20+8.4*math.cos(a), 19+8.4*math.sin(a))], 'dd7f3e', 1) for a in np.arange(0, 6.2, .7)]; c.arc(35, 21, 4.4, 4, 0, 360, '7fae90', 1.2); c.pen([(33, 17), (32.6, 9)], '7fae90', 1.2); c.pen([(37, 17), (37.4, 9)], '7fae90', 1.2); c.pen([(4, 30), (42, 30)], 'c9a97f', 1.1); heart(c, 28, 10, 2.4, 'ee7f92')
        c = n('grow', 18, 60); c.pen([(5, 3), (5, 57)], 'b3835c', 1.3); [c.pen([(5, y), (12 if y % 2 else 10, y)], 'b3835c', 1.1) for y in range(6, 58, 5)]; c.pen([(3, 41), (15, 41)], 'e0524e', 1.4); heart(c, 14.4, 37, 1.8, 'e0524e')
        c = n('magnet0', 9, 9); star(c, 4.4, 4.6, 3.8, 'ffd257'); c = n('magnet1', 9, 9); c.shape('d98b3f', E(3.8, 4.4, 3, 1.9), P((6, 4.4), (8, 2.6), (8, 6.2)))
        c = n('photo', 15, 18); c.shape('fffdf6', R(1.6, 1.6, 11.4, 14, .6)); c.fill(c.mask(R(3, 3, 8.6, 8.4)), 'bfe0ee'); c.fill(c.mask(E(7.2, 8, 3.2, 3)), FUR); c.fill(c.mask(E(4.2, 8.6, 1.1, 2.2), E(10.2, 8.6, 1.1, 2.2)), EAR); [c.fill(c.mask(E(q, 7.4, .5, .6)), INK) for q in (6, 8.4)]; c.fill(c.mask(E(7.2, 9, .7, .5)), INK)
        c = n('note', 13, 12); c.shape('ffe38a', R(1.6, 1.4, 9.6, 8.6, .4)); [c.pen([(3.4, y), (9.4-(y > 5)*2, y)], 'b98350', .8) for y in (3.8, 5.8, 7.8)]
        c = n('mug', 14, 13); c.shape('e8877a', R(2, 3, 7.6, 8, 1.6)); c.arc(10, 6.6, 2.4, 2.4, -80, 80, INK, 1.1); c.fill(c.mask(E(5.8, 3.4, 3, .9)), '7d5a44')
        c = n('hair', 15, 8); [c.arc(3+q*2.3, 5-(q % 2), 2, 2, 190+q*20, 330+q*20, 'd9a05f', .8) for q in range(5)]
        c = n('steps', 14, 9); [c.fill(c.mask(E(x, y, 1.9, 1.6), *[E(x+d*1.7, y-2.3, .8, .9) for d in (-1, 0, 1)]), '9fb0cf') for x, y in ((3.6, 6.4), (10, 4.8))]
        c = n('coat', 24, 28); c.shape(COAT, R(4, 8, 15, 17, 4), E(11.4, 7, 6, 5.4)); c.pen([(11.4, 11), (11.4, 24)], COAT2, 1.2); c.pen([(11.4, 2), (11.4, 0)], '8d959a', 1.6)
        c = n('hand', 20, 14); c.shape('d9584e', E(9, 7, 6, 4.6)); c.fill(c.mask(E(9, 7, 3.2, 2)), '7d3a36')
        c = n('comb', 22, 13); c.shape('8fc0a8', R(2, 2.4, 17, 4.4, 2)); [c.pen([(q, 7), (q, 10.4)], '8a6040', 1.1) for q in range(8, 19, 2)]
        return o

    def bake():
        p = poses(); g = goods(); cells = [(k, i, c) for k, v in p.items() for i, c in enumerate(v)]; w, h = TW*PD, TH*PD; rows = math.ceil(len(cells)/COLS)
        ims = {k: (lambda im: im.crop(im.getbbox()))(Image.fromarray(settle((c.finish(), c.a)[1], c.em))) for k, c in g.items()}
        at = {}; x = 0; y = rows*h+4; tall = 0
        for k, im in sorted(ims.items(), key=lambda q: -q[1].height):
            if x+im.width+4 > w*COLS: x, y, tall = 0, y+tall+4, 0
            at[k] = (x, y, im.width, im.height); x += im.width+4; tall = max(tall, im.height)
        sheet = Image.new('RGBA', (w*COLS, y+tall+2)); go = {}
        for n, (k, i, c) in enumerate(cells): strokes(c, FUR, ('f6c48a', 'd08d4c'), 22, 3.6, 7); strokes(c, EAR, ('cd8a55', '98592f'), 14, 4, 8, 1.4); strokes(c, CHEST, ('efe2cc',), 14, 3.4, 9, 1.2); sheet.paste(Image.fromarray(settle(c.finish())), (n % COLS*w, n//COLS*h)); go.setdefault(k, [n, 0])[1] += 1
        for k, im in ims.items(): sheet.paste(im, at[k][:2])
        sheet.save(os.path.join(OUT, 'toon', 'toby.png'), optimize=True)
        with open(os.path.join(OUT, 'tobycells.gd'), 'w', encoding='utf8', newline='\n') as f:
            f.write('# tools/cast.py toby가 만든다. 직접 고치지 않는다. GO는 [첫 칸, 장 수], AT은 살림살이 자리.\nconst COLS=%d\nconst GO={\n' % COLS+''.join(f'"{k}":[{a},{b}],\n' for k, (a, b) in go.items())+'}\nconst AT={\n'+''.join(f'"{k}":[{v[0]},{v[1]},{v[2]},{v[3]}],\n' for k, v in sorted(at.items()))+'}\n')
        print('toby', sheet.size, len(cells), len(at))
    bake()
if __name__ == '__main__': {'toby': toby, 'wear': wear, 'all': wear}.get(''.join(sys.argv[1:2]), main)()
