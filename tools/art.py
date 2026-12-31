#!/usr/bin/env python3
"""2.2 배경 그리기: python tools/art.py  (Pillow, numpy, opencv-python 필요)
가게, 건물, 소품, 차, 나무를 인물과 같은 만화 그림체로 모두 코드로 그려 game/toon/atlas.png에 모은다.
화풍: 삐뚤한 손맛의 선, 몇 장만 툭툭 그린 벽돌, 두 단계 수채 얼룩, 바랜 색. 상호는 모두 지어낸 것이다.
밤에 빛나는 유리와 간판은 알파 250으로 표시하고 street.gd의 셰이더가 읽는다. 인물은 tools/cast.py가 맡는다."""
from PIL import Image, ImageDraw, ImageFont
import numpy as np, os, math, sys, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast
from cast import E, R, P, L, HD, OS, DR
def Cel(w, h): return cast.Cel(int(w*DR), int(h*DR), DR)      # 좌표는 그대로 두고 크게 그린 뒤 매끈하게 줄인다
cast.TONE = cast.pastel(.2, 1.16)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game')
Q = 6 / 7            # 월드 1 단위당 좌표 수. ink.gd의 GRID와 같아야 한다.
INK = (92, 70, 74)   # 배경 선은 인물보다 옅게
cast.INK = INK
LIT, LIT2, GLASS, CREAM, WOOD = 'ffe7ae', 'fff3d2', 'b9d3d6', 'f7eed9', 'b98d68'
def font(name, size): return ImageFont.truetype(os.path.join(ROOT, 'fonts', name+'.ttf'), size)

def text(c, x, y, t, col, size=22, gap=None, face='Jua', mid=True, glow=False):
    """손글씨 같은 둥근 글꼴을 번짐 없이 찍는다. gap을 주면 세로쓰기, mid면 x가 가운데"""
    im = Image.new('1', (c.w, c.h)); d = ImageDraw.Draw(im); d.fontmode = '1'; k = c.s; f = font(face, round(size*k))
    for i, s in enumerate(t if gap else [t]): d.text((x*k-(f.getlength(s)/2 if mid else 0), (y+i*(gap or 0))*k), s, fill=1, font=f)
    m = np.asarray(im); c.late.append(lambda: (c.glow if glow else c.fill)(m, col))

def paint_mul(c, m, k):
    """고른 칸의 색만 k배. k는 숫자나 화면 크기의 표"""
    q = k[m][:, None] if isinstance(k, np.ndarray) else k; c.a[m, :3] = np.clip(c.a[m, :3]*np.stack([q[:, 0]**.8, q[:, 0], q[:, 0]**1.12], 1) if isinstance(q, np.ndarray) else c.a[m, :3]*q, 0, 255).astype(np.uint8)
def grid(c): yy, xx = np.mgrid[0:c.h, 0:c.w]; return xx/c.s, yy/c.s
def rnd(a, b, seed): v = np.sin(a*127.1+b*311.7+seed*17.3)*43758.5; return v-np.floor(v)
def bricks(c, m, col, seed, n=12, w=13):
    """벽돌 한 장 한 장: 장마다 색이 조금씩 다르고, 줄눈은 옅게, 몇 장은 모서리가 깨졌다. 멀리서는 벽 색으로 보이게 약하게 한다"""
    if not m.any(): return
    x, y = grid(c); w = min(w, 13)
    r = np.floor(y/6); u = x+(r % 2)*w/2; q = np.floor(u/w); fx, fy = u-q*w, y-r*6; h = rnd(q, r, seed); k = 1+(np.round(h*3)/3-.5)*.13
    k = np.where(h > .93, k*.9, k); k = np.where((fy < 1.2) & (fx > 1.4), k*1.05, k); gap = (fx < .8) | (fy > 5.25)
    k = np.where(gap, 1.09, k); k = np.where((h < .05) & (fx < 3.2) & (fy > 3), 1.13, k); paint_mul(c, m, k)
def tiles(c, m, seed, n=8.0):
    """네모 타일: 몇 장은 반짝이고 몇 장은 갈아 끼워 색이 다르다"""
    x, y = grid(c); q, r = np.floor(x/n), np.floor(y/n); fx, fy = x-q*n, y-r*n; h = rnd(q, r, seed); k = 1+(h-.5)*.055; k = np.where(h > .95, .91, k); k = np.where((h > .55) & (fx+fy < 5.4) & (fx+fy > 3.4), k*1.06, k); k = np.where((fx < .7) | (fy < .7), .925, k); paint_mul(c, m, k)
def planks(c, m, seed, n=11.0):
    """나무 판자: 결과 옹이, 못 자국"""
    x, y = grid(c); r = np.floor(y/n); fy = y-r*n; h = rnd(r, 3, seed); k = 1+(h-.5)*.12; wave = np.sin(x*.09+h*20+np.sin(x*.021+h*9)*3)*1.7; g = np.abs((fy+wave) % 3.6-1.8); k = np.where(g < .34, k*.93, k)
    for i in range(7): cx, cy = rnd(i, 1, seed)*c.w/c.s, (np.floor(rnd(i, 2, seed)*c.h/c.s/n)+.5)*n; d = np.hypot((x-cx)/1.7, y-cy); k = np.where(d < 2.6, k*.9, k); k = np.where(d < 1.1, k*.84, k)
    k = np.where(fy < 1, .8, k); k = np.where((fy > 1) & (fy < 2), k*1.05, k); paint_mul(c, m, k)
def stucco(c, m, seed):
    """회벽: 가는 금, 덧칠 자국, 아래쪽 물때"""
    x, y = grid(c); ys = np.where(m.any(1))[0]; y0, y1 = ys[0]/c.s, ys[-1]/c.s; n = np.asarray(Image.fromarray(np.random.default_rng(seed).random((c.h//int(5*c.s)+3, c.w//int(5*c.s)+3)).astype(np.float32)).resize((c.w, c.h), Image.BICUBIC))
    k = np.where(n > .82, 1.045, np.where(n < .2, .965, 1.0)); k = k*np.where(y > y1-9-5*n, .93, 1.0); paint_mul(c, m, k); rng = np.random.default_rng(seed+5); keep = c.a.copy(); dk = tuple(int(v*.8) for v in c.a[m][0][:3])
    xs = np.where(m.any(0))[0]/c.s
    for _ in range(3):
        px, py = rng.uniform(xs[0]+10, xs[-1]-10), rng.uniform(y0+6, y0+40); pts = [(px, py)]
        for _ in range(5): px += rng.uniform(-5, 5); py += rng.uniform(3, 7); pts.append((px, py))
        c.pen(pts, dk, .9)
    c.a[~m] = keep[~m]
def drips(c, m, spots, col='8a6a50', seed=1):
    """창틀, 실외기, 간판 못에서 흘러내린 녹물과 물때"""
    keep = c.a.copy(); rng = np.random.default_rng(seed)
    for x, y, n in spots:
        for i in range(3): q = x+rng.uniform(-2.5, 2.5); k = n*rng.uniform(.4, 1); t = c.mask(P((q-1.1, y), (q+1.1, y), (q+.3, y+k), (q-.3, y+k))); c.a[t, :3] = (c.a[t, :3]*.8+np.array(cast.rgb(col))*.2).astype(np.uint8)
    c.a[~m] = keep[~m]
def worn_cloth(c, m, x, y, w, h):
    """햇볕에 바랜 천막: 위쪽이 옅고 주름과 얼룩이 있다"""
    xx, yy = grid(c); t = np.clip((yy-y)/h, 0, 1); k = 1.13-.17*t+np.where(np.abs((xx-x) % 8.4-4.2) < .5, -.06, 0); q = c.a[m, :3].astype(float); f = (.20*(1-t))[m][:, None]; c.a[m, :3] = np.clip(q*(1-f)*k[m][:, None]+np.array((250, 240, 222))*f, 0, 255).astype(np.uint8)
def shutter(c, x, y, w, h, col='b9b3a6', seed=1):
    """말아 올린 셔터와 녹"""
    m = c.shape(col, R(x, y, w, h, 1)); [c.pen([(x+1, y+q), (x+w-1, y+q)], '918a7e', .9) for q in np.arange(2.4, h, 2.6)]; drips(c, m, [(x+w*q, y, h*1.3) for q in (.08, .32, .7, .94)], 'a0522d', seed)
PANES = {}
def depth(c, x, y, w, h, seed):
    """가게 안쪽: 뒷벽과 바닥, 멀리 있는 선반, 천장 등"""
    m = c.mask(R(x, y, w, h)); c.glow(m, 'ffe9b4'); c.glow(m & c.mask(R(x, y+h*.72, w, h)), 'f0cd90'); c.glow(m & c.mask(P((x, y), (x+w*.1, y+h*.1), (x+w*.1, y+h*.72), (x, y+h))), 'f6d89c'); c.glow(m & c.mask(P((x+w, y), (x+w*.9, y+h*.1), (x+w*.9, y+h*.72), (x+w, y+h))), 'f6d89c')
    for i in range(int(w//15)): k = 6+(i*7+seed) % 9; c.glow(m & c.mask(R(x+w*.12+i*14, y+h*.72-k-6, 9, k, 1)), ('f0d09a', 'eec7a0', 'dfd3a6')[(i+seed) % 3])
    c.glow(m & c.mask(R(x+w*.1, y+h*.72-6, w*.8, 1.4)), 'd9b57c')
    for q in (.3, .72): c.glow(m & c.mask(P((x+w*q-4, y+8), (x+w*q+4, y+8), (x+w*q+17, y+h*.8), (x+w*q-17, y+h*.8))), 'fff3cc'); c.pen([(x+w*q, y), (x+w*q, y+5)], '8a7a66', .9); c.glow(m & c.mask(E(x+w*q, y+7, 5, 3)), 'fffbe6')
    c.em |= m
def sheen(c, x, y, w, h):
    """유리에 비친 비스듬한 하늘빛"""
    m = c.mask(R(x, y, w, h))
    for a, b in ((.12, .1), (.27, .04)): t = m & c.mask(P((x+w*a+h*.35, y), (x+w*(a+b)+h*.35, y), (x+w*(a+b)-h*.1, y+h), (x+w*a-h*.1, y+h))); c.a[t, :3] = (c.a[t, :3]*.72+np.array((255, 255, 255))*.28).astype(np.uint8)

def window(c, x, y, w, h, on=True, curtain=None, frame=CREAM):
    c.shape(frame, R(x-3, y-3, w+6, h+6, 1)); m = c.lit(LIT, R(x, y, w, h)) if on else c.shape(GLASS, R(x, y, w, h))
    if curtain:
        for d in (0, 1): c.fill(m & c.mask(P((x+d*w, y), (x+w/2-(1-2*d)*w*.12, y), (x+d*w+(1-2*d)*w*.2, y+h*.8), (x+d*w, y+h))), curtain)
    if on: homelife(c, m, x, y, w, h)
    c.pen([(x+w/2, y), (x+w/2, y+h-1)]); c.pen([(x, y+h*.45), (x+w-1, y+h*.45)])
    if not on: c.pen([(x+3, y+h*.36), (x+w*.3, y+3)], 'deecec', 1.4)
    c.shape(frame, R(x-5, y+h+2, w+10, 3))

LIVES = [0]
def homelife(c, m, x, y, w, h):
    """창문 너머 집 안: 밥상, 빨래 개기, 텔레비전, 창가의 고양이, 책 읽는 아이. 밤에는 불빛에 비쳐 보인다"""
    LIVES[0] += 1; k = LIVES[0] % 7; keep = c.a.copy(); em = c.em.copy(); u = w/40; X = lambda q: x+q*u; Y = lambda q: y+h-q*u; hair = ('5a4038', '3f3840', '8a5540', 'd3cdd2')
    def person(q, top, col, hc, s=1.0): c.fill(c.mask(R(X(q-5*s), Y(top-4*s), 10*u*s, 14*u, 3*u)), col); c.fill(c.mask(E(X(q), Y(top), 4.6*u*s, 4.8*u*s)), 'f4cfa8'); c.fill(c.mask(E(X(q), Y(top+2.4*s), 5*u*s, 3.2*u*s)), hc); [c.fill(c.mask(E(X(q+d), Y(top-.6*s), .6*u, .8*u)), '4a3a40') for d in (-1.6, 1.8)]
    if k == 0: person(10, 13, 'e8877a', hair[0]); person(30, 13, '7fb0d6', hair[1]); person(20, 11, 'ffd36e', hair[2], .8); c.fill(c.mask(R(X(4), Y(5), 32*u, 3*u)), 'b0875a'); [c.fill(c.mask(E(X(q), Y(6), 2.6*u, 1.4*u)), 'fffaf0') for q in (11, 20, 29)]; c.fill(c.mask(P((X(16), Y(h/u)), (X(24), Y(h/u)), (X(27), Y(h/u-5)), (X(13), Y(h/u-5)))), 'f0a04c')
    if k == 1: person(13, 14, 'b89ad6', hair[0]); c.fill(c.mask(R(X(19), Y(9), 12*u, 6*u, 1)), 'fbf6ea'); c.fill(c.mask(R(X(20), Y(12), 11*u, 3*u, 1)), '7fb0d6'); c.fill(c.mask(R(X(20), Y(15), 11*u, 3*u, 1)), 'f59ab0')
    if k == 2: c.fill(c.mask(R(X(24), Y(17), 13*u, 11*u, 1)), '4a4a5a'); c.fill(c.mask(R(X(25.4), Y(16), 10*u, 8*u, 1)), '9fd8ee'); person(11, 12, '8a9a7f', hair[3])
    if k == 3: c.fill(c.mask(E(X(20), Y(5), 7*u, 5*u), E(X(20), Y(12), 4.6*u, 4.2*u), P((X(16), Y(13)), (X(16.6), Y(19)), (X(19.6), Y(15.4))), P((X(24), Y(13)), (X(23.4), Y(19)), (X(20.4), Y(15.4)))), 'f0a04c'); [c.fill(c.mask(E(X(q), Y(12), .7*u, .9*u)), '4a3a40') for q in (18, 22)]
    if k == 4: person(20, 12, '8fc08a', hair[1]); c.fill(c.mask(P((X(13), Y(8)), (X(20), Y(6.4)), (X(27), Y(8)), (X(27), Y(2)), (X(20), Y(.6)), (X(13), Y(2)))), 'fbf6ea'); c.pen([(X(20), Y(6.4)), (X(20), Y(1))], 'c9bfae')
    out = ~m; c.a[out] = keep[out]; c.em[:] = em
def ac(c, x, y):
    c.shape('ece6d8', R(x, y, 24, 17, 2)); c.shape('d5cfc2', E(x+9, y+8.5, 5.6, 5.6)); c.arc(x+9, y+8.5, 3, 3, 0, 270); [c.pen([(x+18, y+q), (x+21, y+q)]) for q in (5, 8, 11)]
def pot(c, x, y, leaf='8fa973', bloom=None, s=1.0):
    c.shape(leaf, E(x-4*s, y-15*s, 6*s, 6*s), E(x+4*s, y-16*s, 6*s, 6*s), E(x, y-20*s, 6*s, 6*s))
    if bloom: [c.fill(c.mask(E(x+a*s, y+b*s, 2, 2)), bloom) for a, b in ((-5, -17), (3, -21), (6, -14), (-1, -13))]
    c.shape('c98263', P((x-7*s, y-10*s), (x+7*s, y-10*s), (x+5*s, y), (x-5*s, y)))
def awning(c, x, y, w, h, a, b, n=None):
    n = n or max(5, round(w/17)); k = w/n
    c.shape(a, P((x+5, y), (x+w-5, y), (x+w, y+h), (x, y+h)), *[E(x+k*(i+.5), y+h, k/2, 4.5) for i in range(n)])
    m = c.mask(P((x+5, y), (x+w-5, y), (x+w, y+h), (x, y+h)), *[E(x+k*(i+.5), y+h, k/2, 4.5) for i in range(n)])
    for i in range(0, n, 2): c.fill(m & c.mask(P((x+5+(w-10)/n*i, y), (x+5+(w-10)/n*(i+1), y), (x+k*(i+1), y+h+6), (x+k*i, y+h+6))), b)
    for i in range(n): c.arc(x+k*(i+.5), y+h, k/2, 4.5, 0, 180)
def door(c, x, y, w, h, col, on=True):
    c.shape(col, R(x, y, w, h, 1)); (c.lit(LIT, R(x+5, y+6, w-10, h*.48, 1)) if on else c.shape(GLASS, R(x+5, y+6, w-10, h*.48, 1))); c.shape('f0d37c', E(x+w-6, y+h*.66, 1.8, 1.8))
def giwa(c, x, y, w, h, col='7d858c'):
    c.shape(col, P((x+14, y), (x+w-14, y), (x+w, y+h), (x, y+h))); [c.arc(q, y+h, 5, 5, 180, 360, '626a72') for q in range(int(x)+6, int(x+w)-3, 11)]
    [c.pen([(q, y+3), (q+(q-x-w/2)*.09, y+h-6)], '6b737b') for q in range(int(x)+20, int(x+w)-14, 16)]; c.shape('8f979d', R(x+10, y-4, w-20, 6, 3))
def vsign(c, x, y, t, bg, fg, w=19, on=True):
    h = len(t)*16+8; c.pen([(x-6, y+8), (x, y+8)], w=2); (c.lit if on else c.shape)(bg, R(x, y, w, h, 2)); text(c, x+w/2, y+2, t, fg, 15, 16, glow=on)

# ------------------------------------------------ 진열창 안쪽
def d_laundry(c, x, y, w, h):
    for i in range(3): c.shape('f4f0e6', R(x+6+i*25, y+h-30, 23, 29, 2)); c.shape('9fc0cc', E(x+17.5+i*25, y+h-14, 7.6, 7.6)); c.arc(x+17.5+i*25, y+h-14, 4.6, 4.6, 200, 330, 'e4f0f2'); c.pen([(x+9+i*25, y+h-26), (x+15+i*25, y+h-26)])
    c.pen([(x+4, y+9), (x+w-5, y+9)]); [c.shape(q, P((x+10+i*17, y+10), (x+22+i*17, y+10), (x+24+i*17, y+31), (x+8+i*17, y+31))) for i, q in enumerate(('fbf6ea', 'a9c4d9', 'fbf6ea', 'e8b7a6')) if x+24+i*17 < x+w]
def d_cafe(c, x, y, w, h):
    c.shape('a9744f', E(x+w*.5, y+h-20, 24, 5)); c.shape('a9744f', R(x+w*.5-2, y+h-17, 4, 17)); [c.shape('fbf6ea', R(x+w*.5+q, y+h-31, 10, 9, 3)) for q in (-16, 5)]
    for q in (-11, 10): c.pen([(x+w*.5+q, y+h-35), (x+w*.5+q+2, y+h-39), (x+w*.5+q, y+h-43)], 'fffdf4')
    c.pen([(x+w*.5, y), (x+w*.5, y+12)]); c.shape('e59a5c', P((x+w*.5-13, y+22), (x+w*.5-6, y+12), (x+w*.5+6, y+12), (x+w*.5+13, y+22)))
def d_snack(c, x, y, w, h):
    c.shape('c9cdc9', R(x+2, y+h-24, w-4, 24)); c.shape('d9573f', R(x+7, y+h-29, 36, 8, 2)); [c.fill(c.mask(R(x+q, y+h-28, 6, 3, 1)), 'f8d9b8') for q in (10, 20, 31)]; c.shape('e9c46a', R(x+49, y+h-29, 26, 8, 2)); [c.pen([(x+q, y+h-29), (x+q, y+h-37)], 'c79a5c', 1.6) for q in (54, 61, 68)]
    for i, t in enumerate(('떡볶이', '김밥', '순대', '어묵')): c.shape('fbf6ea', R(x+5+i*19, y+4, 15, 38)); text(c, x+12.5+i*19, y+4, t, 'b8443a', 12, 11, 'Gaegu')
def d_pharm(c, x, y, w, h):
    for r in range(3): c.pen([(x, y+18+r*18), (x+w, y+18+r*18)], 'c9b98f', 2); [c.fill(c.mask(R(x+4+i*9, y+8+r*18+(i*5+r) % 4, 6, 10-(i*5+r) % 4)), ('e98f7f', '8fb7a3', 'f2cf7c', 'a9bfd9')[(i+r*2) % 4]) for i in range(int(w//9))]
    c.shape('4f9a78', R(x+w*.5-5, y+10, 10, 32), R(x+w*.5-16, y+21, 32, 10), line=False)
def d_fruit(c, x, y, w, h):
    d_pharm.__wrapped__(c, x, y, w, h) if hasattr(d_pharm, '__wrapped__') else [c.pen([(x, y+16+r*15), (x+w, y+16+r*15)], 'c9b98f', 2) for r in range(2)]
    for i, q in enumerate(('e9824a', 'd9534a', 'f0c04f')):
        u = x+2+i*(w/3); [c.shape(q, E(u+5+j*7, y+h-22-(j % 2)*3, 4.6, 4.6)) for j in range(3)]; c.shape('c39a68', R(u, y+h-18, w/3-3, 17)); c.pen([(u+2, y+h-9), (u+w/3-6, y+h-9)], '9f7a4d')
def d_photo(c, x, y, w, h):
    for i, (a, b, s, t) in enumerate(((6, 8, 24, 30), (36, 5, 18, 22), (60, 9, 22, 28), (37, 33, 17, 21))):
        if a+s < w: c.shape('fbf6ea', R(x+a, y+b, s, t)); c.fill(c.mask(R(x+a+3, y+b+3, s-6, t-6)), ('a9c7c9', 'e9bf9a', 'c9d3a4', 'e3a99c')[i]); c.fill(c.mask(E(x+a+s/2, y+b+t*.45, 3.4, 3.8), E(x+a+s/2, y+b+t*.8, 5.5, 4)), '8a6a5a')
def d_barber(c, x, y, w, h):
    for q in (18, 56): c.shape('d4e6e6', R(x+q-11, y+6, 24, 26, 3)); c.shape('c9574c', R(x+q-7, y+h-34, 14, 16, 3)); c.shape('c9574c', R(x+q-9, y+h-20, 18, 6, 2)); c.shape('a9a9a6', R(x+q-2, y+h-14, 4, 13))
def d_books(c, x, y, w, h):
    for r in range(3):
        yy = y+20+r*21; u = x+3; i = 0
        while u < x+w-8: k = 5+(i*7+r*3) % 4; c.fill(c.mask(R(u, yy-14+(i*3+r) % 4, k-1, 14-(i*3+r) % 4)), ('c9705c', '7f9fae', 'd9b264', '86a284', 'a987a6', 'efe3c6')[(i+r*2) % 6]); u += k; i += 1
        c.pen([(x, yy), (x+w, yy)], 'a9774f', 2)
def d_store(c, x, y, w, h):
    c.lit(LIT2, R(x, y, w, h)); 
    for r in range(3): c.pen([(x, y+19+r*17), (x+w, y+19+r*17)], 'b9b4a6', 2); [c.fill(c.mask(R(x+4+i*8, y+9+r*17, 5, 9)), ('e8877a', '8cc0a9', 'f2cd72', '9dbbdc', 'f7f0e2')[(i*3+r) % 5]) for i in range(int(w//8))]
    c.shape('8d857c', R(x, y+h-15, w, 4)); [c.shape('e8a25a', R(x+q, y+h-22, 13, 5, 2)) for q in (12, 44, 74) if q+13 < w]; [c.pen([(x+q+6, y+h-11), (x+q+6, y+h-1)], w=2) for q in (12, 44, 74) if q+13 < w]
def d_estate(c, x, y, w, h):
    [c.shape('fbf6ea', R(x+4+i*17, y+15+r*19, 14, 15)) for r in range(2) for i in range(int((w-6)//17))]; [c.fill(c.mask(R(x+6+i*17, y+18+r*19, 10, 5)), ('9fc0cc', 'e3a99c', 'c9d3a4')[(i+r) % 3]) for r in range(2) for i in range(int((w-6)//17))]
    text(c, x+w/2, y-1, '전세 월세', 'c0483c', 14); text(c, x+w/2, y+h-16, '친절 상담', '53718c', 13)
def d_paper(c, x, y, w, h):
    d_books(c, x, y+2, w, h); c.shape('8fbcc9', E(x+w-16, y+h-14, 9, 9)); c.arc(x+w-16, y+h-14, 5, 8, 0, 360, 'd4e6e6'); [c.shape(q, P((x+8+i*15, y+h-17), (x+20+i*15, y+h-17), (x+18+i*15, y+h-1), (x+10+i*15, y+h-1))) for i, q in enumerate(('e8a0a4', 'f2cd72', '9ccab0'))]
def d_bread(c, x, y, w, h):
    for r in range(2):
        yy = y+30+r*24; c.pen([(x, yy), (x+w, yy)], 'a9774f', 2)
        for i in range(int((w-8)//18)): c.shape(('d99a55', 'e6b46d', 'c98544')[(i+r) % 3], E(x+13+i*18, yy-5, 7.4, 5)); c.pen([(x+9+i*18, yy-7), (x+12+i*18, yy-4)], 'a86a35'); c.pen([(x+14+i*18, yy-8), (x+17+i*18, yy-5)], 'a86a35')

SHOPS = {  # 이름: 벽, 벽종류, 지붕, 간판(글, 바탕, 글자), 차양(두 색), 진열, 문색, 세로간판, 옵션
 0: ('d8dfe0','tile','flat',('우리세탁','5f8fb0','fbf6ea'),('6f9fbf','f7f1e2'),d_laundry,'5f8096',('세탁','f7f1e2','4f7f9f')),
 1: ('c9a588','wood','giwa',('봄날다방','7d5a4a','f8e6c0'),('efe0c0','d9b98f'),d_cafe,'8a5f48',('다방','f3d9a0','8a4f3c')),
 2: ('ead3b8','brick','flat',('대흥분식','c9483d','fff2cf'),('d9584e','f7f1e2'),d_snack,'a86a4a',('떡볶이','ffe08a','b8392f')),
 3: ('eee8da','tile','flat',('미소약국','fbf6ea','4f9a78'),('6fae90','f7f1e2'),d_pharm,'7fa596',('약','fbf6ea','c9483d')),
 4: ('cfe0cd','stucco','flat',('은하슈퍼','fbf6ea','3f7f6a'),('6fae90','f7f1e2'),d_fruit,'8a7a5f',None),
 5: ('b98078','brick','flat',('동네사진관','f7ead0','6f4a44'),None,d_photo,'7d5349',('사진','f7ead0','6f4a44')),
 6: ('a9bfd2','tile','flat',('서울이발','fbf6ea','3f6890'),('6f93b5','f7f1e2'),d_barber,'5f7890',None),
 8: ('c3cdb4','wood','giwa',('작은책방','6f8468','f8f0d8'),('8fa583','f3ead2'),d_books,'6f7f5c',None),
 9: ('e3ebe6','tile','flat',('별빛 편의점','4f9aa0','fff6d8'),None,d_store,'a9cfd0',('24시','ffd76a','b8392f')),
 10: ('efe3c6','stucco','giwa',('대흥부동산','f0c04f','5a4436'),('8a9a7f','f3ead2'),d_estate,'8a6f52',('부동산','fbf6ea','c9483d')),
 11: ('f3dfc0','stucco','flat',('종이꽃 문구','f3b9b4','8a4150'),('ee9f9f','fbf3e4'),d_paper,'c0808a',('문구','fff3d2','c0586a')),
 13: ('efd3a6','brick','red',('달빛빵집','fbeed0','9a5a35'),('e39a55','fbf3e4'),d_bread,'a86f45',('빵','fff3d2','b8703a')),
}
FACADES = [[1,0,254,265],[1,4,251,254],[0,3,262,252],[1,5,249,267],[0,0,262,277],[0,1,249,291],[0,2,253,269],[1,3,255,313],[1,2,249,253],[0,4,257,248],[2,0,260,274],[0,5,249,260],[2,2,251,309],[1,1,251,244],[2,3,260,260],[2,1,256,331],[2,4,271,276],[2,5,254,357]]

def terrace(j):
    """옥상 뒷줄. 앞줄의 난간과 따로 그려 카메라를 따라 움직인다."""
    c=Cel(202,64)
    c.shape('847c8b',R(3,32,196,13))
    c.shape('eee0c3',R(2,31,198,4))
    c.fill(c.mask(R(4,42,194,22)), ['88afa3','c2a697','a8b5bd','b7a09a','88a094','aea5a6'][j])
    for x in range(5,198,24): c.pen([(x,42),(x-9,63)],'756574',.5)
    c.pen([(4,46),(198,46)],'f3d7b5',1.1)
    q=20+(j*53)%110
    c.fill(c.mask(P((q-3,50),(q+54,49),(q+78,61),(q+12,61))),'76697b')
    if j%3==0:
        c.shape('b97354',R(q,15,39,35,5))
        c.shape('d69060',E(q+19,16,20,5))
        c.shape('f4d7b2',R(q+10,7,18,6,2))
        for y in [22,32,43]:
            c.pen([(q,y),(q+14,y+2),(q+39,y)],'694e5c',1.6)
            c.pen([(q+1,y-1),(q+14,y+1)],'ffd281',.8)
        c.pen([(q+6,20),(q+6,46)],'ffc984',1.4)
        c.pen([(q+38,41),(q+48,41),(q+48,56),(q+65,56)],'665662',3)
    elif j%3==1:
        for i in range(2):
            x=q+i*30
            c.shape('938492',P((x,29),(x+6,24),(x+31,24),(x+26,29)))
            c.shape('796e7b',P((x+25,29),(x+31,24),(x+31,44),(x+25,49)))
            ac(c,x,29)
        c.pen([(q+55,49),(q+60,53),(q+87,53)],'eee0c3',2)
    else:
        c.shape('c98a70',R(q,18,49,33))
        c.shape('816479',P((q+49,18),(q+60,12),(q+60,44),(q+49,51)))
        c.shape('f9daab',P((q-3,18),(q+9,11),(q+62,11),(q+52,18)))
        c.shape('60798a',R(q+6,23,16,28))
        c.shape('c6dce0',R(q+28,24,15,13))
        c.pen([(q+35,24),(q+35,37)],'70627b',1.2)
    u=166 if q<80 else 25
    for x in (u,u+16):
        c.pen([(x,48),(x,7+x%9)],'5a5369',1.2)
        for k in [0,4,8]: c.pen([(x-5,6+x%9+k),(x+6,9+x%9+k)],'645768',.9)
    c.pen([(u,25),(u+8,34),(u+16,26),(u+23,45)],'796677',.8)
    for i in range(3): pot(c,u-11+13*i,55-i,bloom=['f6d77d','ed8a6c','f7e3cc'][i],s=.73)
    c.wobble(j+16)
    return c.image()

def facade_wash(rgb, fg, luma, seed):
    # 넓은 붓 자국 몇 번과 지붕 밑, 오른쪽 벽의 옅은 갈색 그늘. 차가운 색을 섞으면 문과 벽돌이 남색으로 변하므로 쓰지 않는다.
    h,w=fg.shape
    rng=np.random.default_rng(702+seed)
    y,x=np.ogrid[:h,:w]
    wet=cv2.resize(rng.normal(size=(12,8)).astype('f'),(w,h),interpolation=cv2.INTER_CUBIC)
    field=x/w+.41*y/h+.033*wet
    light=np.clip(1.-field*1.7,0,1)
    cool=np.clip((field-.66)*2.4,0,1)
    shadow=((y/h<.14+.05*x/w) | (x/w>.90+.02*wet)) & (y/h>.082)
    wash=(np.round(1.8*wet)*2.3)[...,None]
    pigment=light[...,None]*[16,11,3]-cool[...,None]*[15,16,14]-shadow[...,None]*[20,20,17]
    rgb+=((luma>90)&fg)[...,None]*(pigment+wash)

def afternoon(im, name):
    """빛 바랜 지붕과 살짝 어긋난 색면. 밤 전등의 알파(250)는 그대로 둔다."""
    a = np.array(im)
    h, w = a.shape[:2]
    bright = a[...,3] == 250
    fg = a[...,3] > 200
    rgb = a[...,:3].astype(np.float32)
    luma = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY)
    y, x = np.ogrid[:h, :w]
    if name.startswith('tower'):
        rgb += (np.array([213,211,222])-rgb)*(.19+.26*y[...,None]/h)
    elif name.startswith(('shop','prop','tree','gink','zelk','pine','plane','rose','clinic','stone','cart','stairs','house')):
        # 안료가 고이는 곳은 넓은 색면만. 글자와 야간 광원은 건드리지 않는다.
        rng = np.random.default_rng(sum(map(ord,name)))
        paper = cv2.resize(rng.normal(0,1,(h//16+2,w//32+2)).astype('f'),(w,h),interpolation=cv2.INTER_CUBIC)
        dry = cv2.resize(rng.normal(0,1,(h//5+2,w//15+2)).astype('f'),(w,h),interpolation=cv2.INTER_LINEAR)
        wash = np.where(paper+.32*dry>.6,1.,np.where(paper+.26*dry<-.5,-1.,0.))
        band = .7*x/w+.56*y/h+.026*paper
        strength = ((luma>102)&fg&~bright)[...,None]
        rgb += strength*(wash[...,None]*[5,5,4] + np.where((band<.45)[...,None],[9,6,1],
                     np.where((band>.89)[...,None],[-14,-14,-10],[0,0,0])))
        # 아래쪽 처마와 난간의 짧은 그림자
        ink = (fg & (luma<100)).astype(np.uint8)
        shade = cv2.dilate(ink, np.ones((7,4),np.uint8),anchor=(3,6))
        rgb -= strength*shade[...,None]*[12,12,9]
    else:
        return im
    if name.startswith('shop'): facade_wash(rgb,fg&~bright,luma,int(name[4:]))
    a[...,:3] = np.clip(rgb,0,255)
    return Image.fromarray(a)

def rooftop(c, x, rt, w, j):
    mid = x+w*.5
    if j%3 != 1:
        # 오래된 TV 안테나와 인입선
        ax = x+w*(.28 if j%2 else .73)
        c.pen([(ax,rt+1),(ax,3)],'665968',1.5)
        c.pen([(ax-15,6),(ax+14,4)],'635769',1.2)
        for b in range(-11,13,5):
            c.pen([(ax+b-2,2-b*.06),(ax+b+2,9-b*.06)],'725d65',.92)
        c.pen([(ax,7),(ax-3,13),(ax+1,rt-2)],'77677a',.8)
    for dy in (0,3):
        c.pen([(x+w*i/24,rt-5+dy+math.sin(i*math.pi/24)*(7+j%5)) for i in range(25)],'615561',.83)
    # 응축수 배관, 벽면 고정쇠와 타공 그릴
    ox = mid+7
    for dx,col in ((1.4,'896f67'),(0,'f0e6ce')):
        c.pen([(ox+dx,rt+34),(ox+dx,rt+17),(ox-3+dx,rt+14),(mid-12+dx,rt+14)],col,2)
    c.pen([(ox-2,rt+23),(ox+3,rt+23)],'967d79',1.4)
    c.shape('afa695',R(mid-15,rt+48,30,3,1))
    c.pen([(mid-12,rt+51),(mid-12,rt+56),(mid-6,rt+51)],'776572',1.6)
    c.pen([(mid+12,rt+51),(mid+12,rt+56),(mid+6,rt+51)],'776572',1.6)
    paint_mul(c, c.mask(P((x,rt+4),(x+w,rt+4),(x+w,rt+11),(x+5,rt+8))), .86)

def shop(j, w, h):
    wall, kind, roof, sign, awn, disp, dcol, vert = SHOPS[j]; c = Cel(w+2, h); base = h-1; x, bw = 7, w-26 if vert else w-14
    rt = 20 if roof == 'flat' else 30; m = c.shape(wall, R(x, rt, bw, base-rt)); dk = tuple(max(0, q-24) for q in cast.rgb(wall))
    c.wash(m, j, 30, 7)
    if kind == 'brick': bricks(c, m & c.mask(R(x, rt, bw, 74)), dk, j, 16)
    if kind == 'tile': tiles(c, m, j+3)
    if kind == 'wood': planks(c, m, j+1)
    if kind == 'stucco': stucco(c, m, j+2)
    drips(c, m, [(x+20, rt+56, 20), (x+58, rt+56, 14), (x+bw-60, rt+56, 18), (x+bw/2, rt+38, 26), (x+bw/2+9, rt+38, 18)], '8a6a50', j)
    if roof == 'flat':
        c.shape(CREAM, R(x-3, rt-5, bw+6, 8, 1)); [c.pen([(q, rt-14), (q, rt-6)], w=1.4) for q in range(x+6, x+bw, 13)]; c.pen([(x+4, rt-14), (x+bw-4, rt-14)], w=1.6)
        if j % 2: c.shape('7fa3bf', R(x+16, 1, 32, 15, 4)); c.pen([(x+18, 8), (x+45, 8)], '6187a4')
        else: pot(c, x+24, rt-5, bloom='e8877a', s=.8); pot(c, x+42, rt-5, s=.7)
    else: giwa(c, 1, 5, bw+13, 28, '7d858c' if roof == 'giwa' else 'c9705c')
    rooftop(c, x, rt, bw, j)
    wy = rt+14; ww = 40
    for i, u in enumerate((x+18, x+bw-60)):
        # 창틀과 벽 사이의 깊이, 빗물이 흘러내린 돌턱
        paint_mul(c,m & c.mask(P((u-2,wy),(u+ww,wy),(u+ww+9,wy+7),(u+ww+9,wy+42),(u+4,wy+42),(u-2,wy+36))),.75)
        c.shape('c29978',R(u-3,wy+34,ww+6,4))
        c.pen([(u-3,wy+35),(u+ww+2,wy+35)],'ffefbe',1.6)
        window(c, u, wy, ww, 34, (j+i) % 3 != 0, ('fbf6ea', 'f1c9b4', 'cfdcc4')[(j+i) % 3])
        if (j+i) % 4 == 1: c.pen([(u-6, wy+44), (u+ww+6, wy+44)], w=1.4); [c.shape(q, R(u+2+k*13, wy+44, 11, 15, 1)) for k, q in enumerate(('fbf6ea', 'e8a79c', 'a9c4d9'))]
        if (j+i) % 4 == 2: [pot(c, u+7+k*14, wy+37, bloom=('e8877a', 'f2cd72')[k % 2], s=.55) for k in range(3)]
        if (j+i)%3 == 0:
            for a in range(2,19,3):
                c.pen([(u+a,wy+1),(u+a,wy+33)],'acb9bc',.53)
            for b in range(2,33,4):
                c.pen([(u+1,wy+b),(u+19,wy+b)],'a6b6b6',.55)
    ac(c, x+bw/2-12, wy+18)
    for f in range(5):
        c.arc(x+bw/2-3, wy+26.5, 4, 4, f*72, f*72+40, '978782', 1.4)
    sy = wy+56; fy = sy+31
    c.shape('735463',P((x-2,sy),(x+3,sy-5),(x+bw+5,sy-5),(x+bw+2,sy+31),(x,sy+34)))
    c.pen([(x+4,sy-4),(x+bw+4,sy-4)],'fde1ad',1.9)
    c.lit(sign[1], R(x-2, sy, bw+4, 31, 2)); text(c, x+bw/2, sy+2, sign[0], sign[2], 26 if len(sign[0]) < 6 else 24, glow=True); c.wash(c.mask(R(x-2, sy, bw+4, 31, 2)), j+9, 22, 5)
    # 간판: 테두리와 못, 위에서 비추는 작은 등
    c.arc(x+4, sy+4, .8, .8, 0, 360, '6a5a58', 1); c.arc(x+bw-4, sy+4, .8, .8, 0, 360, '6a5a58', 1); c.fill(c.mask(R(x-1, sy+.6, bw+2, 1.6)), 'fffaf0') if j % 2 else None
    if j in (1, 5, 8, 13, 22, 23, 27): [(c.pen([(q, sy-1), (q, sy-6), (q+5, sy-7)], '4a3f44', 1.4), c.shape('4a3f44', P((q+2, sy-7), (q+9, sy-7), (q+11, sy-3), (q, sy-3))), c.lit('fff3c0', E(q+5.5, sy-2.4, 3, 1.3))) for q in (x+bw*.22, x+bw*.72)]
    if awn:
        awning(c, x-5, fy, bw+10, 15, *awn); worn_cloth(c, c.mask(P((x, fy), (x+bw, fy), (x+bw+5, fy+15), (x-5, fy+15)), *[E(x-5+(bw+10)/max(5, round((bw+10)/17))*(i+.5), fy+15, (bw+10)/max(5, round((bw+10)/17))/2-1, 3.4) for i in range(max(5, round((bw+10)/17)))]) & (np.abs(c.a[..., :3].astype(int)-np.array(INK)).sum(2) > 60), x, fy, bw, 19); fy += 18
    fy += 5; fh = base-fy; dw = 40; gx, gw = x+8, bw-dw-24
    c.shape(dk, R(x+3, fy-3, bw-6, fh+3)); c.shape(CREAM, R(gx-3, fy, gw+6, fh-10, 1)); c.lit(LIT, R(gx, fy+3, gw, fh-17)); depth(c, gx, fy+3, gw, fh-17, j); PANES[j] = (gx, fy+3, gw, fh-17, w, h); keep = c.a.copy(); em = c.em.copy()
    off = (gw-(66 if disp is d_barber else 84))/2 if disp in (d_laundry, d_snack, d_photo, d_barber) else 0; disp(c, gx+max(0, off-3), fy+3, gw-2*max(0, off-3) if off else gw, fh-17); inside = c.mask(R(gx-1, fy+2, gw+2, fh-15)); c.a[~inside] = keep[~inside]; c.em[~inside] = em[~inside]; c.em |= c.mask(R(gx, fy+3, gw, fh-17))
    sheen(c, gx, fy+3, gw, fh-17)
    if j in (0, 3, 4, 6, 10, 21, 25): shutter(c, gx-3, fy-2, gw+6, 6.5, 'b9b3a6' if j % 2 else 'a9b4b0', j)
    if gw > 100: c.pen([(gx+gw/2, fy+3), (gx+gw/2, fy+fh-15)], w=2)
    door(c, gx+gw+9, fy+1, dw, fh-2, dcol); planks(c, c.mask(R(gx+gw+9, fy+fh*.56, dw, fh*.42)), j+30, 60) if kind == 'wood' else None; c.shape('cfc6b6', R(x+1, base-5, bw-2, 5))
    if j not in (2, 9): pot(c, x+4, base, bloom=('e8877a', 'f2cd72', 'd9a0c4')[j % 3]); 
    if j == 6:
        q = x+bw+3; c.shape('d8d8d4', R(q-1, fy-6, 11, 5, 2), R(q-1, fy+35, 11, 5, 2)); p = c.shape('fbf6ea', R(q, fy, 9, 36)); [c.fill(p & c.mask(P((q, fy+k), (q+9, fy+k-7), (q+9, fy+k-2), (q, fy+k+5))), ('d9584e', '6f93b5')[i % 2]) for i, k in enumerate(range(4, 46, 9))]
    if vert: vsign(c, x+bw+2, sy-32, *vert)
    paint_mul(c, c.mask(P((x+1,fy),(x+bw-1,fy),(x+bw-1,fy+11),(x+6,fy+5))), .83)
    c.wobble(j+5); return c.image()

def flats(w, h, wall, seed, floors, name=None, park=True, brick=True):
    """빌라와 아파트: 창마다 표정이 다른 낮은 집"""
    c = Cel(w+2, h); base = h-1; m = c.shape(wall, R(6, 14, w-12, base-14)); dk = tuple(max(0, q-24) for q in cast.rgb(wall)); c.wash(m, seed, 34, 8)
    if brick: bricks(c, m, dk, seed, 34)
    c.shape(CREAM, R(2, 9, w-4, 8, 1)); c.shape('7fa3bf', R(w-60, 1, 30, 9, 3)); c.shape('a9aea6', R(8, 17, 34, base-17)); lo = 46 if park else 34; fh = (h-22-lo)/floors
    for f in range(floors):
        y = 24+f*fh; window(c, 15, y+4, 20, fh*.42, (f+seed) % 3 == 0)
        for i, x in enumerate(np.linspace(56, w-50, 3 if w > 200 else 2)):
            k = (f*3+i*2+seed) % 6; window(c, x, y, 34, fh*.5, k in (1, 2, 4), ('fbf6ea', 'f1c9b4', None)[k % 3])
            if k == 3: ac(c, x+14, y+fh*.38)
            if k in (0, 4): [c.pen([(x-3+q, y+fh*.38), (x-3+q, y+fh*.58)], '7a7470') for q in range(0, 42, 6)]; c.pen([(x-4, y+fh*.36), (x+39, y+fh*.36)], '7a7470', 1.6)
            if k == 5: [c.shape(q, R(x+q2, y+fh*.34, 11, 14, 1)) for q2, q in ((1, 'fbf6ea'), (14, 'a9c4d9'), (26, 'e8a79c'))]
            if k == 1: [pot(c, x+6+q*13, y+fh*.56, bloom='e8877a', s=.55) for q in range(3)]
    if park:
        c.shape('6d6468', R(48, base-lo+4, w-60, lo-4)); [c.shape(CREAM, R(q, base-lo+4, 8, lo-4)) for q in range(90, w-30, 52)]
        c.shape('dcd8cc', R(56, base-21, 29, 13, 5)); c.shape('dcd8cc', R(62, base-28, 17, 9, 4)); [c.shape('4d4549', E(q, base-7, 4, 4)) for q in (63, 78)]
    else: door(c, w/2-20, base-lo+2, 40, lo-3, '6f8f8a'); [pot(c, q, base, bloom='f2cd72') for q in (56, w-26)]
    door(c, 13, base-34, 24, 33, '7f9a8d')
    if name: c.shape(CREAM, R(46, 17, 5, 1)); text(c, w-16, 26, name, 'fbf6ea', 15, 16)
    c.wobble(seed); return c.image()

def house(w, h):
    """돌벽 1층과 기와지붕, 바깥 계단이 있는 오래된 주택"""
    c = Cel(w+2, h); base = h-1; giwa(c, 1, 26, w, 34, 'c0705c'); m = c.shape('c99280', R(10, 60, w-20, 84)); c.wash(m, 7); bricks(c, m, 'ab7566', 7, 26)
    window(c, 26, 74, 46, 36, True, 'fbf6ea'); window(c, w-78, 74, 46, 36, True, 'f1c9b4'); c.shape('8a5f48', R(w/2-15, 80, 30, 62, 1)); c.shape('f0d37c', E(w/2+9, 112, 2, 2))
    c.shape(CREAM, R(4, 142, w-8, 7)); [c.pen([(q, 124), (q, 142)], '6f6a66', 1.6) for q in range(8, w-6, 9)]; c.pen([(5, 123), (w-6, 123)], '6f6a66', 2)
    m = c.shape('bdb8ab', R(10, 149, w-20, base-149)); c.wash(m, 8, 20, 9); rng = np.random.default_rng(4)
    for _ in range(24): x, y = rng.integers(18, w-24), rng.integers(156, base-8); c.arc(x, y, 7, 5, rng.integers(0, 200), rng.integers(220, 360), '98938a')
    c.shape('8f9a90', P((60, 149), (92, 149), (30, base), (-2+10, base))); [c.pen([(60-i*5.4+6, 154+i*10), (90-i*5.8, 154+i*10)], '6f786f', 1.6) for i in range(9)]
    door(c, w/2+6, base-62, 44, 61, '4f7f74'); c.lit('ffe7ae', E(w/2+28, base-72, 5, 5)); window(c, w-52, base-52, 28, 20, True); c.shape('53718c', R(w-54, base-78, 32, 13, 2)); text(c, w-38, base-80, '37', 'fbf6ea', 13)
    pot(c, w-60, base, bloom='f2cd72'); pot(c, w-20, base, bloom='e8877a'); pot(c, 104, base, s=.9); c.wobble(17); return c.image()

def bath(w, h):
    c = Cel(w+2, h); base = h-1; m = c.shape('c98573', R(w-52, 4, 26, 110)); c.shape(CREAM, R(w-54, 22, 30, 14)); text(c, w-39, 38, '목욕탕', 'fbf6ea', 16, 17)
    m = c.shape('d29682', R(6, 96, w-12, base-96), E(w/2, 100, 52, 34)); c.wash(m, 12); bricks(c, m, 'b27868', 12, 26); c.shape(CREAM, R(2, 92, 46, 7), R(w-50, 92, 47, 7))
    c.lit('fbf6ea', R(w/2-48, 92, 96, 34, 5)); text(c, w/2, 94, '대흥목욕탕', '4f7f9f', 19); c.pen([(w/2-10, 88), (w/2-13, 82), (w/2-10, 76)], 'fbf6ea', 2); c.pen([(w/2, 88), (w/2-3, 80), (w/2, 73)], 'fbf6ea', 2); c.pen([(w/2+10, 88), (w/2+7, 82), (w/2+10, 76)], 'fbf6ea', 2)
    for q in (20, w-58): window(c, q, 134, 34, 34, True)
    c.lit(LIT, R(w/2-34, 150, 68, base-151)); [c.shape(q, R(w/2-34+i*17, 150, 17, 34)) for i, q in enumerate(('53718c', '5f7f9c', '53718c', '5f7f9c'))]; text(c, w/2, 152, '男  女', 'fbf6ea', 18) if False else text(c, w/2, 154, '목욕', 'fbf6ea', 20)
    c.pen([(w/2, 186), (w/2, base)], w=2); c.shape('cfc6b6', R(w/2-44, base-6, 88, 6)); pot(c, 60, base, bloom='f2cd72'); pot(c, w-60, base, bloom='e8877a'); c.wobble(12); return c.image()

def cinema(w, h):
    c = Cel(w+2, h); base = h-1; m = c.shape('e3d3b6', R(8, 40, w-16, base-40), R(w/2-46, 8, 92, 60, 20)); c.wash(m, 14); [c.lit(LIT, R(w/2-32+i*24, 24, 16, 34, 7)) for i in range(3)]
    c.lit('c9483d', R(14, 74, w-28, 44, 4)); text(c, w/2, 80, '골목극장', 'fff2cf', 32, glow=True); [c.lit('ffe08a', E(q, y, 2.6, 2.6)) for y in (74, 118) for q in range(20, w-16, 13)]
    c.lit(LIT, R(w/2-42, 130, 84, base-131)); [c.shape('9a5044', R(w/2-40+i*28, 134, 25, base-135, 1)) for i in range(3)]; [c.lit(LIT, R(w/2-35+i*28, 140, 15, 30, 1)) for i in range(3)]
    for q, b, t in ((18, '7f9fae', '첫눈'), (w-54, 'e3a07c', '여름밤')): c.shape(CREAM, R(q, 132, 36, 54)); c.fill(c.mask(R(q+3, 135, 30, 36)), b); c.fill(c.mask(E(q+18, 150, 7, 8), E(q+18, 170, 11, 9)) & c.mask(R(q+3, 135, 30, 36)), 'f4cfa8'); text(c, q+18, 170, t, '6f4a44', 14)
    c.shape('cfc6b6', R(8, base-6, w-16, 6)); c.wobble(14); return c.image()

def school(w, h):
    """돌담과 초록 철망 너머로 보이는 벽돌 교사"""
    c = Cel(w+2, h); base = h-1; m = c.shape('c98a76', R(10, 60, w-20, base-60), R(w/2-26, 16, 52, 60)); c.wash(m, 16); bricks(c, m, 'aa7060', 16, 30); c.shape(CREAM, R(6, 54, w/2-34, 7), R(w/2+28, 54, w/2-34, 7), R(w/2-30, 10, 60, 7))
    c.lit(LIT2, E(w/2, 38, 13, 13)); c.pen([(w/2, 38), (w/2, 29)], w=1.6); c.pen([(w/2, 38), (w/2+7, 41)], w=1.6)
    for y in (72, 114): [window(c, q, y, 26, 24, (int(q)+y) % 3 != 0) for q in (20, 56, w-84, w-48)]; window(c, w/2-13, y+4, 26, 24, True)
    s = base-52; m = c.shape('b9ad98', R(0, s+16, w/2-32, 36), R(w/2+32, s+16, w/2-33, 36)); c.wash(m, 3, 14, 10); rng = np.random.default_rng(9)
    for _ in range(34): x, y = rng.integers(4, w-8), rng.integers(s+20, base-3); (c.arc(x, y, 6, 4.4, 150, 400, '978b78') if abs(x-w/2) > 40 else None)
    for a, b in ((2, w/2-34), (w/2+34, w-2)):
        for q in np.arange(a, b, 7): c.pen([(q, s-18), (q, s+15)], '6fa878')
        for q in (-18, -8, 4): c.pen([(a, s+q), (b, s+q)], '6fa878')
        c.pen([(a, s-19), (a, s+16)], '4f8a5c', 2.4); c.pen([(b, s-19), (b, s+16)], '4f8a5c', 2.4)
    for q in (w/2-44, w/2+30): c.shape('d8d0be', R(q, s-6, 14, 58, 1)); c.lit('fff3d2', E(q+7, s-12, 5, 5))
    text(c, w/2+37, s-2, '초등학교', '5a4436', 12, 12); c.shape('c9483d', P((w/2-30, base-6), (w/2+30, base-6), (w/2+30, base), (w/2-30, base))); c.wobble(16); return c.image()

def office(w, h):
    """4번 출구 쪽 큰길가의 유리 건물"""
    c = Cel(w+2, h); base = h-1; m = c.shape('d9d2c4', R(6, 16, w-12, base-16)); c.wash(m, 20, 34, 6); c.shape(CREAM, R(2, 10, w-4, 8, 1)); c.shape('8d959a', R(w-70, 1, 40, 10, 1))
    for f in range(5):
        y = 28+f*40; c.shape('9fbcc4', R(16, y, w-32, 27, 1)); [c.lit('ffe7ae', R(17+i*(w-34)/6, y+1, (w-34)/6-1, 25)) for i in range(6) if (i*3+f*5) % 7 < 3]; [c.pen([(16+i*(w-32)/6, y), (16+i*(w-32)/6, y+26)]) for i in range(1, 6)]; c.pen([(20, y+20), (34, y+4)], 'd4e6e8', 1.6)
    lo = base-48; c.lit('53718c', R(w/2-52, lo-9, 104, 17, 2)); text(c, w/2, lo-10, '백범빌딩', 'fbf6ea', 16, glow=True); c.shape('8d959a', R(16, lo+10, w-32, 38)); c.lit(LIT, R(20, lo+13, w-40, 34)); [c.pen([(q, lo+12), (q, base)], w=2) for q in (w*.3, w*.5, w*.7)]; [pot(c, q, base, bloom='f2cd72') for q in (12, w-14)]
    c.wobble(29); return c.image()

def stairs(w, h):
    """북동쪽 언덕 골목으로 오르는 긴 계단. 칸마다 색 타일을 드문드문 붙였다"""
    c = Cel(w, h); base = h-1; m = w/2; n = 21; top = 62
    for d in (-1, 1): q = c.shape('b9ad98', P((m+d*62, base), (m+d*73, base), (m+d*73, 40), (m+d*32, 40), (m+d*32, top))); c.wash(q, 9+d, 14, 10)
    rng = np.random.default_rng(8)
    for _ in range(34): x, y = rng.integers(4, w-4), rng.integers(70, base-6); (c.arc(x, y, 6, 4.4, 150, 400, '978b78') if abs(x-m) > 66-(base-y)*.13 else None)
    for i in range(n):
        a, b = i/n, (i+1)/n; y0, y1 = top+(base-top)*a**1.12, top+(base-top)*b**1.12; k = 31+30*b; hue = ('e8a79c', 'f2cd72', '9ccab0', 'a9c4d9')[i % 4] if i % 3 == 1 else 'cfc6b6'
        c.shape('e4dccb', R(m-k, y0, k*2, (y1-y0)*.55)); c.shape(hue, R(m-k, y0+(y1-y0)*.55, k*2, (y1-y0)*.45))
    for d in (-1, 1): c.pen([(m+d*33, top-16), (m+d*60, base-26)], '6f9fc0', 2.6); [c.pen([(m+d*(33+27*q), top+(base-top)*q-16+-10*q), (m+d*(33+27*q), top+(base-top)*q)], '6f9fc0', 2.2) for q in (0, .25, .5, .75, 1)]
    giwa(c, 2, 14, 56, 18, 'c0705c'); q = c.shape('efd9b8', R(8, 32, 44, 22)); window(c, 20, 36, 16, 11, True); giwa(c, w-60, 6, 58, 18, '7d858c'); q = c.shape('c3cdb4', R(w-54, 24, 46, 28)); window(c, w-42, 29, 18, 13, True)
    c.shape('8d959a', R(m+66, 74, 3, 60)); c.lit('fff3d2', E(m+67, 72, 6, 6)); [pot(c, m-64, y, bloom=q, s=.8) for y, q in ((base, 'e8877a'), (base-50, 'f2cd72'))]; pot(c, m+66, base, bloom='d9a0c4', s=.8); c.wobble(31, 1); return c.image()

def diner(w, h):
    """둥근 등과 자주색 차양이 달린 오래된 식당"""
    c = Cel(w+2, h); base = h-1; m = c.shape('a8a094', R(6, 18, w-14, base-18)); c.wash(m, 18); [c.pen([(8, y), (w-12, y)], '938b80') for y in range(26, 70, 8)]; c.shape('8a837b', P((1, 20), (12, 6), (w-14, 6), (w-3, 20)))
    for q, o in ((26, False), (88, True), (154, False)): window(c, q, 30, 36, 26, o, 'f1c9b4' if o else None)
    c.lit('f8e6b8', R(6, 66, w-14, 30, 2)); text(c, w/2-4, 67, '골목식당', 'b8392f', 27, glow=True); c.shape('9a5060', P((8, 97), (w-14, 97), (w-4, 116), (-1+2, 116))); [c.pen([(q, 98), (q+(q-w/2)*.05, 115)], '7f3e4d') for q in range(24, w-16, 20)]
    c.shape('6f7a70', R(9, 119, w-20, base-119)); c.lit(LIT, R(14, 123, 52, base-133)); c.lit(LIT, R(126, 123, 78, base-133)); c.lit('fbe3b0', R(72, 121, 48, base-122)); c.pen([(112, 158), (112, 174)], w=2)
    text(c, 96, 124, '골목식당', 'c9483d', 16, 17); [text(c, 140+i*24, 126, t, 'a8443f', 15, 15) for i, t in enumerate(('돈까스', '제육', '순두부'))]; text(c, 40, 120, '백반', 'a8443f', 16, 15)
    for q in (68, 124, 192): c.pen([(q, 100), (q, 112)]); c.lit('fffbe8', E(q, 117, 8, 8))
    for i, q in enumerate(('7fa98a', '7fa98a', 'd3a86c')): c.shape(q, R(18+i*2, base-15*(i+1), 38-i*3, 14, 1)); c.pen([(23, base-15*i-9), (50, base-15*i-9)], '5f8a6c' if i < 2 else 'a87f48')
    for q in (150, 180): c.shape('c65a52', R(q, base-20, 18, 4, 1), R(q+1, base-38, 4, 18, 1)); c.pen([(q+3, base-15), (q+1, base-1)], 'a8443f', 2); c.pen([(q+15, base-15), (q+17, base-1)], 'a8443f', 2)
    # 차양 아래 걸린 안내판
    c.shape('f7f1e2', R(205, 122, 28, 40, 2)); text(c, 219, 125, '상어', '3f6f9a', 17, 17)
    c.wobble(18); return c.image()

# ------------------------------------------------ 역, 수레, 나무
def station(w, h):
    """유리 지붕 출구. 번호와 기둥 표지는 게임에서 겹쳐 그린다"""
    c = Cel(w, h); base = h-1; c.shape('8d959a', P((10, 34), (w-14, 14), (w-4, 26), (4, 48))); c.lit('d9ecec', P((16, 36), (w-18, 18), (w-12, 25), (10, 45)))
    m = c.shape('c3dde0', R(12, 46, w-26, base-60)); [c.pen([(q, 46), (q, base-14)], '8d959a', 2.4) for q in (12, 40, w-42, w-15)]; c.pen([(16, 100), (36, 62)], 'eaf5f4', 2)
    c.lit(LIT, P((34, base-12), (44, 66), (w-46, 66), (w-36, base-12))); [c.pen([(44-i*1.6, 74+i*8), (w-46+i*1.6, 74+i*8)], 'c0a478', 2) for i in range(7)]; [c.pen([(q1, 70), (q2, base-14)], '6f6a66', 2.6) for q1, q2 in ((48, 38), (w-50, w-40))]
    c.lit('4a4448', R(26, 48, w-54, 18, 2)); text(c, w/2+4, 47, '대흥역', 'fff2cf', 16, glow=True); c.shape('c98d3f', E(38, 57, 7, 7)); text(c, 38, 48, '6', 'fffbe8', 15)
    for q in (6, w-24): m = c.shape('cfc8ba', R(q, base-34, 18, 34, 1)); c.wash(m, int(q), 12)
    c.wobble(33, 1); return c.image()
def pillar():
    c = Cel(30, 122); c.shape('4a4448', R(4, 4, 21, 117, 3)); c.lit('f0a03c', R(4, 4, 21, 24, 3)); c.fill(c.mask(R(9, 9, 11, 11, 3)), '4a4448'); [c.fill(c.mask(E(q, 21, 1.6, 1.6)), '4a4448') for q in (11, 18)]; c.fill(c.mask(R(11, 11, 7, 4)), 'ffe7ae'); c.shape('f0a03c', R(4, 104, 21, 5), line=False); text(c, 14.5, 52, '대흥', 'fff2cf', 15, 17, glow=True); return c.image()
def cart_(w, h):
    """붕어빵 수레와 할머니"""
    c = Cel(w, h); base = h-1; [c.shape(WOOD, R(q, 36, 5, 62)) for q in (14, w-20)]; c.lit('fbe6b4', R(18, 44, w-38, 54))
    x, y = 52, 72; c.shape('a86f8a', R(x-17, y+12, 34, 24, 8)); c.shape('f7eed9', R(x-10, y+14, 20, 20, 3)); cast.INK = (62, 40, 48); c.shape('f4cfa8', R(x-15, y-14, 30, 28, 13)); c.shape('d3cdd2', E(x, y-13, 16, 8)); c.shape('c9574c', R(x-17, y-18, 34, 8, 4)); [c.arc(q, y+1, 3, 2.6, 200, 340, w=1.2) for q in (x-6, x+6)]; [c.fill(c.mask(E(q, y+6, 3, 2)), 'ef9a86') for q in (x-10, x+10)]; c.arc(x, y+5, 4.4, 3.6, 20, 160, w=1.2); cast.INK = INK
    c.shape('d4e2de', R(78, 66, 50, 30, 2)); [fish(c, 90+i*15, 77+r*12) for r in range(2) for i in range(3)]; [c.pen([(q, 62), (q+2, 57), (q, 52)], 'fffdf4', 1.6) for q in (92, 104, 116)]
    m = c.shape('efd9b0', R(8, 96, w-18, 32, 3)); c.wash(m, 21); fish(c, 74, 112, 2.1); text(c, 28, 101, '3개', 'b8392f', 14); text(c, 120, 101, '천원', 'b8392f', 14)
    awning(c, 5, 26, w-12, 16, 'd9584e', 'f7f1e2', 9); c.lit('f0b04c', R(22, 2, w-46, 24, 3)); text(c, w/2-1, 3, '붕어빵', '7f3527', 20, glow=True); [c.lit('fff3d2', E(q, 46, 2.6, 2.6)) for q in range(20, w-16, 17)]
    for q in (34, w-38): c.shape('7d5a4a', E(q, base-9, 10, 9)); c.shape('d8c3a0', E(q, base-9, 5.6, 5)); 
    # 낡은 밀대 손잡이, 바퀴 축과 천막 옆의 붕어 등
    for side in (34,w-38):
        c.shape('9e6754',E(side,base-9,2,2),line=False)
        c.arc(side,base-9,7.2,6.5,205,290,'eeba78',1.1)
    c.pen([(9,40),(9,56)],'87554b',1.4)
    c.shape('724237',R(5,53,8,24,1))
    c.lit('ed6842',R(2,56,14,18,6))
    c.lit('ffb449',E(8,64,5.6,7.5))
    for row in (58,61,68,71): c.pen([(4,row),(9,row+1),(14,row)],'c15a37',.65)
    c.pen([(9,77),(9,82)],'975338',2)
    c.pen([(w-14, 102), (w-4, 98)], w=3); c.wobble(21, 1); return c.image()
def fish(c, x, y, s=1.0):
    c.shape('d99a4e', E(x, y, 5.6*s, 3.6*s), P((x+4*s, y), (x+8*s, y-3.4*s), (x+8*s, y+3.4*s))); c.fill(c.mask(E(x-.8*s, y-1*s, 3.6*s, 1.4*s)), 'f0bd72'); c.fill(c.mask(E(x-3.2*s, y-.7*s, .9*s, .9*s)), 'INK' if False else (98, 72, 72))
    if s > 1.5: c.arc(x, y, 1.8*s, 2.4*s, -70, 70, 'a86a35')

def clump(c, pts, col, hi, seed=0):
    m = c.shape(col, *[E(*q) for q in pts]); c.fill(m & c.mask(*[E(x-a*.18, y-b*.3, a*.62, b*.5) for x, y, a, b in pts]), hi)
    rng = np.random.default_rng(seed)
    for _ in range(len(pts)*2): x, y, a, b = pts[rng.integers(len(pts))]; t = rng.random()*6.3; c.arc(x+a*.5*math.cos(t), y+b*.5*math.sin(t), 4, 3, 190, 350, 'a8a8a8')
def leafy_brush(c, seed):
    """한 덩어리인 수관의 아래쪽은 그늘에 넣고, 햇볕 드는 면에 잎 무더기를 찍는다."""
    y, x = np.ogrid[:c.h,:c.w]
    core = (c.a[...,0]>145)&(c.a[...,3]>0)
    grain = np.random.default_rng(seed+113)
    speck = cv2.resize(grain.normal(0,1,(19,21)).astype('f'),(c.w,c.h),interpolation=cv2.INTER_CUBIC)
    shade = core & (y/c.h+x/c.w*.12+speck*.045 > .48)
    c.a[shade,:3] = c.a[shade,:3]*[.84,.84,.85]
    # 잎맥은 무채색으로 구워서 계절 색을 곱해도 명도가 남는다.
    layers=[[],[],[]]
    for _ in range(int(c.w/c.s*.9)):
        u,v=grain.uniform(2,c.w/c.s-2),grain.uniform(0,c.h/c.s*.6)
        if not core[int(v*c.s),int(u*c.s)]: continue
        tone = 0 if grain.random()<.33 else (2 if v<c.h/c.s*.44 else 1)
        for j in range(3):
            p=u+grain.uniform(-4,4); q=v+grain.uniform(-2,2)
            a=grain.uniform(2,5)*(-1 if j==1 else 1)
            layers[tone].append(P((p,q),(p+a*.27,q-2.6),(p+a,q-3.3),(p+a*.69,q-.65)))
    for shapes,tint in zip(layers,[.79,1.16,1.27]):
        mask=core & c.mask(*shapes)
        c.a[mask,:3]=np.clip(c.a[mask,:3]*tint,0,255)

def tree(kind, h):
    """줄기와 잎을 따로 그린다. 잎은 회색으로 두고 게임에서 계절 색을 곱한다"""
    w = int(h*(.86 if kind == 'gink' else .98)); t, f = Cel(w, h), Cel(w, h); m = w/2; bark = 'b0927a' if kind == 'gink' else 'a37f68'
    t.shape(bark, L(5, (m, h*.6), (m-w*.22, h*.38)), L(5, (m, h*.56), (m+w*.2, h*.34)), P((m-7, h-1), (m-4.5, h*.3), (m+4.5, h*.3), (m+8, h-1))); [t.pen([(m+a, h*b), (m+a+1, h*b+6)], '87694f') for a, b in ((-2, .66), (2, .74), (-1, .86), (3, .9))]
    if kind == 'gink': pts = [(.5, .12, .16, .1), (.34, .24, .2, .11), (.67, .25, .2, .11), (.22, .4, .19, .11), (.5, .37, .24, .13), (.79, .41, .18, .11), (.36, .53, .19, .09), (.65, .54, .2, .09)]
    else: pts = [(.5, .16, .24, .13), (.27, .25, .21, .12), (.74, .25, .21, .12), (.15, .41, .14, .11), (.5, .38, .3, .15), (.86, .41, .13, .11), (.32, .5, .2, .09), (.69, .5, .2, .09)]
    rng = np.random.default_rng(h); more = [(a+p*math.cos(t)*.95, b+q*math.sin(t)*.95, p*.36, q*.42) for a, b, p, q in pts for t in rng.random(4)*6.28]
    clump(f, [(w*a, h*b, w*p, h*q) for a, b, p, q in more if .04 < a < .96 and .05 < b < .62]+[(w*a, h*b, w*p, h*q) for a, b, p, q in pts], 'd0d0d0', 'f2f2f2', h)
    leafy_brush(f,h)
    t.pen([(m-2,h*.59),(m-3,h*.79),(m-5,h-3)],'d9a879',2)
    t.pen([(m+2,h*.51),(m+1,h*.76),(m+4,h-2)],'805446',3)
    t.wobble(h, 1)
    return t.image(), f.image()
def ivy(w, h, seed):
    c = Cel(w, h); rng = np.random.default_rng(seed); pts = []
    for i in range(int(w*h/150)): pts.append((rng.uniform(5, w-5), rng.uniform(4, h-5)**1.0*(.45+.55*rng.random()), 5, 4.4))
    clump(c, pts, 'd0d0d0', 'f2f2f2', seed); return c.image(False)
def pine(h):
    w = int(h*.62); c = Cel(w, h+2); m = w/2; g, g2 = '8ba67c', 'a5bc8c'; c.shape('b8836a', P((m-4, h), (m-2.6, h*.45), (m-5, h*.16), (m-1, h*.16), (m+2.6, h*.45), (m+4.4, h)), L(3, (m, h*.5), (m+w*.24, h*.37)), L(3, (m-2, h*.4), (m-w*.26, h*.28)))
    for q in (.92, .8, .7, .6): c.pen([(m-2, h*q), (m+1, h*q-4)], '94644e')
    for x, y, a, b in ((.24, .3, .2, .06), (.77, .37, .19, .055), (.5, .23, .3, .075), (.36, .14, .24, .06), (.62, .1, .2, .055), (.5, .055, .14, .04)): c.shape(g, E(w*x, h*y, w*a, h*b), E(w*(x-.1), h*(y+.012), w*a*.6, h*b*.8), E(w*(x+.11), h*(y+.01), w*a*.6, h*b*.8)); c.fill(c.mask(E(w*x-1, h*(y-.018), w*a*.72, h*b*.45)), g2)
    c.wobble(h, 1); return c.image()
def plane(h):
    w = int(h*.66); c = Cel(w, h+2); m = w/2; t = 'b39c86'
    for a, b, k in ((-.34, .2, .5), (-.18, .08, .46), (.02, .04, .44), (.2, .1, .46), (.35, .22, .52)):
        c.shape(t, L(6, (m, h*k), (m+w*a*.7, h*(b+.13)), (m+w*a, h*b+4)), E(m+w*a, h*b+4, 4.6, 4.4)); [c.pen([(m+w*a+q*.6, h*b+1), (m+w*a+q*1.5, h*b-5)]) for q in (-3, 0, 3)]
    c.shape(t, P((m-9, h), (m-7, h*.42), (m+7, h*.42), (m+9, h))); [c.fill(c.mask(E(m+x, h*y, 2.6, 3.6)), 'cbb8a3') for x, y in ((-3, .5), (2, .6), (-2, .72), (3, .84))]
    for x in (-19, 19): c.shape(WOOD, L(3.4, (m+x*.7, h*.66), (m+x, h-1)))
    c.shape(WOOD, L(3.6, (m-17, h*.7), (m+17, h*.7))); c.wobble(h, 1); return c.image()

# ------------------------------------------------ 차
def car(k):
    if k in (3, 6):                                            # 파란 시내버스와 초록 동네 버스
        c = Cel(178, 80); y = 70; m = c.shape('7fb4cf' if k == 3 else '8cc46a', R(4, 6, 168, 60, 7)); c.fill(m & c.mask(R(4, 44, 168, 10)), 'f7f1e2'); c.lit('d4ecee', R(10, 14, 150, 22, 3)); [c.pen([(q, 14), (q, 36)], w=2) for q in (34, 58, 82, 106, 134)]; c.lit('4a4448', R(108, 3, 44, 9, 2)); c.shape('d4ecee', R(136, 14, 28, 34, 3)); c.pen([(150, 14), (150, 48)], w=2); c.lit('fff3d2', E(169, 52, 3, 4)); c.shape('d9584e', R(4, 48, 4, 8)); [c.fill(c.mask(E(q, 49, 2.6, 2.6)), 'd9584e') for q in range(20, 120, 14)]; ws = (36, 138)
    elif k == 2:                                               # 파란 트럭
        c = Cel(122, 76); y = 66; c.shape('6f8fb5', R(4, 34, 74, 20, 2)); c.shape('c39a68', R(12, 16, 26, 18), R(40, 22, 22, 12)); c.shape('7d9cc0', R(76, 12, 40, 44, 7)); c.shape(GLASS, R(86, 18, 25, 17, 4)); c.lit('fff3d2', E(114, 46, 3, 4)); c.pen([(4, 43), (76, 43)], '4f6f95'); ws = (24, 96)
    else:
        col = {0: 'e8a04a', 1: 'f4ecd8', 4: 'd9655a', 5: 'f0c04f'}[k]; van = k == 5; c = Cel(116, 74 if van else 66); y = 64 if van else 56
        if van: c.shape(col, R(4, 10, 104, 46, 9)); [c.shape(GLASS, R(q, 17, 20, 15, 2)) for q in (12, 36, 60)]; c.shape(GLASS, R(84, 17, 19, 17, 4)); [c.lit('f08a5a', R(q, 5, 9, 6, 2)) for q in (24, 78)]; c.fill(c.mask(R(6, 40, 100, 4)), 'e8814a'); [c.shape('f4cfa8', E(q, 27, 4, 4)) for q in (22, 46, 70)]
        else:
            c.shape(col, R(4, 24, 106, 27, 11), P((22, 27), (36, 8), (76, 8), (94, 27))); c.shape(GLASS, P((30, 25), (40, 12), (55, 12), (55, 25))); c.shape(GLASS, P((60, 25), (60, 12), (73, 12), (84, 25))); c.pen([(57, 26), (57, 48)]); [c.pen([(q, 31), (q+6, 31)], w=1.6) for q in (47, 62)]
            if k == 0: c.lit('fff3d2', R(48, 1, 20, 8, 2)); c.fill(c.mask(R(6, 37, 102, 3)), 'c97f35')
        c.lit('fff3d2', E(107, y-20, 3, 4)); c.shape('d9584e', R(4, y-24, 4, 7)); ws = (27, 87)
    for q in ws: c.shape('5a5054', E(q, y, 10, 9.4)); c.shape('d8d4c8', E(q, y, 4.6, 4.4))
    c.wobble(k+40, .9); return c.image()

# ------------------------------------------------ 소품
def dets():
    o = {}
    def new(n, w, h): c = Cel(w, h); o[n] = c; return c
    c = new('det0_104', 46, 89); c.shape('6f9fc0', R(3, 3, 40, 85, 4)); c.lit('d4ecee', R(8, 18, 30, 64, 1)); c.pen([(23, 18), (23, 82)], w=1.6); text(c, 23, 2, '전화', 'fbf6ea', 13); c.shape('5a5054', R(12, 38, 9, 14, 2))
    c = new('det1_74', 38, 62); c.shape('cf5a4c', R(4, 3, 30, 48, 6)); c.shape('8a3a34', R(9, 17, 20, 4)); text(c, 19, 23, '우편', 'fbf6ea', 14); [c.shape('8a4a44', R(q, 51, 6, 10)) for q in (7, 25)]
    c = new('det2_114', 44, 98); c.shape('8d959a', R(20, 24, 4, 73)); c.shape('5f8fb0', E(22, 15, 13, 13)); c.shape('fbf6ea', R(15, 9, 14, 11, 3)); c.fill(c.mask(R(17, 11, 10, 4)), '5f8fb0'); c.shape('fbf6ea', R(4, 34, 36, 40, 2)); text(c, 22, 33, '버스', '53718c', 14); [c.pen([(9, q), (34, q)], 'b9b4a6', 1.6) for q in (54, 60, 66)]
    c = new('det3_37', 28, 32); c.shape('e8814a', P((13, 2), (17, 2), (22, 27), (7, 27))); c.fill(c.mask(P((10.6, 13), (19, 13), (20.4, 19), (9.4, 19))), 'fbf6ea'); c.shape('c96a3a', R(3, 26, 23, 5, 1))
    c = new('det4_54', 32, 47); c.shape('8d959a', R(14, 24, 4, 22)); c.shape('d9584e', E(16, 14, 12, 12)); c.shape('5f8fb0', E(16, 14, 8.4, 8.4)); c.pen([(10, 8), (22, 20)], 'd9584e', 3)
    c = new('det5_105', 56, 90); c.shape('e8a04a', R(25, 48, 5, 41)); c.shape('e8814a', E(28, 27, 25, 25)); c.shape(GLASS, E(28, 27, 20, 20)); c.fill(c.mask(P((10, 38), (22, 24), (32, 36), (46, 34), (40, 46), (16, 46))) & c.mask(E(28, 27, 20, 20)), 'a5bc8c'); c.arc(28, 27, 15, 15, 200, 260, 'fbf6ea', 2)
    c = new('det6_48', 60, 42); [c.pen([(q, 8), (q+d, 40)], '9a9a98', 2) for q, d in ((10, -6), (10, 6), (50, -6), (50, 6))]; c.pen([(4, 9), (56, 9)], '9a9a98', 2); [c.shape(q, R(8+i*15, 9, 13, 20, 1)) for i, q in enumerate(('fbf6ea', 'e8a79c', 'a9c4d9'))]
    c = new('det7_33', 50, 26); c.shape('cf6a5c', P((3, 6), (47, 6), (40, 25), (10, 25))); c.shape('b9d3d6', E(25, 6, 21, 4.4))
    c = new('det8_43', 66, 38); [(c.shape(q, R(3+i*20, 8, 19, 29, 2)), c.shape('6a6466', R(6+i*20, 13, 13, 5, 2)), text(c, 12.5+i*20, 19, t, 'fbf6ea', 12)) for i, (q, t) in enumerate((('6f93b5', '종이'), ('d9b04f', '캔'), ('6fa878', '병')))]
    c = new('det9_43', 52, 38); [(c.shape('d3a86c', R(x, y, w, h)), c.pen([(x+w/2, y), (x+w/2, y+h-1)], 'ead3a4', 3)) for x, y, w, h in ((3, 20, 27, 17), (28, 23, 21, 14), (11, 4, 24, 16))]
    c = new('det10_48', 36, 42); c.shape('7fa56f', P((4, 10), (32, 10), (29, 40), (7, 40))); c.shape('6a9060', R(2, 4, 32, 8, 3)); text(c, 18, 15, '음식', 'fbf6ea', 13)
    c = new('det11_34', 42, 30); c.shape('ece6d8', R(2, 3, 37, 26, 2)); c.shape('d5cfc2', E(15, 16, 9, 9)); c.arc(15, 16, 5, 5, 0, 280); [c.pen([(28, q), (35, q)]) for q in (9, 14, 19)]
    c = new('det12_53', 36, 46); c.shape(WOOD, P((8, 2), (28, 2), (34, 45), (2, 45))); c.shape('5a6a5f', P((10, 6), (26, 6), (30, 37), (6, 37))); text(c, 18, 5, '오늘', 'ffe7ae', 13); text(c, 18, 19, '김밥', 'fbf6ea', 14)
    c = new('det13_38', 40, 34); [(c.shape(q, R(3, y, 33, 15, 1)), c.pen([(9, y+6), (30, y+6)], w=2)) for q, y in (('6f93b5', 18), ('7fa98a', 2))]
    c = new('det14_56', 30, 48); c.shape('d8d4c8', R(4, 12, 21, 35, 7)); c.shape('a9a9a6', R(8, 3, 13, 9, 2)); text(c, 14.5, 21, 'LPG', 'c9483d', 12)
    c = new('det15_27', 24, 26); c.shape('d9b98f', R(3, 8, 17, 17, 1)); c.arc(11.5, 8, 5, 6, 180, 360, w=1.6); fish(c, 10, 17, .7)
    c = new('det16_102', 96, 88); c.shape('9a9a98', R(46, 24, 4, 62)); awning(c, 8, 8, 80, 16, 'd9584e', 'f7f1e2', 6); c.shape('d9584e', P((48, 1), (86, 9), (10, 9))); c.shape('f4ecd8', E(48, 56, 23, 6)); [(c.shape('cf6a5c', R(q, 58, 19, 5, 2)), c.shape('cf6a5c', R(q+(0 if q < 40 else 14), 38, 5, 21, 2)), c.pen([(q+3, 63), (q+1, 86)], 'b0544a', 2.4), c.pen([(q+16, 63), (q+18, 86)], 'b0544a', 2.4)) for q in (7, 70)]
    c = new('det17_29', 26, 26); c.shape('cf5a4c', R(4, 3, 17, 5, 2)); c.shape('cf5a4c', P((6, 8), (10, 8), (7, 25), (3, 25)), P((15, 8), (19, 8), (22, 25), (18, 25)))
    c = new('det20_47', 36, 42); c.shape('8fa973', E(18, 14, 12, 12), E(11, 21, 8, 8), E(25, 20, 8, 8)); [c.shape('d9584e', E(q, y, 3, 3)) for q, y in ((12, 13), (22, 10), (24, 20), (14, 23))]; c.shape('c98263', P((8, 27), (28, 27), (25, 41), (11, 41)))
    c = new('det21_31', 36, 27); [c.shape('a9b57c', P((18+q*.6, 26), (17+q*1.7, 6+abs(q)*.9), (22+q*.6, 26))) for q in (-9, -5, 0, 5, 9)]
    c = new('det22_68', 78, 58); m = c.shape('cfc6b6', R(2, 14, 73, 43, 1)); c.wash(m, 22, 14); [c.pen([(q, 14), (q, 56)], 'b3a998') for q in (26, 51)]; c.pen([(2, 35), (75, 35)], 'b3a998'); c.shape(CREAM, R(0, 9, 77, 6, 1))
    c = new('det23_96', 74, 82); c.shape('8d959a', R(4, 6, 5, 75, 2)); c.shape('53718c', R(9, 8, 62, 22, 5)); text(c, 40, 8, '백범로', 'fbf6ea', 17)
    # 0.8에서 새로 놓는 대흥역 소품
    c = new('hedge', 98, 32); m = c.shape('95ad78', R(2, 8, 93, 23, 7), *[E(8+q*12, 10, 9, 7) for q in range(8)]); c.wash(m, 5, 10, 10); [c.arc(8+q*11, 18+(q*7) % 9, 4, 3, 190, 350, '7a9360') for q in range(8)]
    c = new('rail', 98, 40); [c.shape('d8d4c8', R(q, 2, 5, 37, 2)) for q in (2, 47, 91)]; [c.shape(k, R(2, y, 94, 4, 2)) for k, y in (('f0c04f', 7), ('d8d4c8', 17), ('f0c04f', 27))]
    c = new('bollard', 14, 36); c.shape('5a5458', R(3, 3, 8, 32, 3)); c.fill(c.mask(R(3, 9, 8, 4)), 'f0c04f')
    c = new('signal', 104, 150); c.shape('e8b04a', R(88, 22, 6, 127, 2)); c.shape('e8b04a', R(30, 22, 62, 4)); c.shape('4a4448', R(2, 14, 54, 19, 5)); [c.lit(q, E(12+i*17, 23.5, 6, 6)) for i, q in enumerate(('e0584c', '8a7a4a', '4f7a5f'))]; c.shape('53718c', R(62, 12, 24, 13, 2))
    c = new('bike', 62, 40); [(c.shape('5a5054', E(q, 28, 11, 11)), c.shape('cfc8ba', E(q, 28, 8, 8))) for q in (14, 47)]; [c.pen(p, 'd9655a', 2.4) for p in ([(14, 28), (24, 14), (42, 14), (47, 28)], [(24, 14), (30, 28), (42, 14)], [(14, 28), (30, 28)])]; c.pen([(42, 14), (40, 6), (46, 6)], w=2); c.pen([(20, 11), (28, 11)], w=3)
    c = new('stall', 128, 104); m = c.shape('c9584e', P((2, 40), (18, 8), (110, 8), (126, 40))); [c.fill(m & c.mask(P((18+i*18.4, 8), (27+i*18.4, 8), (22+i*20, 41), (6+i*20, 41))), 'f3ead2') for i in range(0, 6, 1)]; [c.shape('9a9a98', R(q, 40, 4, 63)) for q in (8, 116)]; c.lit('ffe9b8', R(12, 41, 104, 36)); [(c.lit('fffbe8', E(q, 48, 5, 5)), c.pen([(q, 40), (q, 44)])) for q in (36, 64, 92)]; c.shape('b9c4c0', R(10, 70, 108, 14, 2)); [c.pen([(q, 70), (q, 58)], 'c79a5c', 2) for q in range(24, 60, 7)]; [c.shape('f0c98a', E(q, 60, 3.4, 5)) for q in range(24, 60, 7)]; c.shape('d9573f', R(68, 64, 40, 7, 2)); c.shape('8fa9b8', R(10, 84, 108, 19)); text(c, 64, 83, '어묵  튀김', 'fbf6ea', 18)
    c = new('bed', 78, 30); c.shape('b98d68', R(2, 16, 73, 13, 1)); [c.shape('8fa973', E(9+q*12, 13, 8, 7)) for q in range(6)]; [c.fill(c.mask(E(6+q*7, 9+(q*5) % 8, 2.4, 2.4)), ('e8877a', 'f2cd72', 'fbf6ea')[q % 3]) for q in range(10)]
    c = new('trash', 50, 32); [c.shape(q, E(x, 20, 12, 11), E(x+2, 8, 3, 4)) for q, x in (('e8e2d4', 14), ('b9c4c0', 34))]
    c = new('fence', 98, 70); m = c.shape('b9ad98', R(0, 44, 98, 26)); c.wash(m, 6, 12, 10); [c.arc(8+q*13, 52+(q % 2)*10, 7, 5, 150, 400, '978b78') for q in range(7)]; [c.pen([(q, 4), (q, 43)], '7fb087') for q in range(2, 98, 7)]; [c.pen([(0, q), (97, q)], '7fb087') for q in (6, 18, 30)]; [c.pen([(q, 1), (q, 44)], '5a9468', 2.6) for q in (1, 49, 96)]
    c = new('barrier', 84, 89); c.shape('c3dde0', R(0, 4, 84, 48)); c.pen([(8, 40), (30, 10)], 'eaf5f4', 2); m = c.shape('a5857a', R(0, 50, 84, 39)); [c.pen([(x, 52), (x, 88)], '856a60') for x in range(4, 84, 7)]; [c.shape('8d959a', R(0, y, 84, 3)) for y in (2, 26, 49)]; c.shape('8d959a', R(0, 0, 5, 89))
    # 1.3 경의선숲길과 정류장
    c = new('bench', 76, 40); [c.shape('6a6466', R(q, 18, 4, 21)) for q in (12, 58)]; [c.shape('b98350', R(4, y, 67, 6, 1)) for y in (4, 12)]; c.shape('c9945c', R(2, 22, 71, 7, 1))
    c = new('stone', 74, 78); m = c.shape('b7b2a6', P((10, 77), (6, 30), (18, 8), (44, 3), (62, 16), (68, 48), (64, 77))); c.wash(m, 31, 18, 12); [c.arc(x, y, 6, 4, 160, 300, '938d82') for x, y in ((18, 26), (56, 34), (20, 62))]; text(c, 37, 14, '경의선', '5a5048', 17); text(c, 37, 34, '숲길', '5a5048', 19); [c.shape('a9b57c', P((q, 77), (q-3, 66), (q+5, 77))) for q in (8, 14, 60, 68)]
    c = new('pampas', 58, 76); [(c.pen([(28+q*.4, 75), (28+q, 24+abs(q)*.8)], '9aa06c', 1.6), c.shape('f0e2c0', E(28+q, 20+abs(q)*.8, 4.6, 14))) for q in (-20, -11, 0, 10, 20)]; [c.shape('a9b57c', P((28+q*.5, 75), (27+q*1.4, 50), (32+q*.5, 75))) for q in (-14, -5, 5, 14)]
    c = new('lamp', 24, 104); c.shape('5a5458', R(10, 18, 4, 85, 1)); c.shape('5a5458', R(6, 98, 12, 5, 1)); c.lit('fff3d2', E(12, 12, 8, 8)); c.shape('5a5458', R(5, 2, 14, 4, 2))
    c = new('shelter', 136, 98); [c.shape('8d959a', R(q, 14, 4, 83)) for q in (8, 90, 124)]; c.shape('c3dde0', R(12, 22, 78, 50)); c.pen([(20, 62), (44, 28)], 'eaf5f4', 2); c.shape('53718c', R(2, 6, 131, 10, 2)); c.shape('b98350', R(18, 74, 66, 6, 1)); [c.pen([(q, 80), (q, 96)], '6a6466', 2.4) for q in (24, 78)]; c.lit('fbf6ea', R(95, 20, 28, 60, 1)); c.lit('3f4a52', R(97, 23, 24, 18, 1)); text(c, 109, 22, '3분', 'ffcf6a', 11, glow=True); c.fill(c.mask(R(98, 45, 22, 32)), 'e8b7a6'); c.fill(c.mask(E(109, 57, 7, 7)), 'fff0c0'); text(c, 60, 4, '대흥역 정류장', 'fbf6ea', 11)
    c = new('flyer', 34, 44); [(c.shape(q, R(x, y, 15, 19)), [c.pen([(x+3, y+k), (x+11, y+k)], '8a7a70') for k in (5, 9, 13)]) for q, x, y in (('fbf6ea', 2, 2), ('f2cd72', 15, 14), ('e8a79c', 4, 23))]
    c = new('trafo', 46, 34); c.shape('9a9288', R(1, 6, 44, 4)); [(c.shape('c3c6c0', R(x, 9, 14, 22, 4)), c.pen([(x+3, 14), (x+3, 27)], 'e4e6e0'), c.shape('b0805a', R(x+5, 2, 4, 7, 1))) for x in (4, 28)]
    c = new('prop4_53', 66, 46); [c.shape(q, E(x, 34, r, r), R(x-r*.6, 34-r-3, r*1.2, 5, 1)) for q, x, r in (('a0664a', 48, 11), ('b57a58', 32, 9))]; pot(c, 12, 45, bloom='e8877a'); pot(c, 24, 45, bloom='f2cd72', s=.8)
    c = new('prop4_33', 42, 30); pot(c, 10, 29, bloom='e8877a', s=.9); pot(c, 27, 29, bloom='f2cd72', s=.9)
    c = new('prop5_53', 60, 46); [(c.shape('5a5054', E(q, 36, 9, 9)), c.shape('cfc8ba', E(q, 36, 5, 5))) for q in (11, 47)]; c.shape('6f93b5', P((8, 30), (16, 12), (21, 12), (24, 28), (44, 28), (50, 34), (20, 36))); c.shape('5a5054', R(26, 21, 16, 5, 2)); c.shape('d9584e', R(38, 5, 19, 17, 2)); text(c, 47.5, 4, '배달', 'fbf6ea', 10, face='Galmuri11'); c.pen([(17, 12), (12, 6), (8, 7)], w=2)
    return {k: v.image() for k, v in o.items() if (v.wobble(len(k)*7+v.w, .8) or True)}

def pieces():
    """날리는 조각과 비둘기. 잎과 색종이는 회색으로 그려 게임에서 색을 입힌다"""
    o = {}
    def new(n, w, h): c = Cel(w, h); o[n] = c; return c
    keep, cast.INK = cast.INK, (62, 40, 48)
    c = new('b_heart', 22, 20); c.shape('ee6b84', E(7, 7, 4.6, 4.6), E(14.4, 7, 4.6, 4.6), P((2.8, 8.6), (18.6, 8.6), (10.7, 17.4))); c.fill(c.mask(E(6.4, 5.8, 1.5, 1.3)), 'ffd7de')
    c = new('b_star', 24, 24); c.shape('ffd257', P(*[(12+(9 if i % 2 == 0 else 4.3)*math.cos(i*math.pi/5-1.57), 12.6+(9 if i % 2 == 0 else 4.3)*math.sin(i*math.pi/5-1.57)) for i in range(10)])); c.fill(c.mask(E(10, 10, 1.6, 1.3)), 'fff3c4')
    c = new('b_spark', 22, 22); c.fill(c.mask(P((11, 0), (13, 9), (22, 11), (13, 13), (11, 22), (9, 13), (0, 11), (9, 9))), 'fff0a8')
    c = new('b_note', 18, 24); c.shape('7a68b0', E(6.4, 18, 4, 3.2), R(8.6, 4, 2, 14), P((8.6, 3), (15, 6), (15, 11), (8.6, 8)))
    c = new('b_leaf', 24, 17); c.fill(c.mask(P(*[(11+9*math.cos(q)*(1 if math.cos(q) > 0 else .85), 8+5.6*math.sin(q)*(1-.34*math.cos(q))) for q in np.arange(0, 6.28, .22)], ), P((17, 5.6), (22, 8), (17, 10.4))), 'f4f4f4'); c.pen([(1.6, 9.4), (19, 8)], 'c4c4c4', 1.2); [c.pen([(q, 8.4), (q+2.6, 8.4+d*3)], 'd2d2d2') for q in (7, 12) for d in (-1, 1)]
    c = new('b_petal', 14, 12); c.fill(c.mask(E(7, 6, 6, 4.4)), 'f0f0f0'); c.fill(c.mask(E(5.4, 5, 2.4, 1.8)), 'ffffff')
    c = new('b_drop', 14, 18); c.shape('a9d9f0', E(7, 11, 4.4, 4.6), P((3, 9.6), (7, 2), (11, 9.6))); c.fill(c.mask(E(5.6, 11, 1.2, 1.8)), 'f2fbff')
    c = new('b_puff', 30, 24); c.shape('fffaf0', E(10, 13, 7.4, 7), E(19, 13, 7.4, 6.6), E(14.6, 8.6, 6.4, 5.6)); c.arc(10, 13, 3.6, 3, 30, 200, 'd8cdbd')
    c = new('b_bubble', 20, 20); c.arc(10, 10, 7.6, 7.6, 0, 360, '8fb9cc', 1.3); c.arc(10, 10, 4.8, 4.8, 200, 260, 'ffffff', 1.8)
    c = new('b_feather', 24, 12); c.shape('e4dfec', P((2, 6), (9, 2), (19, 3), (22, 6), (18, 9), (8, 10))); c.pen([(3, 6), (21, 6)], 'a59bb5')
    c = new('b_paper', 20, 18); c.shape('fffdf4', P((3, 4), (15, 2), (17, 13), (5, 15))); [c.pen([(6, q), (13.6, q-1)], 'a9b4c4') for q in (7, 10)]
    c = new('b_book', 24, 19); c.shape('cf7566', R(2, 3, 19, 13, 1.5)); c.shape('fffaf0', R(4, 12, 17, 3)); c.pen([(7, 7), (15, 7)], 'ffe4a8')
    c = new('b_orange', 21, 21); c.shape('f7a24a', E(10.4, 11.4, 7.6, 7.2)); c.fill(c.mask(E(8, 9, 2.4, 1.8)), 'ffd09a'); c.shape('74aa66', E(12.4, 3.6, 3, 1.6))
    c = new('b_acorn', 15, 19); c.shape('d99a55', E(7, 11.6, 4.6, 5.4)); c.shape('8f6243', E(7, 6.6, 5.6, 3)); c.pen([(7, 4), (8, 1.6)])
    for n, col in (('b_bee', 'ffd257'), ('b_fly', '6d6676')): c = new(n, 24, 21); [c.shape('f4fbff', E(q, 6, 3.6, 4)) for q in (9, 14)]; m = c.shape(col, E(12, 13, 7.4, 5.4)); [c.fill(m & c.mask(R(q, 7, 2, 12)), INK) for q in (9, 13)] if n == 'b_bee' else None; c.fill(c.mask(E(17, 12, 1, 1.2)), 'ffffff')
    c = new('b_fish', 30, 20); fish(c, 13, 10, 1.75)
    c = new('b_bread', 24, 20); c.shape('e9b46a', R(3, 3, 17, 13, 4)); c.fill(c.mask(R(5.6, 5.6, 11.8, 8, 2.4)), 'fbe8c0')
    c = new('b_box', 24, 21); c.shape('d3a86c', R(3, 4, 17, 13, 1)); c.pen([(11.5, 4), (11.5, 16)], 'f0dcb4', 2.4)
    c = new('b_leek', 13, 32); [c.shape('8ec07c', L(2.4, (6, 16), (6+q, 4))) for q in (-3, 0, 3)]; c.shape('fffdf4', L(4.2, (6, 17), (6, 27)))
    c = new('b_sock', 20, 24); m = c.shape('fffaf0', L(6.4, (7, 5), (7, 14), (13, 17))); c.fill(m & c.mask(R(2, 5, 11, 2.4)), 'e8877a')
    c = new('b_milk', 17, 25); c.shape('f9e593', R(3, 7, 10.6, 14.4, 4)); c.shape('7fae78', R(4.8, 3, 7, 4.4, 1)); c.arc(8.4, 14, 3, 3, 20, 160, 'd8a63a', 1.4)
    c = new('b_corn', 14, 13); c.shape('fff6d8', E(5, 5.4, 3, 2.8), E(9, 5.6, 3, 2.8), E(7, 8.6, 3, 2.6))
    c = new('b_fire', 22, 26); c.shape('ee6a4e', P((11, 2), (17, 11), (18, 17), (11, 23.4), (4, 17), (5, 11)), E(11, 17, 7, 6.4)); c.fill(c.mask(E(11, 18.4, 4, 4.4), P((8, 17), (11, 9), (14, 17))), 'ffd257')
    c = new('b_conf', 12, 9); c.fill(c.mask(R(1, 1, 10, 7, 1.4)), 'f2f2f2')
    for n in range(3):                                         # 비둘기: 서기, 쪼기, 날기
        c = new(f'bird{n}', 46, 40); y = 0 if n != 1 else 6
        [c.pen([(q, 29), (q, 35), (q+3, 35)], 'e6825a', 1.6) for q in (18, 24)] if n < 2 else None
        c.shape('b9b2c9', P((3, 20), (13, 18), (13, 26)), E(20, 23, 11.4, 7.6)); c.shape('9a92b2', E(30, 12+y, 6.4, 6)); c.fill(c.mask(R(24, 16+y*.6, 9, 4, 2)), '7fbfa6'); c.shape('f2b04e', P((35.6, 11+y), (41, 13.4+y), (35.6, 15+y))); c.shape('ffffff', E(31, 10.6+y, 2, 2)); c.fill(c.mask(E(31.4, 10.8+y, .9, 1)), INK)
        c.shape('8f88a8', E(17, 22, 7.6, 4.4)) if n < 2 else c.shape('8f88a8', P((12, 21), (6, 3), (17, 6), (24, 20)))
    cast.INK = keep; return {k: v.image(False) for k, v in o.items()}

def pave():
    """되풀이되는 바닥 두 장: 수채 얼룩이 번진 보도블록과 도로. 이음매가 없다"""
    Z = 2; W0, H0 = 576*Z, 384*Z; rng = np.random.default_rng(76); fy = np.minimum(np.arange(H0), H0-np.arange(H0))[:, None]/H0; fx = np.minimum(np.arange(W0), W0-np.arange(W0))[None, :]/W0*W0/H0; rad = np.hypot(fy*H0, fx*H0)
    def cloud(size): n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((H0, W0)))*np.exp(-(rad*size/H0)**2*2)).real; return n/n.std()
    for name, base in (('paving', 'eadfca'), ('road', 'bdbab8')):
        k = np.zeros((H0, W0, 3), np.float32)+np.array(cast.rgb(base), np.float32); a = cloud(70*Z); b = cloud(26*Z); k += np.tanh(a*1.4)[..., None]*4.5+np.tanh(b*2)[..., None]*2.2
        if name == 'paving':
            big = np.zeros((384*6, 576*6), np.uint8); cv2.setNumThreads(1); rec, seg = cv2.rectangle, cv2.line; up = lambda p: (p[0]*2, p[1]*2)
            for j in range(24):
                for i in range(16):
                    x, y = i*36+18*(j % 2), j*16; q = rng.random()
                    if q < .1: rec(big, up((x*3+4, y*3+4)), up((x*3+103, y*3+43)), 60, -1)
                    if rng.random() < .62: seg(big, up((x*3+int(rng.integers(0, 14)), y*3+int(rng.integers(-2, 3)))), up((x*3+108-int(rng.integers(0, 16)), y*3+int(rng.integers(-2, 3)))), 170, 5, cv2.LINE_AA)
                    if rng.random() < .5 and x+36 < 576: seg(big, up((x*3+108, y*3+int(rng.integers(0, 8)))), up((x*3+108+int(rng.integers(-2, 3)), y*3+48-int(rng.integers(0, 12)))), 170, 5, cv2.LINE_AA)
            m = cv2.resize(big, (W0, H0), interpolation=cv2.INTER_AREA)[..., None]/255.; k = k*(1-m*.34)+np.array([168, 146, 128], np.float32)*m*.34
        else:
            for _ in range(110): x, y = int(rng.integers(8, W0-30)), int(rng.integers(6, H0-6)); cv2.line(k, (x, y), (x+int(rng.integers(5, 20)), y+int(rng.integers(-2, 3))), tuple(float(v)-13 for v in cast.rgb(base)), 2, cv2.LINE_AA)
        Image.fromarray(np.clip(k, 0, 255).astype(np.uint8)).save(os.path.join(ROOT, 'toon', name+'.png'))

# ------------------------------------------------ 1.8 옆 마을 먹골
def rose(c, x, y, r, col='e8566c', leaf=True):
    """겹겹이 말린 장미 한 송이"""
    if leaf: c.fill(c.mask(E(x-r*1.05, y+r*.6, r*.6, r*.36), E(x+r*1.05, y+r*.5, r*.6, r*.36)), '7fae78')
    c.shape(col, E(x-r*.34, y+r*.1, r*.74, r*.7), E(x+r*.36, y+r*.12, r*.72, r*.7), E(x, y-r*.22, r*.72, r*.7))
    hi = tuple(min(255, v+34) for v in cast.rgb(col)); lo = tuple(max(0, v-46) for v in cast.rgb(col)); c.fill(c.mask(E(x-r*.12, y-r*.3, r*.42, r*.34)), hi)
    if r > 3: c.arc(x, y-r*.14, r*.34, r*.28, -40, 250, lo, .9); c.arc(x, y+r*.08, r*.72, r*.52, 20, 160, lo, .9)
def vine(c, pts, r, seed, cols=('e8566c', 'f59ab0', 'fbe3e2'), gap=9):
    """잎 덩굴을 깔고 장미를 흩뿌린다"""
    rng = np.random.default_rng(seed); seat = []
    for i in range(len(pts)-1):
        (x0, y0), (x1, y1) = pts[i], pts[i+1]; n = max(1, int(math.dist(pts[i], pts[i+1])/gap)); seat += [(x0+(x1-x0)*k/n, y0+(y1-y0)*k/n) for k in range(n)]
    seat.append(pts[-1]); c.shape('8fbf82', *[E(x+rng.uniform(-2, 2), y+rng.uniform(-2, 2), r*1.5, r*1.25) for x, y in seat])
    for x, y in seat: c.fill(c.mask(E(x+rng.uniform(-r, r), y-r*.4, r*.6, r*.4)), 'aad79a')
    for i, (x, y) in enumerate(seat): rose(c, x+rng.uniform(-r*.7, r*.7), y+rng.uniform(-r*.6, r*.6), r*rng.uniform(.55, .82), cols[int(rng.integers(len(cols)))], False)
def pear(c, x, y, r): c.shape('e6c56a', E(x, y, r, r*.95)); c.fill(c.mask(E(x-r*.3, y-r*.35, r*.36, r*.26)), 'f7e3a4'); [c.fill(c.mask(E(x+a*r, y+b*r, .7, .7)), 'b8923f') for a, b in ((.3, .1), (-.2, .4), (.5, .45), (.05, -.1))]; c.pen([(x, y-r*.8), (x+r*.2, y-r*1.35)], '7d5a3f', 1.4)
def d_pear(c, x, y, w, h):
    [c.pen([(x, y+17+r*16), (x+w, y+17+r*16)], 'c9b98f', 2) for r in range(2)]; [pear(c, x+9+i*15, y+10+r*16, 5.6) for r in range(2) for i in range(int((w-6)//15))]
    for i in range(3): u = x+2+i*(w/3); [pear(c, u+6+j*8, y+h-20-(j % 2)*3, 5) for j in range(3)]; c.shape('c39a68', R(u, y+h-16, w/3-3, 15)); c.pen([(u+2, y+h-8), (u+w/3-6, y+h-8)], '9f7a4d')
def d_mandu(c, x, y, w, h):
    for i, q in enumerate((x+w*.27, x+w*.74)):
        for k in range(3): c.shape('d9b27c', R(q-23, y+h-16-k*13, 46, 12, 2)); c.pen([(q-20, y+h-10-k*13), (q+20, y+h-10-k*13)], 'b08850'); 
        [(c.shape('fffaf0', E(q+a, y+h-44, 7, 5.4)), c.arc(q+a, y+h-45, 3, 2.4, 190, 350, 'd8c9b0')) for a in (-13, 0, 13)]; [c.pen([(q+a, y+h-54), (q+a+4, y+h-61), (q+a, y+h-68)], 'ffffff', 2) for a in (-8, 7)]
def d_ink(c, x, y, w, h):
    for i, t in enumerate(('먹', '봄', '웃음')): q = x+13+i*(w-22)/2.2; c.shape('fffdf4', R(q-10, y+3, 21, 44, 1)); c.shape('8a6a4a', R(q-12, y+1, 25, 3, 1), R(q-12, y+46, 25, 3, 1)); text(c, q, y+(12 if len(t) == 1 else 6), t, '3f383c', 19 if len(t) == 1 else 17, 17)
    c.shape('a9774f', R(x+4, y+h-14, w-8, 6)); c.shape('4a4448', R(x+16, y+h-20, 20, 7, 2)); [c.shape('8a5f48', L(2, (x+48+i*7, y+h-14), (x+50+i*7, y+h-29))) for i in range(4)]; [c.shape('3f383c', E(x+50+i*7, y+h-30, 1.8, 3)) for i in range(4)]
def d_rose(c, x, y, w, h):
    for r in range(2):
        for i in range(int((w-6)//17)): u = x+10+i*17+r*4; v = y+30+r*28; c.shape(('9fc6d6', 'f1e6d0')[(i+r) % 2], P((u-6, v), (u+6, v), (u+4, v+11), (u-4, v+11))); [rose(c, u+a, v-4-b, 4.6, ('e8566c', 'f59ab0', 'ffd36e', 'fbe9ea')[(i+r+k) % 4], False) for k, (a, b) in enumerate(((-4, 0), (4, 1), (0, 6)))]
def d_bike(c, x, y, w, h):
    for i, (q, col) in enumerate(((x+w*.3, 'e8566c'), (x+w*.72, '4f9fc0'))):
        b = y+h-12-i*3; [c.arc(q+d*14, b, 9, 9, 0, 360, w=1.8) for d in (-1, 1)]; [c.pen([(q+d*14, b-7), (q+d*14, b+7)], '9a9a98') for d in (-1, 1)]; c.pen([(q-14, b), (q-5, b-15), (q+9, b-15), (q+14, b)], col, 2.6); c.pen([(q-14, b), (q+1, b), (q+9, b-15)], col, 2.6); c.shape('5a5054', R(q-10, b-19, 9, 3, 1)); c.pen([(q+9, b-15), (q+7, b-21), (q+13, b-21)], w=2)
    [c.arc(x+14+i*22, y+12, 8, 8, 0, 360, '6d6468', 2.4) for i in range(int((w-10)//22))]
def d_stew(c, x, y, w, h):
    for i, t in enumerate(('김치', '된장', '부대')): text(c, x+16+i*(w-28)/2, y+2, t, 'b8392f', 17, 15)
    for q in (x+w*.28, x+w*.74): c.shape('5a4a48', R(q-17, y+h-22, 34, 14, 5)); c.shape('d9573f', E(q, y+h-22, 16, 5)); [c.fill(c.mask(R(q+a, y+h-25, 6, 4, 1)), 'fffaf0') for a in (-9, 3)]; [c.pen([(q+a, y+h-32), (q+a+4, y+h-38), (q+a, y+h-44)], 'ffffff', 2) for a in (-6, 6)]
SHOPS.update({
 21: ('eee6bd','stucco','flat',('배나무집 과일','f2cf5c','5a4a2a'),('b9c86a','f7f1e2'),d_pear,'9a8a4f',('먹골배','fff3d2','8a7a2a')),
 22: ('e3c3a3','brick','giwa',('뽀얀 손만두','b8392f','fff2cf'),('d9584e','f7f1e2'),d_mandu,'8a5f48',('만두','ffe08a','b8392f')),
 23: ('dccfb4','wood','giwa',('먹향 붓글씨','4a4448','f7eed9'),None,d_ink,'7d5a4a',('서예','f7eed9','4a4448')),
 24: ('f8e0e2','stucco','red',('빨간 장미꽃집','fff3ea','c0485a'),('ee8296','fbf3e4'),d_rose,'c0808a',('꽃','fff3d2','c0485a')),
 25: ('cfe0e6','tile','flat',('따르릉 자전거','4f8fb0','fbf6ea'),('6f9fbf','f7f1e2'),d_bike,'5f7890',None),
 27: ('d8b49a','brick','flat',('보글 찌개집','f0b04c','6f3527'),('c9574c','f7f1e2'),d_stew,'8a4f3c',('찌개','ffe08a','b8392f'))})
MOK = {21: (262, 272), 22: (258, 286), 23: (252, 280), 24: (256, 278), 25: (252, 262), 27: (258, 284), 26: (264, 452), 28: (262, 356), 29: (250, 338), 30: (256, 296)}
def glass(w, h):
    """동일로 네거리의 유리 고층 건물. 저층은 넓게, 위로 네모난 탑이 선다"""
    c = Cel(w+2, h); base = h-1; m = c.shape('cfd6d8', R(40, 14, w-80, base-14)); c.wash(m, 26, 40, 5); c.shape(CREAM, R(36, 9, w-72, 8, 1)); c.shape('a9b4b8', R(w/2-20, 1, 40, 9, 1))
    for f in range(8):
        y = 24+f*32; m = c.shape('8fbccf', R(50, y, w-100, 22, 1)); c.fill(m & c.mask(P((50+f*9, y), (76+f*9, y), (62+f*9, y+22), (36+f*9, y+22))), 'c5e2ea')
        for i in range(6): (c.lit('ffe7ae', R(51+i*(w-102)/6, y+1, (w-102)/6-1, 20), ) if (i*5+f*3) % 7 < 2 else None)
        [c.pen([(50+i*(w-100)/6, y), (50+i*(w-100)/6, y+22)]) for i in range(1, 6)]
    lo = base-168; m = c.shape('e6e2d6', R(6, lo, w-12, 168)); c.wash(m, 27, 34, 6); c.shape(CREAM, R(1, lo-6, w-2, 9, 1)); [art_tree(c, q, lo-6) for q in (22, w-24, w-40)]
    for f in range(2):
        y = lo+14+f*46; m = c.shape('7fb0c6', R(16, y, w-32, 34, 2)); [c.fill(m & c.mask(P((30+k*70, y), (52+k*70, y), (34+k*70, y+34), (12+k*70, y+34))), 'b9dae6') for k in range(4)]; [c.pen([(q, y), (q, y+34)], w=1.4) for q in np.arange(16, w-16, (w-32)/7)[1:]]
        [c.lit('ffe7ae', R(17+(w-32)/7*k, y+1, (w-32)/7-2, 32)) for k in ((1, 5) if f else (3,))]
    c.lit('4f7f9f', R(w/2-62, base-62, 124, 18, 3)); text(c, w/2, base-60, '묵동 유리빌딩', 'fbf6ea', 16, glow=True); c.lit(LIT, R(16, base-42, w-32, 41)); [c.pen([(q, base-42), (q, base)], w=2) for q in np.arange(16, w, (w-32)/6)[1:6]]; c.shape('8d959a', R(w/2-24, base-40, 48, 39, 1)); c.lit('fff3d2', R(w/2-20, base-37, 18, 36), R(w/2+3, base-37, 18, 36))
    [pot(c, q, base, bloom='f2cd72') for q in (14, w-14)]; c.wobble(26, .9, 44); return c.image()
def art_tree(c, x, y): c.shape('8fbf82', E(x, y-6, 7, 7), E(x+5, y-4, 5, 5))
def plaza(w, h):
    """층마다 간판이 다닥다닥 붙은 네거리 상가"""
    c = Cel(w+2, h); base = h-1; m = c.shape('ddd0bd', R(6, 14, w-12, base-14)); c.wash(m, 28, 34, 7); bricks(c, m, 'c2b29c', 28, 26); c.shape(CREAM, R(2, 9, w-4, 8, 1)); c.shape('7fa3bf', R(24, 1, 30, 10, 3))
    rows = [('솔잎 독서실', '8a6a4a', 'fff2cf'), ('도레미 피아노', 'f2d46a', '5a4436'), ('무지개 미술학원', '6fae90', 'fbf6ea')]; fh = (base-92-24)/3
    for f, (t, bg, fg) in enumerate(rows):
        y = 24+f*fh; m = c.shape('a9c7cf', R(16, y, w-46, fh*.5, 1)); [c.lit('ffe7ae', R(17+k*(w-46)/5, y+1, (w-46)/5-2, fh*.5-2)) for k in range(5) if (k*3+f*2) % 5 < 2]; [c.pen([(16+k*(w-46)/5, y), (16+k*(w-46)/5, y+fh*.5)], w=1.4) for k in range(1, 5)]
        if f == 1: [(c.shape('5a5054', E(40+k*46, y+fh*.4, 3, 2.4)), c.pen([(43+k*46, y+fh*.4), (43+k*46, y+fh*.16)], w=1.4)) for k in range(4)]
        if f == 2: [c.fill(c.mask(E(30+k*24, y+fh*.26, 5, 5)), q) for k, q in enumerate(('e8566c', 'f0a04c', 'ffd36e', '8fc08a', '7fb4d6', 'b89ad6'))]
        c.lit(bg, R(12, y+fh*.55, w-40, fh*.36, 2)); text(c, 12+(w-40)/2, y+fh*.55-(0 if fh > 60 else 1), t, fg, 20, glow=True)
    for i, (t, bg) in enumerate((('치과', '5fb0b8'), ('한의원', '8a9a5f'), ('태권도', 'd9584e'))): vsign(c, w-24, 24+i*fh, t, bg, 'fbf6ea', 19)
    y = base-90; c.lit('d9584e', R(8, y, w/2-12, 26, 2)); text(c, 8+(w/2-12)/2, y, '바삭 치킨', 'fff2cf', 20, glow=True); c.lit('5f8fb0', R(w/2+4, y, w/2-12, 26, 2)); text(c, w/2+4+(w/2-12)/2, y, '반짝 안경', 'fbf6ea', 20, glow=True)
    c.lit(LIT, R(14, y+32, w/2-24, 56)); c.lit(LIT2, R(w/2+10, y+32, w/2-24, 56)); [c.shape('e0994a', E(30+k*22, base-24, 8, 6)) for k in range(4)]; [c.pen([(26+k*22, base-30), (28+k*22, base-38)], 'ffffff', 2) for k in range(4)]; [(c.arc(w/2+28+k*30, y+48, 6, 5, 0, 360, w=1.6), c.arc(w/2+42+k*30, y+48, 6, 5, 0, 360, w=1.6)) for k in range(3)]; [c.pen([(w/2+12, y+58), (w-16, y+58)], 'b9b4a6', 2)]
    door(c, w/2-32, y+30, 24, 59, 'a86a4a'); door(c, w-44, y+30, 26, 59, '5f8096'); c.shape('cfc6b6', R(7, base-5, w-14, 5)); pot(c, 10, base, bloom='e8877a'); c.wobble(28); return c.image()
def station7(w, h):
    """7호선 출구: 올리브색 띠와 유리 지붕"""
    c = Cel(w, h); base = h-1; c.shape('8d959a', P((6, 30), (w-10, 30), (w-4, 40), (2, 40))); c.lit('d9ecec', P((12, 32), (w-15, 32), (w-12, 37), (9, 37))); m = c.shape('c3dde0', R(12, 40, w-26, base-54)); [c.pen([(q, 42), (q, base-14)], '8d959a', 2.4) for q in (12, 40, w-42, w-15)]; c.pen([(17, 100), (35, 62)], 'eaf5f4', 2)
    c.lit(LIT, P((34, base-12), (44, 64), (w-46, 64), (w-36, base-12))); [c.pen([(44-i*1.6, 72+i*8), (w-46+i*1.6, 72+i*8)], 'c0a478', 2) for i in range(7)]; [c.pen([(q1, 68), (q2, base-14)], '6f6a66', 2.6) for q1, q2 in ((48, 38), (w-50, w-40))]
    c.lit('6f7a2e', R(20, 42, w-42, 21, 2)); text(c, w/2+6, 42, '먹골역', 'fff8dc', 18, glow=True); c.shape('fff8dc', E(34, 52.5, 8, 8)); text(c, 34, 43, '7', '6f7a2e', 16)
    for q in (6, w-24): m = c.shape('cfc8ba', R(q, base-34, 18, 34, 1)); c.wash(m, int(q), 12)
    [rose(c, q, base-36, 5) for q in (10, 18, w-20, w-11)]; c.wobble(34, 1); return c.image()
def pillar7():
    c = Cel(30, 122); c.shape('4a4448', R(4, 4, 21, 117, 3)); c.lit('8a9638', R(4, 4, 21, 24, 3)); c.fill(c.mask(R(9, 9, 11, 11, 3)), '4a4448'); [c.fill(c.mask(E(q, 21, 1.6, 1.6)), '4a4448') for q in (11, 18)]; c.fill(c.mask(R(11, 11, 7, 4)), 'ffe7ae'); c.shape('8a9638', R(4, 104, 21, 5), line=False); text(c, 14.5, 52, '먹골', 'fff2cf', 15, 17, glow=True); return c.image()
def mokgol():
    o = {'prop7_150': station7(158*Q, 150*Q), 'pillar7': pillar7()}
    def new(n, w, h): c = Cel(w, h); o[n] = c; return c
    # 길을 가로지르는 장미 아치. 밤에는 전구가 켜진다
    for n, t in (('rosearch', '장미꽃빛거리'), ('rosearch2', None)):
        c = new(n, 266, 206); top = [(16+234*i/14, 78-54*math.sin(math.pi*i/14)) for i in range(15)]
        for x in (16, 250): c.shape('f7f1e2', R(x-4, 74, 8, 130, 2)); c.shape('d8cdb9', R(x-9, 194, 18, 11, 2))
        c.pen(top, 'f7f1e2', 7); vine(c, [(16, 184), (16, 84)]+top+[(250, 84), (250, 184)], 7, 5 if t else 8)
        [c.lit('fff0a8', E(x, y+13+3*(i % 2), 3.2, 3.6)) for i, (x, y) in enumerate(top) if i % 14]
        if t: c.lit('fff7ea', R(62, 40, 142, 27, 8)); text(c, 133, 42, t, 'd0445c', 21); [rose(c, x, 53, 7.6) for x in (62, 204)]
        else: c.lit('ff8fa4', E(121, 48, 14, 14), E(145, 48, 14, 14), P((108.5, 54), (157.5, 54), (133, 78)))
    # 장미터널: 뒤쪽 덩굴 벽과 앞쪽 기둥
    c = new('tunnel_b', 152, 150); [c.shape('b9c4b0', R(x-2.4, 20, 5, 129)) for x in (30, 106)]; c.pen([(0, 92), (152, 92)], 'b9c4b0', 3); vine(c, [(-8, 26), (160, 26)], 9, 11, gap=11); vine(c, [(-8, 58), (160, 58)], 7, 12, gap=13); [vine(c, [(x, 70), (x, 138)], 5, 20+x) for x in (30, 106)]
    c = new('tunnel_f', 152, 176); [c.shape('dfe6d4', R(x-3, 34, 6, 141, 1)) for x in (76,)]; vine(c, [(-10, 38), (28, 34), (76, 28), (124, 34), (162, 38)], 10, 31, gap=11); vine(c, [(-10, 19), (48, 14), (104, 14), (162, 19)], 9, 32, gap=12); [vine(c, [(x, 52), (x, 88)], 5.4, 33+x) for x in (76,)]; [vine(c, [(x, 158), (x, 167)], 6, 40+x, ('ffd36e', 'fbe3e2')) for x in (76,)]; [c.lit('fff0a8', E(x, y, 3, 3.4)) for x, y in ((14, 53), (34, 50), (54, 47), (98, 47), (118, 50), (138, 53))]
    c = new('rosebed', 104, 44); c.shape('b9a58c', R(3, 30, 98, 13, 3)); vine(c, [(10, 27), (94, 27)], 9, 51, gap=10); vine(c, [(18, 14), (86, 14)], 7, 52, gap=12)
    c = new('canola', 104, 40); rng = np.random.default_rng(6); [c.pen([(x, 38), (x+rng.uniform(-3, 3), 16)], '8fb867', 2) for x in range(6, 102, 6)]; c.shape('a8c97a', *[E(x, 33, 7, 6) for x in range(8, 102, 9)]); [c.fill(c.mask(E(x+a, y+b, 2.6, 2.4)), q) for x in range(6, 102, 5) for y in (int(rng.integers(8, 24)),) for a, b, q in ((-2, 0, 'ffd94f'), (2, 1, 'ffe680'), (0, -3, 'ffd94f'))]
    for n in range(2):
        c = new(f'duck{n}', 40, 30); c.shape('fffaf0', P((3, 14), (12, 14), (12, 22)), E(17, 20, 12, 7)); c.shape('fffaf0', E(27, 10+n, 6.4, 6)); c.shape('f2a03e', P((32, 9+n), (38, 11+n), (32, 14+n))); c.fill(c.mask(E(28.6, 9+n, 1.2, 1.5)), INK); c.arc(16, 19, 6, 4, 10, 170, 'c9bfae')
    c = new('heron', 48, 86); [c.pen([(q, 52), (q+1, 84)], '8a7a5f', 2) for q in (20, 27)]; c.shape('f4f6f6', P((2, 48), (14, 36), (14, 52)), E(23, 44, 13, 10)); c.shape('f4f6f6', L(5, (32, 40), (28, 26), (34, 14))); c.shape('f4f6f6', E(35, 11, 6, 5)); c.shape('f0b04c', P((40, 9), (47, 12), (40, 13))); c.fill(c.mask(E(37, 10, 1.2, 1.3)), INK); c.pen([(31, 8), (22, 5)], w=1.4); c.arc(21, 43, 9, 6, 20, 150, 'b9c4c8')
    c = new('parasol', 116, 128); c.shape('8d959a', R(56, 30, 4, 90)); m = c.shape('fbf3e4', P((58, 4), (112, 40), (4, 40))); [c.fill(m & c.mask(P((58, 4), (4+k*18, 41), (22+k*18, 41))), 'e8566c') for k in (0, 2, 4)]; c.shape('c39a68', R(14, 88, 88, 7, 1)); [c.shape('b0875a', R(q, 94, 4, 32)) for q in (18, 94)]; [pear(c, 24+i*14, 80, 7) for i in range(6)]; [pear(c, 31+i*14, 69, 7) for i in range(5)]; c.shape('fffaf0', R(38, 98, 40, 19, 2)); text(c, 58, 98, '꿀배!', 'c0485a', 15)
    c = new('wallpaint', 118, 60); m = c.shape('d9e8d2', R(2, 6, 114, 53, 1)); c.wash(m, 3, 20, 6); c.shape('b9ad98', R(0, 1, 118, 7, 1)); [rose(c, x, y, 8, q) for x, y, q in ((18, 30, 'e8566c'), (40, 22, 'f59ab0'), (98, 28, 'e8566c'))]; [c.pen([(x, y+7), (x, 57)], '7fae78', 2) for x, y in ((18, 30), (40, 22), (98, 28))]; text(c, 69, 32, '먹골', '4a4448', 24)
    return {k: v if isinstance(v, Image.Image) else (v.wobble(len(k)+7, .8) or v.image()) for k, v in o.items()}
# ------------------------------------------------ 2.1 거리뷰로 본 특징과 지하철역 안
def label(c, x, y, t, col, size=22, gap=None, face='Jua', mid=True, glow=False): text(c, x, y+size*.15, t, col, size, gap, face, mid, glow)
def lattice(c, x, y, w, h, seed=0):
    """대흥역과 먹골역 출구의 검은 격자무늬 난간"""
    for k in range(int(w//9)+1):
        q = x+k*9
        for j in range(int(h//9)): (c.pen([(q, y+j*9), (min(x+w, q+9), y+j*9+9)], '4a4a52', 1.5) if (k+j+seed) % 2 else c.pen([(min(x+w, q+9), y+j*9), (q, y+j*9+9)], '4a4a52', 1.5))
    c.shape('55555e', R(x-2, y-4, w+4, 4.4, 1)); c.shape('55555e', R(x-2, y+h-1, w+4, 3, 1)); [c.shape('55555e', R(q-2, y-5, 4, h+7, 1)) for q in np.linspace(x, x+w, max(2, int(w//46)+1))]
def granite(c, x, y, w, h, seed=0):
    rng = np.random.default_rng(seed); u = x
    while u < x+w-4: k = min(x+w-u, rng.uniform(13, 21)); m = c.shape(('d6cfc4', 'cbc3b8', 'dfd8cd')[int(rng.integers(3))], R(u, y, k-1, h, 2)); c.arc(u+k*.5, y+h*.5, k*.26, h*.25, 190, 330, 'a89f94'); u += k
def exit_(name, num, col, w=158*Q, h=150*Q):
    """지붕 없는 출구: 거친 화강암 받침, 검은 격자 난간, 아래로 내려가는 계단"""
    c = Cel(w, h); base = h-1; m = c.shape('6d6a70', P((30, 58), (w-32, 58), (w-24, base-14), (22, base-14)))
    for i in range(8): a = i/8; y0, y1 = 60+(base-76)*a**.9, 60+(base-76)*((i+1)/8)**.9; k = 24+16*a; c.shape(('8d8790', '9f9896', 'b3aba3', 'c5bdb2', 'd3cabd', 'ddd5c7', 'e6decf', 'ede6d7')[i], R(w/2-k-14, y0, k*2+28, (y1-y0)+1)); c.pen([(w/2-k-13, y1), (w/2+k+13, y1)], '8f867c', 1)
    c.pen([(w/2, 62), (w/2, base-18)], 'f0c04f', 2.4); lattice(c, 22, 38, w-46, 20, 1); granite(c, 18, 58, w-38, 9, 2)
    for x, s in ((4, 3), (w-28, 5)): lattice(c, x+2, 46, 20, base-66, s); granite(c, x, base-20, 24, 19, s)
    for x in (2, w-27): c.shape('d8d1c6', R(x, base-46, 12, 45, 2)); c.shape('e8e2d8', R(x-1, base-49, 14, 6, 2))
    c.shape('8d959a', R(26, 6, 3.4, 40)); c.shape('8d959a', R(w-32, 6, 3.4, 40)); c.lit(col, R(16, 4, w-34, 24, 3)); label(c, w/2+10, 4, name, 'fffbe8', 20, glow=True); c.shape('fffbe8', E(33, 16, 9, 9)); label(c, 33, 5.5, num, col, 18); c.wobble(int(num)+30, .8); return c.image()
def stone_office(w, h):
    """회색 돌벽 가운데로 초록 유리가 내려오는 백범로 사무실"""
    c = Cel(w+2, h); base = h-1; m = c.shape('d3ccc2', R(8, 14, w-16, base-14)); c.wash(m, 31, 34, 5); [c.pen([(10, y), (w-10, y)], 'bdb5aa') for y in range(30, int(base-60), 16)]; [c.pen([(x, y), (x, y+16)], 'bdb5aa') for y in range(30, int(base-70), 16) for x in range(22+(y//16 % 2)*14, int(w)-10, 28) if x < 64 or x > w-64]
    c.shape(CREAM, R(3, 9, w-6, 8, 1)); m = c.shape('93bfae', R(66, 24, w-132, base-96)); [c.fill(m & c.mask(P((66+q, 24), (86+q, 24), (66+q-34, base-72), (46+q-34, base-72))), 'c2e0d2') for q in (20, 70, 120)]; [c.pen([(66, y), (w-66, y)], '6d9a8a', 1.6) for y in range(34, int(base-76), 11)]
    [c.lit('ffe7ae', R(68, y, w-136, 9)) for y in (56, 111)]; c.shape('f4f4ee', P((78, 92), (104, 92), (108, 101), (82, 101))); c.lit('5f6fae', R(14, 24, 17, 62, 2)); label(c, 22.5, 24, '한의원', 'fbf6ea', 14, 17)
    y = base-66; c.lit('5a5f68', R(6, y, w-12, 24, 2)); label(c, w/2, y-1, '바른 한의원', 'fbf6ea', 19, glow=True); c.lit(LIT, R(14, y+28, w-28, 37)); [c.pen([(q, y+27), (q, base)], w=2) for q in (w*.32, w*.66)]; [c.shape(('d9584e', 'fbf6ea')[k % 2], E(26+d*(w-52), base-6-k*7, 6, 5)) for d in (0, 1) for k in range(5)]; c.wobble(31, .9); return c.image()
def corner_clinic(w, h):
    """네거리 모퉁이 삼층 건물: 층마다 긴 간판 띠와 파란 세로 현수막"""
    c = Cel(w+2, h); base = h-1; m = c.shape('c9c2b6', R(6, 34, w-12, base-34)); c.wash(m, 32, 30, 6); c.shape(CREAM, R(2, 29, w-4, 8, 1)); m = c.shape('6fa3cf', R(12, 4, 40, base-90, 2)); c.shape('fbf6ea', E(32, 40, 13, 14)); [c.fill(c.mask(E(q, 38, 1.6, 2)), INK) for q in (28, 36)]; c.arc(32, 43, 5, 3.6, 20, 160); label(c, 32, 60, '우리동네', 'fbf6ea', 16, 18)
    for f, (t, bg, fg) in enumerate((('맑은 이비인후과', '7f9fae', 'fffbe8'), ('쑥쑥 소아과', 'e8b04a', '5a4436'))):
        y = 44+f*66; c.shape('9fbcc4', R(58, y, w-72, 26, 1)); [c.lit('ffe7ae', R(59+k*(w-72)/5, y+1, (w-72)/5-2, 24)) for k in range(5) if (k+f) % 2]; [c.pen([(58+k*(w-72)/5, y), (58+k*(w-72)/5, y+26)], w=1.4) for k in range(1, 5)]; c.lit(bg, R(56, y+30, w-68, 27, 2)); label(c, 56+(w-68)/2, y+30, t, fg, 21, glow=True)
    y = base-74; c.lit('c9483d', R(10, y, w/2-8, 26, 2)); label(c, 10+(w/2-8)/2, y-1, '착한 약국', 'fff2cf', 20, glow=True); c.lit('4a7f5a', R(w/2+8, y, w/2-18, 26, 2)); label(c, w/2+8+(w/2-18)/2, y-1, '콩콩 커피', 'fbf6ea', 20, glow=True); c.lit(LIT, R(14, y+30, w/2-20, 43)); c.lit(LIT2, R(w/2+12, y+30, w/2-28, 43)); d_pharm(c, 16, y+26, w/2-46, 44); door(c, w/2-30, y+31, 22, 42, '7fa596'); [c.shape('8a5f48', E(w/2+30+k*26, base-16, 9, 3)) for k in range(3)]; [c.pen([(w/2+30+k*26, base-14), (w/2+30+k*26, base-2)], w=2) for k in range(3)]; c.wobble(32, .9); return c.image()
def d_clothes(c, x, y, w, h):
    c.pen([(x+3, y+10), (x+w-3, y+10)], '8d959a', 2); [c.shape(q, P((x+8+i*15, y+12), (x+19+i*15, y+12), (x+22+i*15, y+38), (x+5+i*15, y+38))) for i, q in enumerate(('e8566c', '7fb0d6', 'ffd36e', '8fc08a', 'b89ad6', 'f59ab0', 'fbf6ea')) if x+22+i*15 < x+w]; [(c.shape('f4e0c8', E(q, y+h-34, 5, 6)), c.shape(z, R(q-9, y+h-27, 18, 26, 5))) for q, z in ((x+18, 'd9584e'), (x+w-20, '6f8fb5'))]
SHOPS.update({33: ('e6ebe2','tile','flat',('초록 옷가게','3f8a62','fbf6ea'),('4fa376','3f8a62'),d_clothes,'5f8f76',None), 34: ('e9dcc6','brick','flat',('뭐든지 만물상','d9483f','fff2cf'),('e0564c','d9483f'),d_store,'8a5f48',None)})
MOK.update({31: (262, 372), 32: (268, 322), 33: (262, 264), 34: (262, 270)})
def places21():
    o = {'exit6': exit_('대흥역', '6', 'b5722c'), 'exit7': exit_('먹골역', '7', '6f7a2e')}
    def new(n, w, h): c = Cel(w, h); o[n] = c; return c
    c = new('kiosk', 150, 134); c.shape('efe6d8', R(12, 62, 126, 71, 2)); c.shape(CREAM, R(16, 70, 118, 30)); c.lit(LIT, R(18, 72, 114, 27)); d_mandu(c, 30, 58, 90, 41); m = c.shape('f0a3ac', P((14, 42), (136, 42), (148, 66), (2, 66))); [c.pen([(14+k*20, 43), (2+k*24, 65)], 'd9838f', 1.4) for k in range(1, 6)]; [c.shape('f0a3ac', E(8+k*12.2, 66, 6, 4)) for k in range(12)]; c.lit('c9433d', R(10, 8, 130, 33, 3)); c.shape('fffaf0', E(29, 24, 12, 12)); [c.fill(c.mask(E(q, 22, 1.4, 1.8)), INK) for q in (25, 33)]; c.arc(29, 26, 4, 3, 10, 170); label(c, 89, 9, '오늘 만두', 'ffe9b0', 25, glow=True); c.shape('d9d2c6', R(12, 100, 126, 7)); [c.shape('fbf6ea', R(q, 110, 26, 16, 1)) for q in (24, 60, 96)]; [label(c, q+13, 109, t, 'b8392f', 13) for q, t in ((24, '떡'), (60, '순대'), (96, '튀김'))]
    c = new('stools', 84, 34); [(c.shape('d9483f', E(q, 11, 13, 4.6)), c.shape('c23c34', P((q-9, 14), (q+9, 14), (q+12, 32), (q+7, 32), (q+5, 20), (q-5, 20), (q-7, 32), (q-12, 32)))) for q in (18, 62)]
    c = new('rack', 92, 74); c.pen([(8, 12), (84, 12)], '8d959a', 2.4); [c.pen([(q, 12), (q, 71)], '8d959a', 2.4) for q in (10, 82)]; [c.pen([(q-7, 72), (q+7, 72)], '8d959a', 2.4) for q in (10, 82)]; [(c.pen([(18+k*11, 12), (18+k*11, 16)]), c.shape(z, P((14+k*11, 16), (22+k*11, 16), (25+k*11, 46+(k % 3)*4), (11+k*11, 46+(k % 3)*4)))) for k, z in enumerate(('e8566c', 'fbf6ea', '7fb0d6', 'ffd36e', '8fc08a', 'b89ad6'))]; c.shape('fbf6ea', R(34, 52, 26, 16, 1)); label(c, 47, 50, '세일', 'd9483f', 15)
    c = new('rocks', 118, 40); rng = np.random.default_rng(21); [c.shape(('b9b4ac', 'c9c3ba', 'aaa59d')[int(rng.integers(3))], P(*[(x+(9+rng.uniform(-2, 3))*math.cos(q), y+(8+rng.uniform(-2, 2))*math.sin(q)) for q in np.arange(0, 6.2, .9)])) for y in (13, 29) for x in range(10+(y % 3)*3, 112, 17)]; [c.shape('8fb87a', E(x, 8, 7, 5)) for x in (22, 60, 98)]
    c = new('tent', 132, 116); [c.shape('8d959a', R(q, 44, 4, 71)) for q in (12, 116)]; m = c.shape('fff7ea', P((66, 4), (128, 40), (4, 40))); [c.fill(m & c.mask(P((66, 4), (4+k*25, 41), (29+k*25, 41))), 'f59ab0') for k in (0, 2, 4)]; c.shape('e8566c', R(4, 40, 124, 15, 2)); label(c, 66, 37, '장미축제', 'fffaf0', 17); c.shape(WOOD, R(14, 84, 104, 6)); c.shape('f6d7dc', R(16, 90, 100, 24)); [rose(c, 28+k*19, 80, 7, ('e8566c', 'f59ab0', 'ffd36e')[k % 3]) for k in range(5)]
    c = new('gymout', 74, 88); c.shape('4f9a78', R(33, 6, 6, 80)); c.shape('f0c04f', R(8, 6, 58, 6, 3)); [c.pen([(q, 12), (q, 34)], '8d959a', 2) for q in (14, 60)]; [c.shape('d9584e', R(q-7, 34, 14, 5, 2)) for q in (14, 60)]; c.shape('4f9a78', R(18, 60, 36, 6, 2)); c.shape('d9584e', E(20, 74, 9, 5)); c.shape('d9584e', E(52, 74, 9, 5)); c.shape('8d959a', R(16, 82, 40, 5, 2))
    c = new('roadsign', 96, 92); c.shape('8d959a', R(8, 4, 4, 87)); m = c.shape('4a6fb0', P((14, 10), (84, 10), (94, 21), (84, 32), (14, 32))); label(c, 50, 10, '동일로159길', 'fbf6ea', 15)
    # ---- 역 안
    c = new('train', 372, 118); m = c.shape('e6e4dc', R(-6, 8, 384, 100)); c.wash(m, 5, 40, 4); [c.fill(m & c.mask(R(-6, y, 384, h)), 'cfcfca') for y, h in ((78, 11), (100, 9))]; cols = ('d9584e', '6f8fb5', 'e8b04a', '8fc08a', 'b89ad6', 'f59ab0')
    for i, q in enumerate((98, 222)): c.lit('d4ecee', R(q, 26, 52, 34, 5)); [(c.shape(('5a4a48', '8a5540', '3f3840', 'a9a0a4')[(i*2+d) % 4], E(q+15+d*22, 46, 8, 8)), c.fill(c.mask(E(q+15+d*22, 48, 5.6, 5)), 'f4cfa8'), c.shape(cols[(i*2+d) % 6], R(q+5+d*22, 54, 20, 7, 2))) for d in (0, 1)]
    [c.lit('d4ecee', R(q, 26, 26, 34, 5)) for q in (4, 342)]; [c.shape('8d99a0', R(q, 20, 44, 82)) for q in (40, 164, 288)]; [c.shape('f0b04c', R(q, 104, 44, 4)) for q in (40, 164, 288)]
    c = new('tdoor', 24, 84); c.shape('eceae2', R(1, 1, 21, 81, 1)); c.lit('d4ecee', R(5, 9, 13, 36, 3))
    c = new('psd', 124, 124); [c.shape('c9ced0', R(q, 16, 5, 107)) for q in (0, 36, 82, 118)]; c.shape('b9c0c2', R(0, 2, 123, 16, 1)); m = c.shape('dfeeee', R(5, 20, 30, 102)); c.fill(m, 'dfeeee')
    c = new('gates', 128, 66); 
    for k in range(4): x = 3+k*34; c.shape('b9c0c4', R(x, 24, 18, 41, 3)); c.shape('8d979c', R(x-1, 19, 20, 8, 3)); c.lit(('8fd06a', '8fd06a', 'f0705c', '8fd06a')[k], R(x+5, 30, 8, 5, 1)); c.shape('f0705c', P((x+18, 36), (x+27, 38), (x+27, 50), (x+18, 52))) if k < 3 else None
    c = new('vend', 56, 98); c.shape('d9584e', R(3, 3, 50, 93, 4)); c.lit('fff3d2', R(8, 9, 30, 52, 2)); [c.shape(('8fc08a', 'ffd36e', '7fb0d6', 'f59ab0', 'fbf6ea')[(i+r*2) % 5], R(11+i*9, 13+r*16, 6, 11, 2)) for r in range(3) for i in range(3)]; c.shape('4a4448', R(9, 72, 28, 12, 2)); [c.shape('ffe08a', E(46, 22+k*9, 2.6, 2.6)) for k in range(4)]; label(c, 27, 82, '음료', 'fffaf0', 11)
    c = new('metromap', 110, 84); c.shape('8d959a', R(2, 2, 106, 66, 3)); m = c.lit('fbf8ee', R(7, 7, 96, 56, 1)); [c.pen(p, z, 3) for p, z in (([(12, 20), (40, 20), (56, 38), (98, 38)], 'b5722c'), ([(20, 56), (40, 44), (60, 24), (94, 14)], '7d8a34'), ([(14, 40), (36, 34), (70, 52), (98, 54)], '4fa376'), ([(52, 10), (52, 60)], '5f8fd0'))]; [c.shape('ffffff', E(x, y, 2.6, 2.6)) for x, y in ((40, 20), (56, 38), (60, 24), (40, 44), (52, 30))]; [c.shape('8d959a', R(q, 68, 5, 15)) for q in (20, 84)]
    c = new('mbench', 104, 40); c.shape('d3a26c', R(3, 14, 98, 9, 2)); [c.shape('8d959a', R(q, 23, 5, 16)) for q in (12, 48, 86)]; [c.pen([(q, 5), (q, 14)], '8d959a', 2) for q in (36, 68)]
    c = new('cycle', 74, 82); c.arc(50, 60, 17, 17, 0, 360, w=3); c.shape('d9584e', E(50, 60, 9, 9)); c.pen([(24, 74), (34, 38), (52, 58)], '5f8fb5', 4); c.pen([(50, 60), (56, 26), (48, 22)], '5f8fb5', 4); c.shape('4a4448', R(24, 32, 20, 6, 3)); c.shape('8d959a', R(10, 74, 58, 6, 2)); c.lit('8fd0e8', R(48, 8, 20, 14, 2))
    c = new('weights', 92, 84); [c.shape('8d959a', R(q, 6, 5, 76)) for q in (10, 76)]; c.shape('8d959a', R(8, 4, 75, 6, 2)); [c.shape(z, R(26+k*3, 44+k*9, 40-k*6, 8, 1)) for k, z in enumerate(('d9584e', 'f0c04f', '5f8fb5'))]; c.pen([(46, 10), (46, 44)], w=2); c.pen([(28, 24), (64, 24)], '4a4448', 4); c.shape('4a4448', R(20, 74, 52, 7, 3))
    c = new('gymsign', 176, 34); c.lit('3f8a9a', R(3, 3, 170, 28, 5)); label(c, 88, 2, '지하철 운동방', 'fffbe8', 24, glow=True)
    c = new('locker', 100, 82); [(c.shape(('f0c04f', '7fb0c6')[(i+r) % 2], R(3+i*24, 3+r*26, 23, 25, 1)), c.shape('4a4448', E(21+i*24, 16+r*26, 1.6, 1.6)), label(c, 11+i*24, 4+r*26, str(i+r*4+1), 'fffbe8', 13)) for r in range(3) for i in range(4)]
    c = new('booth', 116, 104); c.shape('e6e2d6', R(3, 24, 110, 79, 2)); c.lit('4a6fb0', R(1, 3, 114, 22, 3)); label(c, 58, 1, '고객안내', 'fbf6ea', 18, glow=True); c.lit(LIT, R(12, 34, 92, 36, 2)); c.shape(SKIN_, R(48, 40, 22, 21, 9)); c.shape('4a5a80', R(46, 35, 26, 9, 4)); [c.fill(c.mask(E(q, 51, 1.4, 1.8)), INK) for q in (54, 64)]; c.arc(59, 53, 4, 3, 20, 160); c.shape('5f7fb0', R(44, 61, 30, 9, 3)); c.shape('d9b27c', R(6, 70, 104, 7, 1))
    c = new('hang6', 190, 40); [c.pen([(q, 0), (q, 9)], w=2) for q in (30, 160)]; c.lit('3f3c44', R(3, 8, 184, 28, 3)); c.shape('b5722c', E(24, 22, 10, 10)); label(c, 24, 10, '6', 'fffbe8', 20); label(c, 106, 9, '신내  ·  응암 방면'.replace('·', '/'), 'fffbe8', 18, glow=True)
    c = new('hang7', 190, 40); [c.pen([(q, 0), (q, 9)], w=2) for q in (30, 160)]; c.lit('3f3c44', R(3, 8, 184, 28, 3)); c.shape('7d8a34', E(24, 22, 10, 10)); label(c, 24, 10, '7', 'fffbe8', 20); label(c, 106, 9, '장암 / 석남 방면', 'fffbe8', 18, glow=True)
    c = new('escal', 120, 250); m = c.shape('cfc8ba', R(4, 4, 112, 244)); [c.shape(('e4dccb', 'd6cdbb')[i % 2], R(14, 10+i*13, 92, 12)) for i in range(18)]; [c.shape('6f9fc0', R(q, 4, 6, 244, 3)) for q in (6, 108)]; c.pen([(60, 10), (60, 244)], 'f0c04f', 3)
    c = new('outstair', 120, 120); [c.shape(('e8e0d0', 'dcd3c2', 'd0c7b5', 'c4bba9', 'b8af9e', 'aca392', 'a09786')[6-i], R(14+i*0, 104-i*15, 92, 15)) for i in range(7)]; [c.pen([(q, 112), (q, 12)], '8d959a', 3) for q in (12, 108)]; c.lit('ffd257', R(26, 2, 68, 22, 4)); label(c, 60, 1, '나가는 곳', '4a4448', 16)
    return {k: v if isinstance(v, Image.Image) else (v.wobble(len(k)+9, .7) or v.image()) for k, v in o.items()}
SKIN_ = 'f4cfa8'

# ------------------------------------------------ 차 안과 큰 버스
def cabin(bus):
    """전철과 버스 안 480×240. 창문은 뚫어 두고 게임에서 뒤로 풍경을 흘려보낸다"""
    W, H = 480, 240; c = Cel(W, H); wall, seat, trim = ('dfe9ea', '5f9ad0', '8fc3dc') if bus else ('efeae0', 'd98a4a', 'c98d3f')
    m = c.mask(R(0, 0, W, H)); c.fill(m, wall); c.wash(m, 3, 60, 5); m = c.shape('f7f3ea', R(-6, -6, W+12, 32)); [c.lit('fffbe0', R(q, 6, 96, 9, 4)) for q in range(12, W, 120)]
    for i, q in enumerate(range(18, W, 80)):                    # 천장 광고
        if not bus and i % 3 == 2: continue
        c.shape(('fff2c7', 'ffd9d0', 'd5ecd8', 'dbe6f7', 'fbe3b8', 'eadcf2')[i % 6], R(q, 30, 60, 18, 1)); text(c, q+30, 31.5, ('붕어빵 데이', '장미축제', '만두 최고', '책 읽자', '가을 산책', '단짝 할인')[i % 6], '8a5a48', 12)
    f = c.mask(R(0, 186, W, 60)); c.fill(f, 'b9b2ac' if bus else 'c9c0b4'); c.wash(f, 5, 30, 6); c.pen([(0, 186), (W, 186)], w=2); [c.fill(c.mask(E(q+(y % 3)*7, y, 1.6, 1)), 'a39b95') for y in range(194, H, 9) for q in range(4, W, 23)]
    c.fill(c.mask(R(0, 122, W, 5)), trim); hole = []
    if bus:
        for q in range(8, W, 120):
            c.shape('8d99a0', R(q-3, 54, 110, 64, 9)); hole.append(R(q+3, 60, 98, 52, 6)); c.shape('8d99a0', R(q+49, 60, 4, 52))
        for q in range(14, W, 60):                              # 앞을 보고 앉는 두 줄 의자
            c.shape(seat, R(q, 118, 34, 44, 8)); c.shape('7fb4e0', R(q+4, 122, 26, 14, 5)); c.shape(seat, R(q-2, 152, 46, 13, 5)); c.shape('8d959a', R(q+6, 165, 5, 24), R(q+30, 165, 5, 24)); c.arc(q+17, 118, 9, 6, 180, 360, 'f0c04f', 3)
    else:
        for q in (20, 260):
            c.shape('b9c0c2', R(q-4, 52, 132, 68, 8)); hole.append(R(q+2, 58, 58, 54, 6)); hole.append(R(q+64, 58, 58, 54, 6))
            c.shape(seat, R(q-8, 124, 140, 34, 6)); [c.pen([(q-8+k*23.3, 127), (q-8+k*23.3, 156)], 'b56d35', 1.4) for k in range(1, 6)]; c.shape('e8a05e', R(q-10, 152, 144, 13, 5)); c.shape('a9a29a', R(q-4, 165, 132, 21))
        for q in (162, 402):                                    # 출입문
            c.shape('d9dcda', R(q, 46, 80 if q < 400 else 90, 140, 3)); 
            for k in (0, 1): c.shape('f0ede4', R(q+3+k*38, 50, 35, 135, 2)); hole.append(R(q+9+k*38, 60, 23, 56, 5))
            c.fill(c.mask(R(q+2, 182, 76, 4)), 'f0b04c'); c.lit('4a4448', R(q+14, 34, 50, 11, 2)); text(c, q+39, 33.6, '나가는 문', 'ffe08a', 10)
    c.wobble(81+bus, .8); 
    for f_ in c.late: f_()
    c.late = []; m = c.mask(*hole); c.a[c.grow(m, c.lw*1.4) & ~m] = (*INK, 255); c.a[m] = 0
    return Image.fromarray(cast.settle(c.a, c.em))
def big_bus():
    """타고 내리는 큰 버스 300×140. 문 자리는 열려 있고 문짝은 따로 그린다"""
    c = Cel(300, 140); y = 124; m = c.shape('6faed0', R(6, 10, 286, 106, 12)); c.wash(m, 4, 40, 6); c.fill(m & c.mask(R(6, 74, 286, 15)), 'f7f1e2'); c.fill(m & c.mask(R(6, 104, 286, 12)), '5a93b8'); c.shape('5a93b8', R(40, 3, 70, 9, 3)); c.shape('5a93b8', R(150, 3, 44, 9, 3))
    for i, q in enumerate((16, 60, 104, 148)):
        c.lit('d4ecee', R(q, 24, 38, 40, 5)); c.pen([(q+5, 50), (q+17, 28)], 'f4fbfa', 2.4)
        if i != 2: z = ('e8877a', '8fc08a', '', 'f0c04f')[i]; c.shape(('5a4038', 'cfc8c4', '', '3f3840')[i], E(q+20, 44, 9.5, 9.5)); c.fill(c.mask(E(q+20, 46.5, 7, 6.4)), 'f4cfa8'); [c.fill(c.mask(E(q+20+d, 46, 1, 1.3)), '4a3a40') for d in (-3, 3)]; c.shape(z, R(q+9, 54, 22, 9, 3))
    c.shape('4f4650', R(196, 22, 40, 92, 3)); c.fill(c.mask(R(200, 26, 32, 78)), 'ffe9b8'); c.fill(c.mask(R(200, 82, 32, 22)), 'd9b88a'); c.shape('c9a074', R(198, 100, 36, 12, 1)); c.pen([(228, 40), (228, 96)], 'f0c04f', 3)
    c.lit('d4ecee', P((246, 24), (284, 24), (289, 66), (246, 66))); c.shape('4a5a80', E(266, 40, 9, 8)); c.fill(c.mask(E(266, 44, 7, 6)), 'f4cfa8'); [c.fill(c.mask(E(q, 44, 1, 1.3)), '4a3a40') for q in (265, 270)]; c.shape('5f7fb0', R(256, 52, 20, 13, 4)); c.lit('fff3d2', E(288, 94, 4, 6)); c.shape('d9584e', R(6, 88, 5, 12)); c.shape('3f3c44', R(284, 28, 9, 22, 3))
    [c.fill(c.mask(E(q, 81.5, 3.6, 3.6)), 'd9584e') for q in range(24, 190, 18)]
    for q in (52, 262): c.shape('5a5054', E(q, y-2, 16, 15)); c.shape('d8d4c8', E(q, y-2, 7.6, 7.2)); c.shape('8d959a', E(q, y-2, 2.6, 2.6))
    c.wobble(47, .8); return c.image()
def bus_door():
    c = Cel(22, 90); c.shape('6faed0', R(1, 1, 18, 86, 1)); c.lit('d4ecee', R(4, 6, 12, 50, 2)); c.fill(c.mask(R(1, 60, 18, 12)), 'f7f1e2'); return c.image()
def ride():
    S = Image.new('RGBA', (960, 1240)); S.paste(cabin(False), (0, 0)); S.paste(cabin(True), (0, 480)); S.paste(big_bus(), (0, 960)); S.paste(bus_door(), (620, 960)); S.save(os.path.join(ROOT, 'toon', 'ride.png')); print('ride', S.size)

def pears(): return [(f'shop{j}', (lambda w, h: {26: lambda: glass(w, h), 28: lambda: plaza(w, h), 29: lambda: flats(w, h, 'c07a64', 33, 4), 30: lambda: flats(w, h, 'e0cba9', 35, 3), 31: lambda: stone_office(w, h), 32: lambda: corner_clinic(w, h)}.get(j, lambda: shop(j, w, h))())(round(MOK[j][0]*Q), round(MOK[j][1]*Q))) for j in MOK]

def tower(w, h, k):
    c = Cel(w, h); wall, band = [('eadfca', 'dcaa8e'), ('dfddd4', 'a9b9b9'), ('ecE3d3'.lower(), 'cdb894')][k]; m = c.shape(wall, R(2, 12, w-4, h), R(w*.3, 3, w*.4, 12)); c.wash(m, k, 30, 6); c.fill(c.mask(R(w*.4, 13, w*.2, h)), band)
    for y in range(20, h, 13):
        for x in (8, 23, w-34, w-19): (c.glow if (x*7+y*3+k*5) % 5 < 2 else c.fill)(c.mask(R(x, y, 10, 7, 1)), LIT if (x*7+y*3+k*5) % 5 < 2 else 'b3c6ca')
        c.pen([(4, y+9), (w*.36, y+9)], 'd3c8b4'); c.pen([(w*.64, y+9), (w-5, y+9)], 'd3c8b4')
    c.wobble(k+60, 1, 40); return c.image(False)

def title(parts):
    """시작 화면: 해 질 녘 대흥역 골목. 가운데 세로 1/3만 보여도 그림이 되게 짠다"""
    P_ = dict(parts); W0, H0, G = 630, 420, 236; c = Cel(W0, H0); full = np.ones((H0*DR, W0*DR), bool); y = np.arange(H0*DR)[:, None]/DR+np.zeros((1, W0*DR)); c.fill(full, '7f8fc0')
    for lo, col in ((0, '7f8fc0'), (34, '9a9ac6'), (66, 'bfa3c0'), (98, 'e0a9ae'), (128, 'f0b79a'), (158, 'f8cf9c'), (190, 'fbe3b4')): c.fill(full & (y >= lo+5*np.sin(np.arange(W0*DR)/DR/37.)[None, :]), col)
    c.fill(c.mask(E(368, 118, 21, 21)), 'fff0c0')
    for q in ((60, 60, 34, 9), (88, 54, 24, 10), (262, 44, 30, 8), (288, 38, 22, 10), (470, 72, 36, 9), (505, 66, 24, 10), (330, 92, 26, 6)): c.fill(c.mask(E(*q), E(q[0]+q[2]*.6, q[1]+3, q[2]*.8, q[3]*.7)), 'fbdcc8')
    c.fill(c.mask(P((0, 214), (120, 176), (215, 188), (286, 150), (330, 142), (390, 168), (470, 190), (560, 170), (630, 200), (630, 260), (0, 260))), 'a98fae'); c.fill(c.mask(R(322, 108, 4, 40), E(324, 112, 6, 5), R(323, 92, 2, 20)), '8d779a')
    for j, col in enumerate(('d5a5ad','b691ab','957f9f')):
        ridge = [(i, 161+16*j+11*math.sin(i*.031+j)+4*math.sin(i*.092+2*j)+2*math.cos(i*.31)) for i in range(0,633,4)]
        c.fill(c.mask(P(*ridge,(632,246),(0,246))),col)
    sheet = c.image(False).convert('RGBA'); sheet.putalpha(255); f = os.path.join(ROOT, 'toon', 'sky.png')
    if os.path.exists(f):                                      # 노을 구름을 겹겹이
        sky = Image.open(f).convert('RGBA')
        for box, u, v, k, t in (((0, 0, 420, 200), 560, 96, 1.1, (255, 196, 176)), ((430, 0, 790, 200), 250, 150, .8, (255, 206, 178)), ((0, 210, 400, 350), 420, 20, 1.2, (246, 170, 176)), ((410, 210, 810, 310), 700, 200, .9, (255, 214, 170)), ((0, 360, 480, 470), 60, 60, 1.1, (236, 164, 186))):
            q = sky.crop(box); q = q.resize((int(q.width*k), int(q.height*k)), Image.LANCZOS); a = np.asarray(q).copy(); a[..., :3] = (a[..., :3]*(np.array(t)/255)).astype(np.uint8); a[..., 3] = (a[..., 3]*.9).astype(np.uint8); sheet.alpha_composite(Image.fromarray(a), (u, v))
    def put(n, x, base, flip=False): im = P_[n]; im = im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im; a = np.asarray(im).copy(); a[a[..., 3] > 0, 3] = 255; im = Image.fromarray(a); sheet.alpha_composite(im, (max(0, x)*HD, base*HD-im.height), (max(0, -x)*HD, 0))
    for n, x in (('tower1', 196), ('tower0', 262), ('tower2', 344), ('tower1', 400)): put(n, x, G-6)
    g = Cel(W0, H0); m = g.mask(R(0, G-8, W0, H0)); g.fill(m, 'd8cdb9'); g.wash(m, 4, 46, 7); road = g.mask(P((270, G-8), (360, G-8), (470, H0), (160, H0))); g.fill(road, 'a9a2a0'); g.wash(road, 5, 40, 6)
    for a, b, col in ((.06, .2, '86b09a'), (.3, .5, 'cf8a7c'), (.66, 1.0, '86b09a')): h = H0-G+8; g.fill(road & (y >= G-8+h*a) & (y < G-8+h*b), col)
    for k in range(7): x0 = 262+k*16; g.fill(road & (np.abs(y-(G+22)) < 9) & g.mask(P((x0-8, G+32), (x0, G+32), (x0+10, G+12), (x0+2, G+12))), 'f3d27c')
    [g.pen([(270-i*110/184, G-8+i), (270-(i+9)*110/184, G+1+i)], 'f7eed9', 2) for i in range(0, 176, 18)]; [g.pen([(360+i*110/184, G-8+i), (360+(i+9)*110/184, G+1+i)], 'f7eed9', 2) for i in range(0, 176, 18)]
    sheet.alpha_composite(g.image(False))
    for i,x in enumerate((-62,101,390,552)): put('roof%d'%i,x,49 if i in (1,2) else 34)
    for n, x, b, f in (('shop1', -58, G+4, 0), ('shop2', 92, G+14, 0), ('shop18', 380, G+14, 0), ('shop9', 560, G+4, 0), ('pillar', 66, G+36, 0), ('prop1_158', 480, G+44, 0), ('trash', 352, G+24, 0), ('bike', 214, G+34, 0), ('det12_53', 312-0, G+6, 0), ('det4_54', 246, G+8, 0)): put(n, x, b, f)
    k = Cel(W0, H0); 
    for x, b in ((250, G+10), (372, G+16)): k.shape('a8a29a', R(x, 40, 6, b-40)); k.shape('a8a29a', R(x-15, 56, 36, 4)); [k.shape('c3c6c0', R(x+d, 60, 9, 16, 3)) for d in (-13, 10)]
    for d in (0, 6, 13): k.pen([(0+i*21, 58+d+26*math.sin(math.pi*((i*21) % 253)/253)) for i in range(13)], '6a5a62', 1); k.pen([(252+i*10, 58+d+17*math.sin(math.pi*i/12)) for i in range(13)], '6a5a62', 1); k.pen([(374+i*21, 58+d+24*math.sin(math.pi*i/13)) for i in range(14)], '6a5a62', 1)
    sheet.alpha_composite(k.image(False)); sheet.convert('RGB').save(os.path.join(ROOT, 'toon', 'title.png'))

def extra_font():
    """주아체에 없는 기호(… — · ♪ ♥ → ← ×)를 직접 그려 보탠다. 없으면 화면에 네모로 나온다"""
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    def ring(p, x, y, rx, ry): q = [(round(x+rx*math.cos(-i*math.pi/8)/(1 if i % 2 == 0 else math.cos(math.pi/8))), round(y+ry*math.sin(-i*math.pi/8)/(1 if i % 2 == 0 else math.cos(math.pi/8)))) for i in range(16)]; p.moveTo(q[0]); [p.qCurveTo(q[i], q[(i+1) % 16]) for i in range(1, 16, 2)]; p.closePath()
    def shape(p, pts): p.moveTo(pts[0]); [p.lineTo(v) for v in pts[1:]]; p.closePath()
    def arrow(p, d): m = lambda x: x if d > 0 else 800-x; q = [(m(x), y) for x, y in ((90, 330), (90, 430), (430, 430), (430, 590), (720, 380), (430, 170), (430, 330))]; shape(p, q if d > 0 else q[::-1])
    def make(n):
        p = TTGlyphPen(None)
        if n == 'ellipsis': [ring(p, x, 90, 62, 62) for x in (130, 350, 570)]
        if n == 'emdash': shape(p, [(60, 300), (60, 390), (700, 390), (700, 300)])
        if n == 'middot': ring(p, 150, 350, 64, 64)
        if n == 'note': ring(p, 210, 120, 130, 100); shape(p, [(270, 120), (270, 740), (340, 740), (340, 120)]); shape(p, [(300, 740), (560, 600), (560, 480), (300, 610)])
        if n == 'heart': ring(p, 250, 480, 170, 170); ring(p, 510, 480, 170, 170); shape(p, [(95, 420), (665, 420), (380, 60)])
        if n == 'right': arrow(p, 1)
        if n == 'left': arrow(p, -1)
        if n == 'times': shape(p, [(110, 170), (320, 380), (110, 590), (180, 660), (390, 450), (600, 660), (670, 590), (460, 380), (670, 170), (600, 100), (390, 310), (180, 100)])
        return p.glyph()
    use = {'ellipsis': (0x2026, 700), 'emdash': (0x2014, 760), 'middot': (0xB7, 300), 'note': (0x266A, 620), 'heart': (0x2665, 760), 'right': (0x2192, 800), 'left': (0x2190, 800), 'times': (0xD7, 780)}; order = ['.notdef', 'space']+list(use)
    b = FontBuilder(1000, isTTF=True); b.setupGlyphOrder(order); b.setupCharacterMap({32: 'space', **{v[0]: k for k, v in use.items()}}); b.setupGlyf({n: make(n) for n in order}); b.setupHorizontalMetrics({n: (use[n][1] if n in use else 300, 0) for n in order}); b.setupHorizontalHeader(ascent=800, descent=-200); b.setupNameTable({'familyName': 'TinyExtra', 'styleName': 'Regular'}); b.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200); b.setupPost(); b.save(os.path.join(ROOT, 'fonts', 'Extra.ttf'))

def retitle():
    """시작 화면만 다시: python tools/art.py title (atlas.png에서 조각을 꺼내 쓴다)"""
    import re
    a = Image.open(os.path.join(ROOT, 'toon', 'atlas.png')); at = {m[0]: a.crop((int(m[1]), int(m[2]), int(m[1])+int(m[3]), int(m[2])+int(m[4]))) for m in re.findall(r'"(\w+)":\[(\d+),(\d+),(\d+),(\d+)\]', open(os.path.join(ROOT, 'cells.gd'), encoding='utf8').read())}; title(list(at.items()))
def shopfronts():
    """가게 몇 채만 미리 보기: python tools/art.py peek"""
    W = lambda v: round(v*Q); ims = [shop(j, W(FACADES[j][2]), W(FACADES[j][3])) for j in (0, 1, 2, 4, 5, 6, 8, 13)]; o = Image.new('RGB', (max(i.width for i in ims)*4, max(i.height for i in ims)*2), (205, 212, 205)); [o.paste(i, (k % 4*o.width//4, k//4*o.height//2), i) for k, i in enumerate(ims)]; o.save('/tmp/peek.png')
def street_cels():
    """동네 생활 원화. 96×72, 한 동작당 16장. 선과 색은 기존 상점과 공유한다."""
    sheet=Image.new('RGBA',(96*HD*16,72*HD*9))
    skin,ink,hair,red,gold,blue='ffd2a8','59404a','704339','df6153','ffcc61','74aaa9'
    def person(c,x,y,smile=False,customer=False):
        c.shape(hair,E(x-2,y-4,13.5,13))
        if not customer: c.shape(hair,E(x-10,y-13,6.5,6))
        c.shape(skin,R(x-12,y-10,25,22,10),E(x-11,y+2,3,3))
        c.shape(hair,E(x-6,y-9,7,4),E(x+2,y-10,7,4),E(x+8,y-8,4,3))
        for d in [-1,1]:
            u=x+2+4*d
            if smile: c.arc(u,y+1,2,1.8,192,345,ink,1.3)
            else: c.fill(c.mask(E(u,y+.4,1,1.65)),ink)
            c.fill(c.mask(E(x+2+7*d,y+4,2.1,1.3)),'ef9576')
        c.arc(x+3,y+4,2.4,2.,8,160,ink,1)
    def cook(c,a):
        s,h=math.sin(a),math.cos(a)
        x=33+s*2
        c.shape('f8e4c4',R(x-15,31,30,35,9))
        c.shape(red,R(x-10,37,18,28,4))
        person(c,x,23+h*1.6,h>.81)
        c.shape('fff4df',L(3.2,(x-11,16+h*1.6),(x+10,10+h*1.6)))
        c.shape('ffe6c8',L(8,(x-9,40),(x-13,49),(x+4,48)))
        c.shape(skin,E(x+7,48,4,4))
        c.shape('95725f',R(6,60,84,9,1))
        c.shape('9eaeb1',R(42,44,36,18,4),R(37,47,46,4,1))
        c.shape('f6ecdb',E(60,44,19,4.8))
        c.fill(c.mask(E(60,44,16,3.1)),'d98046')
        c.pen([(58+11*s,44+2*h),(52+12*s,22+2*h)],ink,3.1)
        c.pen([(58+11*s,44+2*h),(52+12*s,22+2*h)],'eac092',1.4)
        c.shape('fff3d6',L(7,(x+10,40),(x+14,44),(52+12*s,30+2*h)))
        c.shape(skin,E(53+12*s,29+2*h,4.2,4.3))
        for i in range(3):
            q=(a/math.tau+i*.34)%1
            b=66+7*i+math.sin(a+i)*2; v=38-q*20
            c.pen([(b,v),(b+2,v-4),(b,v-8)],'fff7db',.8+1.4*math.sin(q*math.pi))
    def salon(c,a):
        s,h=math.sin(a),math.cos(a)
        c.shape(blue,R(10,30,29,37,7))
        c.shape('fff8e5',R(20,31,16,36,3))
        person(c,23+1.4*s,25+1.7*h,s<-.8)
        c.shape('b46859',R(39,45,43,23,6))
        c.shape('f6e9c7',P((49,40),(72,40),(86,65),(35,65)))
        person(c,61,34+s,h<-.56,True)
        c.shape('f8f3e5',L(7,(19,40),(22,50),(41,43)))
        c.pen([(39,46),(49,28)],'c35b49',3)
        for k in range(5): c.pen([(43+k,37-k*2),(48+k,40-k*2)],red,1)
        c.shape(skin,E(41,44,4,4))
        q=49+8*s; v=17+2*math.sin(2*a)
        c.shape(blue,L(7,(35,37),(36,29),(q-8,v+1)))
        for d in (-1,1):
            f=d*(1.6+3.1*abs(math.sin(a*2)))
            c.pen([(q-6,v-f*.65),(q+12,v+f)],ink,2.9)
            c.pen([(q-6,v-f*.65),(q+12,v+f)],'d4e5d7',1.2)
            c.shape(red,E(q-6,v-3*d,2.7,2.3))
        c.shape(skin,E(q-10,v+1,3.8,4))
        for i in range(3):
            p=(a/math.tau*2+i*.3)%1
            if p<.72: c.pen([(76+i*2,20+p*47),(78+i*2,23+p*47)],hair,1.3)
    def grocer(c,a):
        s=math.sin(a)
        c.shape('f6ead1',R(26,34,33,33,8))
        c.shape('74a17c',R(30,41,25,24,3))
        person(c,42+2*s,25+3*max(0,s),True,True)
        x,y=68+10*s,30+4*math.cos(a)
        c.pen([(57,47),(x,y)],ink,3)
        c.shape('ffdfac',E(x,y,11,12))
        for d in (-6,0,6): c.pen([(x-3,y+10),(x+d,y-7)],'d6895c',1)
        c.shape(red,E(x,y-1,5,4))
        c.shape(skin,E(58,46,4,4))
        c.shape('b57b55',R(7,56,82,11,2))
        for i in range(7):
            x=14+i*11
            c.shape((red,gold,'92b770')[i%3],E(x,54,5.3,5))
            c.pen([(x,50),(x+2,47)],'5d935f',2)
    def cat_nap(c,a):
        # 엉덩이를 높이고 앞다리를 길게 뻗은 뒤 배를 붙인다.
        z=(1-math.cos(a))*.5
        stretch=math.sin(a*.5)**4
        f='f6b55c'
        x=54+10*z
        y=36+14*z
        c.shape(f,L(5,(28,56),(15,50-22*stretch),(18+7*math.sin(a),39-28*stretch)))
        c.shape(f,E(36,49-10*stretch,17,14+9*stretch),L(16,(31,50),(x,53)))
        for i in [0,1]: c.shape('fff2de',L(6,(x-11,55+i*5),(x+i*3+14*stretch,55+i*5)))
        c.shape(f,P((x-15,y-5),(x-14,y-19),(x-4,y-11)),P((x+4,y-11),(x+14,y-19),(x+15,y-5)),R(x-16,y-12,32,24,9))
        c.fill(c.mask(E(x,y+6,9,5)),'fff3dc')
        for j in (-5,0,5): c.pen([(x+j,y-11),(x+j,y-7)],'ad653e',2)
        for j in (-7,7):
            if z<.16: c.fill(c.mask(E(x+j,y,1.3,2.3)),ink)
            else: c.arc(x+j,y,3,2,8,171,ink,1.2)
        c.fill(c.mask(E(x,y+4,1.6,1.1)),ink)
        if stretch>.35: c.shape(red,E(x,y+7,2.2,2.6))
    def iron(c,a):
        # 붕어빵 틀이 축을 따라 뒤집히며 손목도 따라간다
        s=math.sin(a); h=math.cos(a)
        x,y=59,45-10*max(0,s)
        r=2+11*abs(h)
        c.shape('777478',R(x-23,y-r,46,2*r,2.5))
        c.pen([(x-25,y),(x-38,y+4)],'734a3c',5)
        if abs(h)>.45:
            for i in range(3):
                u=x-14+i*14
                if h>0: fish(c,u,y,.82)
                else: c.shape('918285',E(u,y,5,r*.63))
        c.shape('b8748e',L(7,(8,50),(14,54),(21,y+6)))
        c.shape(skin,E(22,y+4,4.5,4))
    def linen(c,a):
        s=math.sin(a)
        c.pen([(4,32),(4,66),(91,66),(91,30)],'7a5e58',2)
        c.pen([(3,32),(45,36),(91,30)],ink,1.1)
        c.shape('fae3d5',P((9,33),(48,35),(48+6*s,60),(8+5*s,58)))
        for j in range(3):
            for i in range(4): c.fill(c.mask(E(14+9*i+s*j*2,38+j*8+i*.4,2.2,1.8)),'df978b')
        c.shape('92c5bd',P((58,33),(79,31),(88,39),(83,45),(78,42),(78+7*s,58),(57+6*s,60),(58,44),(53,47),(49,40)))
        for j in (40,47,54): c.pen([(59+s*(j-33)*.2,j),(78+s*(j-33)*.2,j-2)],'fff0d4',1.7)
        for x in (12,44,59,78): c.shape(gold,R(x,30 if x!=44 else 32,3,6,1))
    def market(c,j):
        # 봄 꽃화분, 여름 수박, 가을 감과 밤, 겨울 호빵
        c.shape('cd8751',R(6,44,84,22,2))
        c.pen([(8,60),(88,60)],'f4c384',2)
        if j==0:
            for i in range(6): pot(c,13+i*13,52,bloom=['ed8793','f7db80','faf1ec'][i%3],s=1.15 if i%2 else .83)
        if j==1:
            for x in (24,46,69):
                c.shape('82b365',E(x,36,14,16))
                for d in [-6,1,8]: c.pen([(x+d,22),(x+d-2,30),(x+d+1,37),(x+d,49)],'457952',2)
            c.shape('e95449',P((32,48),(49,24),(64,48)))
            c.pen([(31,48),(65,48)],'fff7d7',4)
            c.pen([(31,51),(65,51)],'528e57',3)
            for x in [43,50,56]: c.pen([(x,43),(x,41)],ink,1.3)
        if j==2:
            for i in range(9):
                x=14+(i%5)*16+7*(i//5); y=46-12*(i//5)
                c.shape('ef8c38',E(x,y,8,7))
                c.pen([(x-4,y-6),(x+3,y-6)],'7c924a',3)
            for i in range(3): c.shape('944937',E(58+i*9,51,5,5))
        if j==3:
            c.shape('dd934d',R(9,19,78,37,3))
            c.lit('ffe1a0',R(12,24,72,26))
            for i in range(5): c.shape(CREAM,E(20+i*14,42,7,6))
            for x in [23,46,69]: c.pen([(x,35),(x-2,31),(x+1,28)],'fff4e8',1.6)
        c.shape(CREAM,R(24,49,48,16,1))
        text(c,48,49,['봄꽃','수박','단감','호빵'][j],ink,14)
    def object_cel(c,i):
        if i==0:
            c.shape('9bc7c3',R(6,26,84,37,3))
            c.shape('e2f4ed',P((6,26),(15,16),(87,16),(90,26)))
            c.shape('71acad',P((11,24),(17,18),(81,18),(85,24)))
            c.pen([(49,17),(47,26)],CREAM,2.5)
            c.shape('f8ecce',R(7,27,82,5))
            for x in (14,82): c.shape(ink,E(x,65,3,3))
            c.shape('d45d39',R(14,33,9,17,3))
            c.pen([(18,50),(18,56)],'bf8557',2)
            text(c,55,36,'아이스크림',ink,14)
        if i==1:
            for x,y in [(26,51),(46,34),(68,54)]:
                c.shape('ad4235',P((x-16,y-7),(x+16,y-7),(x+13,y+9),(x-13,y+9)))
                c.shape('df6749',E(x,y-7,17,5))
                c.fill(c.mask(E(x,y-7,14,3)),'835340')
                for d in [-1,0,1]:
                    c.pen([(x,y-6),(x+d*8,y-19)],'59855a',2)
                    c.shape('89ab63',E(x+9*d,y-17,6,3.5))
                c.shape('ffd6a0',E(x,y-21,4,4))
        if i in (2,3,4):
            c.shape('86604c',L(4,(28,27),(18,66)),L(4,(65,28),(76,66)))
            c.shape('b57a51',R(20,8,53,49,3))
            c.shape('fef0c9',R(23,11,47,43,2))
            text(c,46,14,['오늘의','커트','특가'][i-2],red,14)
            text(c,46,31,['백반','오천원','천원'][i-2],ink,14)
        if i==5:
            c.shape('614e47',P((15,7),(82,11),(78,65),(12,59)))
            c.shape('fff2ce',P((18,10),(79,14),(75,62),(15,56)))
            text(c,47,14,'영업시간',red,14)
            text(c,47,32,'10~21',ink,16)
        if i==6:
            c.shape('804a43',L(2,(31,28),(47,9),(63,28)))
            c.shape('ffe4a5',R(20,23,55,29,3))
            text(c,47,27,'영업중',ink,18)
        if i==7:
            c.shape('fff6df',P((31,9),(65,7),(68,57),(34,60)))
            text(c,49,11,'이사',red,14)
            for y in [30,35,40]: c.pen([(38,y),(60,y-1)],ink,1)
            for x in range(39,66,6): c.pen([(x,47),(x+1,59)],ink,1)
    def fan(c,a):
        c.shape(blue,L(4,(48,34),(48,61)),R(33,61,30,6,2))
        c.shape(CREAM,E(48,29,22,22))
        for j in range(3):
            u=a+j*math.tau/3
            c.fill(c.mask(L(10,(48,29),(48+14*math.cos(u),29+14*math.sin(u)))),'84b9bb')
        for j in range(6):
            dx,dy=21*math.cos(j*math.pi/6),21*math.sin(j*math.pi/6)
            c.pen([(48-dx,29-dy),(48+dx,29+dy)],'ae907d',.7)
        c.shape(red,E(48,29,4,4))
    def garland(c,j):
        # 계절별로 차양에 둘러 놓는 짧은 덩굴. 겹벚꽃, 나팔꽃, 단풍, 눈 쌓인 호랑가시나무
        c.pen([(5,37),(26,44),(48,46),(70,44),(91,37)],'715040',2)
        for i in range(10):
            x=10+i*8.4; y=37+8*math.sin(i*math.pi/9)
            d=1 if i%2 else -1
            leaf=['8ab168','59996d','d56838','498873'][j]
            c.shape(leaf,P((x-1,y+2),(x+d*7,y+4),(x+d*6,y+12),(x,y+8)))
            if j==2:
                c.shape('e99b32' if d<0 else 'f4c651',P((x,y+3),(x-7,y),(x-4,y-2),(x-4,y-8),(x-1,y-5),(x+2,y-12),(x+3,y-5),(x+8,y-6),(x+5,y-1),(x+8,y+1)))
                c.pen([(x,y+7),(x+2,y-5)],'b56630',.85)
            if j==3:
                c.shape('fff9e9',E(x,y-2,6.2,4))
                if i%3==0: c.shape(red,E(x,y+2,3,3),E(x+4,y+4,2.3,2.3))
            if j<2 and (i%2==1 or j==0):
                col=('f7bcc0' if i%3 else 'ffe4db') if j==0 else ('b2abed' if i%3 else 'f08b96')
                c.shape(col,*[E(x+4*math.cos(k*1.256),y-2+4*math.sin(k*1.256),3.7,3.7) for k in range(5)])
                c.fill(c.mask(E(x,y-2,2.9,2.9)),gold if j==0 else CREAM)
    def banner(c,j):
        c.shape('9b704b',R(24,4,3,64),R(24,5,46,2))
        c.shape(['ffdfdf','bce3e2','ffda86','f8ebcc'][j],P((29,8),(67,8),(67,61),(47,56),(29,62)))
        text(c,48,10,['봄꽃','수박','단감','호빵'][j],['b44951','276867','a33821','b0302a'][j],21,21)
        c.shape('805947',R(16,65,22,4,1))
    for j in range(4):
        for col,draw in [(4,garland),(8,banner)]:
            c=Cel(96,72)
            draw(c,j)
            sheet.paste(c.image(),((col+j)*96*HD,7*72*HD))
    for row,draw in enumerate((cook,salon,grocer,cat_nap,iron,linen,fan,market,object_cel)):
        for i in range(4 if row==7 else 8 if row==8 else 16):
            c=Cel(96,72)
            draw(c,math.tau*i/16 if row<7 else i)
            sheet.paste(c.image(),(i*96*HD,row*72*HD))
    sheet.save(os.path.join(ROOT,'toon','streetlife.png'))
    print('streetlife',sheet.size)

def neighborhood():
    """256×144 배경 원화. 지붕, 동네별 간판, 수관, 공원 순서."""
    sheet=Image.new('RGBA',(6*256*HD,6*144*HD))
    def save(c,col,row): sheet.paste(c.image(),(col*256*HD,row*144*HD))
    def fresh(): return Cel(256,144)
    red,teal,cream,ink,green='c74736','367e78','fff1cf','64424b','6e9a55'
    def jar(c,x,y,s):
        c.shape('78423a',E(x,y-13*s,14*s,15*s),R(x-9*s,y-27*s,18*s,27*s,2))
        for dy in [8,17,21]: c.arc(x,y-s*dy,13*s,3*s,20,160,'c68153',1)
        c.shape('643930',R(x-12*s,y-29*s,24*s,4*s,1.5))
        c.pen([(x-8*s,y-19*s),(x-10*s,y-14*s)],'ffcc87',2*s)
    def lantern(c,x,y,s,col=red):
        c.shape(ink,R(x-5*s,y-14*s,10*s,28*s,1))
        c.lit(col,R(x-10*s,y-11*s,20*s,22*s,8))
        for d in [-7,-3,2,6]: c.pen([(x-8*s,y+d*s),(x,y+(d+1)*s),(x+8*s,y+d*s)],'ffb76b',.8)
        c.shape('ffe69b',E(x-3*s,y-1*s,2*s,6*s),line=False)
        c.pen([(x,y+14*s),(x+2*s,y+19*s)],red,2)
    def roses(c,x,y,s):
        for a,b,col in [(-7,3,green),(7,-3,'457957'),(6,6,'99b760')]:
            c.shape(col,E(x+a*s,y+b*s,s*5,s*4))
        c.shape('da3b5b',E(x,y,s*8,s*7),E(x-s*3,y-s*4,s*4,s*4))
        c.arc(x,y,s*6,s*5,30,280,'ff9a94',s*2)
        c.arc(x,y,s*3,s*3,190,480,'8f2d4b',s*1.8)
    for i in range(6):
        c=fresh()
        x=[11,27,15,42,26,37][i]
        y=[54,26,72,62,33,45][i]
        w=[204,186,175,179,196,142][i]
        color=['efc586','b3604c','80af9a','e3ac8f','d4a57e','b45e45'][i]
        c.shape('876969',P((x+w,y),(x+w+23,y-13),(x+w+23,138),(x+w,142)))
        face=c.shape(color,R(x,y,w,92,2))
        if i in (1,3,5): bricks(c,face,None,i)
        for a in range(2):
            u=x+w+6+a*9
            c.pen([(u,y+15-5*a),(u,y+39-5*a)],'5a5860',5)
        c.shape('9b7163',P((x-3,y+1),(x+18,y-12),(x+w+26,y-12),(x+w+3,y+1)))
        c.shape(cream,R(x-4,y-3,w+9,7,1))
        if i in (0,4):
            giwa(c,x-5,y-20,w+12,22,'527b74' if i==0 else '9c6654')
            c.shape(cream,P((x+6,y),(x+53,y-29),(x+95,y)))
            c.pen([(x+2,y),(x+53,y-30),(x+99,y)],ink,4)
            c.shape(ink,E(x+52,y-9,6,6))
            c.pen([(x+52,y-15),(x+52,y-4)],cream,1)
        if i in (1,5):
            c.shape('79605a',R(x+15,y-16,42,13,2))
            for j in range(6): c.pen([(x+19+j*6,y-14),(x+19+j*6,y-6)],'c4aaa1',2)
            for k in range(4): pot(c,x+w-13-k*14,y-3,green,red,.57)
        for a in range(3):
            u=x+10+a*(w-10)/3
            window(c,u,y+12,(w-29)/3,39,a==i%3,['eca989','ffefbf','94ada6'][a])
            c.shape(cream,R(u-3,y+51,(w-29)/3+6,4,1))
        if i in (2,5):
            for q in [x+9,x+w-12]: c.pen([(q,y-37),(q,y)],ink,2)
            c.pen([(x+9,y-34),(x+w*.5,y-29),(x+w-12,y-34)],ink,1)
            for k,col in enumerate(['f6eed6','80b8c6','f6edc0','db7271']):
                q=x+16+k*27
                c.shape(col,P((q,y-33+k),(q+17,y-32+k),(q+15,y-11+k),(q-3,y-13+k)))
                c.pen([(q+2,y-34+k),(q+2,y-30+k)],'667487',2)
        if i==3:
            for q in range(4): jar(c,x+21+q*26,y-4,.83+.1*(q%2))
        c.shape('8a7364',R(x-4,y+68,w+9,6,1))
        for q in range(0,w,10): c.pen([(x+q,y+44),(x+q,y+67)],'765854',1.6)
        c.shape(teal,R(x-2,y+42,w+5,3,1))
        for j in range(4): pot(c,x+13+j*19,y+67,green,'fab07e' if j%2 else 'ef4766',.83)
        save(c,i,0)
    # 대흥역 철골과 주황색 유리 차양. 안내 글씨가 보이도록 윗부분만 그린다.
    for i in range(2):
        c=fresh()
        rail='976251' if not i else '597f58'
        for x in (12,233):
            c.shape(rail,R(x,40,10,101,2))
            c.shape('ebd0a0',R(x-3,132,16,10,1))
            c.pen([(x+3,75),(x+3,129)],'ffdbac',2)
        c.shape(rail,P((4,53),(38,23),(222,23),(251,53),(251,64),(4,64)))
        for j in range(9):
            x=9+j*26.4; u=40+j*20
            c.shape('bee0de' if j%3 else 'f2f2cf',P((x,51),(u,26),(u+17,26),(x+22,51)))
            c.pen([(x+6,49),(u+4,28)],'fffce6',2)
        c.shape('e9832a' if not i else '8fae3d',R(5,56,245,8,1))
        for x in [21,235]: c.lit('fff0aa',R(x-7,64,14,4,1))
        if i:
            for j in range(8): roses(c,17+j*31,53+3*math.sin(j),.82)
        save(c,i,1)
    c=fresh()
    c.shape('784a3e',L(3,(107,141),(107,9),(154,9)))
    c.shape('c13930',P((110,13),(151,13),(153,114),(133,109),(111,115)))
    for x in [113,148]: c.pen([(x,17),(x,107)],'ffc655',1)
    text(c,131,19,'붕어빵','fff4ce',22,22)
    c.shape('ffbf50',E(129,96,9,6),P((136,96),(143,91),(143,101)))
    c.shape(ink,E(124,95,1,1),line=False)
    save(c,2,1)
    c=fresh()
    for x,y,s in [(26,132,.9),(50,132,.73),(65,136,.5)]: jar(c,x,y,s)
    for x in (92,115,138,165): pot(c,x,134,green,red if x%2 else 'ffcf4a',1.1)
    c.shape('c39375',R(10,134,228,7,2))
    for i in range(5):
        c.shape('c2a58c',R(176+i*10,110+i*5,57-i*10,6,1))
    save(c,3,1)
    c=fresh()
    c.pen([(4,73),(78,94),(175,94),(251,72)],ink,2)
    for i in range(7):
        x=19+36*i; y=111-18*((i-3)/3)**2
        lantern(c,x,y,1.15,red if i%2==0 else 'f4ae4a')
    save(c,4,1)
    c=fresh()
    c.shape('86685a',R(7,81,241,58,2))
    bricks(c,c.shape('be7c64',R(10,87,234,50,1)),None,22)
    for x in [25,142]:
        window(c,x,100,78,30,False,'f2dfc3')
        for j in range(7): c.pen([(x+6+j*11,99),(x+6+j*11,131)],'775c60',2)
    for i in range(7): pot(c,24+i*32,81,green,'ffb244' if i%2 else 'e95b64',.75+i%3*.25)
    save(c,5,1)
    # 세 수관을 각기 다른 방향으로 겹친다. 그림자까지 포함한 무채색 판.
    for i in range(3):
        c=fresh()
        rng=np.random.default_rng(771+i)
        lobes=[]
        for j in range(35):
            a=j*math.tau/35
            lift=11*math.sin(3*a+i*4)+5*math.cos(8*a)
            lobes.append(E(128+(90+lift)*math.cos(a),75+(42+lift*.55)*math.sin(a),rng.uniform(12,23),rng.uniform(8,17)))
        m=c.shape('ae9183',E(128,76,93,45),*lobes,line=False)
        for y,col in [(95,'ccc0ac'),(73,'ebe3cb'),(51,'fffce9')]:
            shapes=[E(rng.uniform(12,236),rng.uniform(y-45,y),rng.uniform(9,34),rng.uniform(8,20)) for j in range(50)]
            c.fill(m & c.mask(*shapes),col)
        for j in range(68):
            x,y=rng.uniform(18,235),rng.uniform(23,120)
            if not m[int(y*DR),int(x*DR)]: continue
            shade='fffbe2' if j%2 else 'ab9385'
            c.shape(shade,P((x-7,y-4),(x,y-2),(x+2,y+4),(x-5,y+2)),P((x+3,y+1),(x+6,y-6),(x+11,y-7),(x+9,y-2)),line=False)
            if j%3==0: c.pen([(x+5,y+3),(x+9,y)],shade,2.4)
        save(c,i,2)
    c=fresh()
    for j in range(53):
        x=7+j*4.5; y=137-(j*41%13)
        c.pen([(x-2,y),(x+math.cos(j)*6,y-12-j%7)],green if j%2 else 'aac356',2)
        if j%4: continue
        h=y-19-j%19
        c.pen([(x,y),(x+3,h)],'688949',1.6)
        for k in range(8): c.shape('fff7df' if j%3 else 'ffcf42',E(x+3+4*math.sin(k*.785),h+4*math.cos(k*.785),2.8,2.8),line=False)
        c.shape('e99d30',E(x+3,h,2.4,2.4),line=False)
    save(c,3,2)
    c=fresh()
    for j in range(4):
        for i in range(12-j*2):
            x=106+14*j+6*math.sin(i*.64+j); y=5+i*10
            d=1 if i%2 else -1
            c.pen([(x,y),(106+14*j+6*math.sin(i*.64+j+.64),y+10)],'66734b',1.5)
            c.shape([green,'91b459','4f8754'][i%3],P((x,y),(x+d*9,y-2),(x+d*13,y+7),(x+d*11,y+12),(x+d*2,y+8)))
            c.pen([(x,y),(x+d*8,y+6)],'c3db78',1)
    save(c,4,2)
    c=fresh()
    c.shape('eed9d3',E(111,102,94,17),E(77,79,46,28),E(126,60,39,38),E(171,78,36,23),E(200,96,38,12),line=False)
    c.shape('fffbec',E(76,74,44,25),E(123,54,38,34),E(171,73,32,22),E(116,87,78,13),line=False)
    save(c,5,2)
    c=fresh()
    for x in [54,200]: c.shape('906548',R(x,58,10,82,2))
    c.shape('6b473a',R(8,48,240,60,8))
    c.shape('3d796a',R(12,51,232,52,6))
    c.pen([(17,57),(237,57)],cream,2)
    text(c,128,60,'경의선숲길',cream,31)
    for x in (32,222):
        c.shape('fbcc74',E(x,80,6,6))
        c.pen([(x,74),(x,86)],teal,2)
    for j in range(3): pot(c,24+j*17,140,green,'ffd547',.9)
    save(c,0,3)
    c=fresh()
    for i in range(2):
        for d in [-1,1]:
            x=128+(105-i*18)*d
            c.pen([(x,140),(x,96),(128+d*78,47+i*14),(128+d*39,20+i*15),(128,12+i*14)],ink,6)
            c.pen([(x,140),(x,96),(128+d*78,47+i*14),(128+d*39,20+i*15),(128,12+i*14)],teal,3)
    for i in range(28):
        a=(i+.5)*math.pi/28
        roses(c,128+100*math.cos(a),118-98*math.sin(a)+6*math.cos(i*3),.83+.22*math.sin(i))
    save(c,1,3)
    c=fresh()
    c.shape('476855',R(9,97,238,44,4))
    for i in range(16):
        x=13+15*i
        c.shape('608751',E(x,98+6*math.sin(i),12,19))
        c.shape('a0c656',E(x,88+5*math.sin(i),11,9))
        if i%3: roses(c,x,99+10*math.sin(i*2),.74)
    save(c,2,3)
    c=fresh()
    for j in range(3):
        x=13+j*79
        c.shape('bf8150',R(x,99,75,37,2))
        for a in (106,114,126): c.pen([(x,a),(x+74,a)],'ebbd74',2)
        for i in range(8):
            u=x+10+i%4*17; y=83+i//4*12+math.sin(i*4)*3
            c.shape(['f1b844','d94942','a3bf49'][j],E(u,y,9,9))
            c.pen([(u,y-8),(u+5,y-12)],green,3)
            c.pen([(u-5,y-5),(u-6,y-2)],'fff0bd',2)
        c.shape(cream,R(x+18,105,40,22,1))
        text(c,x+38,106,['배','사과','청포도'][j],ink,13)
    save(c,3,3)
    c=fresh()
    for j in range(12):
        x=8+j*20
        h=43+(j*41)%53+17*math.cos(j*.8)
        c.shape('b2a6a6',P((x-6,h),(x+6,h-7),(x+20,h-5),(x+20,142),(x-6,142)),line=False)
        c.shape('f3d1ad' if j%2 else 'f7dfc4',R(x-6,h,17,143-h,1),line=False)
        for a in range(6):
            if h+a*9>132: break
            for d in [-2,5]: c.shape('9f9298',R(x+d,h+a*9+3,3,5,0),line=False)
    save(c,4,3)
    c=fresh()
    c.shape('755142',R(8,78,240,62,2))
    for j in range(8):
        x=12+29*j
        c.shape('cc8258',R(x,82,26,57,1))
        c.pen([(x+3,85),(x+3,136)],'ebb27e',2)
    for x in [35,220]:
        c.pen([(x,25),(x,93)],ink,4)
        c.shape(teal,R(x-9,27,18,4,1))
        c.lit('ffe681',R(x-7,32,14,25,3))
        for dx in [-3,3]: c.pen([(x+dx,32),(x+dx,57)],ink,1)
        c.shape(teal,R(x-9,57,18,4,1))
        c.shape('577c50',E(x,96,22,15),E(x,83,13,13))
    save(c,5,3)
    # 같은 번지의 이웃집도 벽돌, 창의 배치와 층수가 다르다.
    for j,col in enumerate(['ad5b43','edc784','dbad92','adc7b5','c07558','b2b7c9']):
        im=flats(218,288,col,53+j,[4,3,3,4,3,4][j],None,j in (1,3,4),j not in (3,5))
        sheet.paste(im,((j*256+18)*HD,4*144*HD))
    sheet.save(os.path.join(ROOT,'toon','places.png'))

def main():
    neighborhood()
    street_cels()
    extra_font(); os.makedirs(os.path.join(ROOT, 'toon'), exist_ok=True)
    W = lambda v: round(v*Q); parts = []
    for j, (_, _, w, h) in enumerate(FACADES):
        w, h = W(w), W(h)
        im = {7: lambda: house(w, h), 12: lambda: bath(w, h), 14: lambda: cinema(w, h), 16: lambda: school(w, h), 15: lambda: flats(w, h, 'd8d4c8', 15, 3, None, True, False), 17: lambda: flats(w, h, 'e6d3bd', 21, 4, None, False, False)}.get(j, lambda: shop(j, w, h))()
        parts.append((f'shop{j}', im))
    parts += [('shop20', office(W(262), W(330))), ('stairs', stairs(W(174), W(330)))]
    parts += [('shop18', diner(W(262), W(236))), ('shop19', flats(W(256), W(338), 'c99280', 19, 4))]
    parts += [('prop0_150', station(W(158), W(150))), ('pillar', pillar()), ('prop1_158', cart_(W(176), W(158))), ('plane', plane(W(211)))]
    for k in ('gink', 'zelk'):
        for h in (122, 211): a, b = tree(k, W(h)); parts += [(f'{k}_{h}', a), (f'{k}leaf_{h}', b)]
    for h in (150, 190, 236): parts.append((f'pine_{h}', pine(W(h))))
    for i, (w, h) in enumerate(((44, 92), (96, 30), (60, 60))): parts.append((f'ivy{i}', ivy(w, h, i+3)))
    for k in range(3): parts.append((f'tower{k}', tower(W(118), W(236-k*34), k)))
    for k in range(7): parts.append((f'car{k}', car(k)))
    parts += list(dets().items())+list(pieces().items()) ; pave(); ride()
    parts += list(mokgol().items())+list(places21().items())+pears()
    parts = [(n, afternoon(im, n)) for n, im in parts]
    parts += [(f'roof{i}',terrace(i)) for i in range(6)]
    title(parts)
    parts.sort(key=lambda p: -p[1].height)
    SW = 4096; x = y = row = 0; at = {}
    for n, im in parts:
        if x+im.width+2 > SW: x, y, row = 0, y+row+2, 0
        at[n] = (x, y, im.width, im.height, im); x += im.width+2; row = max(row, im.height)
    sheet = Image.new('RGBA', (SW, y+row))
    for x, y, w, h, im in at.values(): sheet.paste(im, (x, y))
    sheet.save(os.path.join(ROOT, 'toon', 'atlas.png')); sizes = {}
    for n in at:
        if '_' in n and n.rsplit('_', 1)[1].isdigit(): a, b = n.rsplit('_', 1); sizes.setdefault(a, []).append(int(b))
    with open(os.path.join(ROOT, 'cells.gd'), 'w', encoding='utf8', newline='\n') as f:
        f.write('# tools/art.py가 만든다. 직접 고치지 않는다.\nconst AT={\n'+''.join(f'"{n}":[{at[n][0]},{at[n][1]},{at[n][2]},{at[n][3]}],\n' for n in sorted(at))+'}\nconst HEIGHTS={\n'+''.join(f'"{k}":{sorted(v)},\n' for k, v in sorted(sizes.items()))+'}\n# 가게 유리창: 바닥 가운데에서 본 [x, y, 폭, 높이]. 안에서 손님이 움직인다\nconst PANES={\n'+''.join(f'{j}:[{(a-w/2)/Q:.1f},{(b-h)/Q:.1f},{q/Q:.1f},{z/Q:.1f}],\n' for j, (a, b, q, z, w, h) in sorted(PANES.items()))+'}\n')
    print('atlas', sheet.size, len(at), 'cells')
    cast.INK = (52, 34, 42); cast.main(); cast.wear(); cast.INK = INK
    import scene; scene.main()
if __name__ == '__main__': {'peek': shopfronts, 'title': retitle, 'street': street_cels, 'places': neighborhood}.get(''.join(sys.argv[1:2]), main)()
