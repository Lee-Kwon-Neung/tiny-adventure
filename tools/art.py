#!/usr/bin/env python3
"""0.6 원화 굽기: python tools/art.py  (Pillow, numpy 필요)
game/pixel 원화를 화면 도트와 1:1인 크기로 줄여 game/toon/atlas.png에 모으고
주인공과 주민은 아래 코드로 직접 그려 game/toon/cast.png에 저장한다.
배치 정보는 game/cells.gd에 기록한다. 게임 실행에는 Python이 필요 없다."""
from PIL import Image, ImageDraw, ImageEnhance
import numpy as np, os, math
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game')
Q = 4 / 7            # 월드 1 단위당 화면 도트 수. street.gd의 GRID와 같아야 한다.
INK = (58, 34, 52)
SS = 8

def rgb(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

# ---------------------------------------------------------------- 인물
class Cel:
    def __init__(s, w, h): s.w, s.h = w, h; s.a = np.zeros((h, w, 4), np.uint8)
    def mask(s, fn):
        m = Image.new('L', (s.w*SS, s.h*SS)); fn(ImageDraw.Draw(m))
        return np.asarray(m.resize((s.w, s.h), Image.BOX)) > 127
    def put(s, m, col): s.a[m] = (*(rgb(col) if isinstance(col, str) else col), 255)
    def grow(s, m):
        o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; return o
    def shape(s, fn, col, shade=None, dx=0, dy=-2, line=True):
        """외곽선 1도트 + 단색 + 아래쪽 한 단계 그늘"""
        m = s.mask(fn)
        if line: s.put(s.grow(m) & ~m, INK)
        s.put(m, col)
        if shade:
            up = np.roll(np.roll(m, dy, 0), dx, 1); s.put(m & ~up, shade)
        return m
    def dot(s, x, y, w, h, col): s.a[int(y):int(y+h), int(x):int(x+w)] = (*(rgb(col) if isinstance(col, str) else col), 255)

def E(cx, cy, rx, ry): return lambda d: d.ellipse([(cx-rx)*SS, (cy-ry)*SS, (cx+rx)*SS-1, (cy+ry)*SS-1], fill=255)
def R(x, y, w, h, r=0): return lambda d: d.rounded_rectangle([x*SS, y*SS, (x+w)*SS-1, (y+h)*SS-1], r*SS, fill=255)
def P(*p): return lambda d: d.polygon([(x*SS, y*SS) for x, y in p], fill=255)
def L(w, *p):
    def f(d):
        d.line([(x*SS, y*SS) for x, y in p], fill=255, width=int(w*SS), joint='curve')
        for x, y in p: d.ellipse([(x-w/2)*SS, (y-w/2)*SS, (x+w/2)*SS-1, (y+w/2)*SS-1], fill=255)
    return f
def U(*f): return lambda d: [g(d) for g in f]

CW, CH, SOLE = 48, 56, 53
def limbs(c, row, step, skin, sleeve, shoe, front, hip=44, sh=36, long=None):
    """걷기는 과장해서 휘젓고, 서 있을 때는 짧은 팔을 내린다."""
    sw = [1, 0, -1, 0, 0][step]
    if row == 1:
        legs = [(24, hip, 24+sw*6*d, SOLE-2-(abs(sw)*(d*sw < 0))) for d in (-1, 1)]
        for i, (x, y, u, v) in enumerate(legs):
            if (i == 0) != front: c.shape(L(4, (x, y), (u, v)), long or skin); c.shape(R(u-3, v-1, 7, 3, 1), shoe)
        arm = -1 if not front else 1
        if front or sw: c.shape(L(3.4, (24, sh+1), (24-sw*arm*7+(0 if sw else 1), sh+7-abs(sw)*2)), skin); c.shape(L(4, (24, sh), (24-sw*arm*2.5, sh+(3 if sw else 4))), sleeve, line=bool(sw))
    elif not front:
        for d in (-1, 1):
            up = 2 if d*sw > 0 else 0
            c.shape(L(4, (24+d*4, hip), (24+d*4, SOLE-2-up)), long or skin); c.shape(R(24+d*4.5-3, SOLE-3-up, 6, 3, 1), shoe)
            k = -3*d*sw
            c.shape(L(3.4, (24+d*8, sh+1), (24+d*(11 if sw else 10.5), sh+7+k)), skin)
            c.shape(L(4.2, (24+d*7, sh), (24+d*9, sh+3+k*.5)), sleeve)

def lion(row, step):
    c = Cel(CW, CH); bob = 1 if step in (0, 2) else 0; b = -bob
    side, rear = row == 1, row == 2
    if not rear:
        t = 1 if not side else -1
        tx = 24+t*(13 if not side else 12); sway = [2, 0, -2, 0, 0][step]
        c.shape(L(1.6, (24+t*5, 46), (tx, 43+sway)), 'ffd257'); c.shape(E(tx+t, 41+sway, 3, 3), 'e8652b')
    limbs(c, row, step, 'ffd257', 'e94b4b', 'fff6e4', False)
    # 줄무늬 티와 반바지
    m = c.shape(R(17, 34+b, 14, 13-b, 4), 'fff6e4')
    rows = np.zeros_like(m); rows[36+b:38+b] = 1; rows[40+b:42+b] = 1; c.put(m & rows, 'e94b4b')
    pants = np.zeros_like(m); pants[43:] = 1; c.put(m & pants, '3b4a86')
    if row == 1: limbs(c, row, step, 'ffd257', 'e94b4b', 'fff6e4', True)
    if rear:
        c.shape(L(1.6, (24, 46), (24, 48)), 'ffd257'); c.shape(E(24, 49, 3, 3), 'e8652b')
    # 둥근 꽃잎 갈기: 큰 덩어리 하나로 읽히게 색은 두 단계만
    cx, cy = 24-(2 if side else 0), 19+b
    pet = [E(cx+13.2*math.cos(i*math.tau/11-1.57), cy+12.2*math.sin(i*math.tau/11-1.57), 5, 5) for i in range(11)]
    c.shape(U(E(cx, cy, 14, 13), *pet), 'f58a34', 'd9602c', dy=-3)
    if rear:
        for x, y in ((18, 12), (26, 9), (22, 18), (29, 17)): c.dot(x, y+b, 4, 1, 'ffb35a')
        return c.a
    fx = 24+(4 if side else 0)
    for d in ((-1, 1) if not side else (-1,)):
        c.shape(E(cx+d*9.5-(2 if side else 0), cy-9.5, 3.2, 3.2), 'ffd257'); c.dot(cx+d*9.5-1-(2 if side else 0), cy-10, 2, 2, 'e8652b')
    c.shape(R(fx-11, cy-8, 22, 19, 9), 'ffd257', 'f4b63f')
    # 선글라스는 한 줄로 크게, 입은 활짝
    lens = ((fx-10, 9), (fx+1, 9)) if not side else ((fx-3, 7), (fx+5, 6))
    c.dot(fx-10 if not side else fx-9, cy-3, 20 if not side else 20, 1, INK)
    for x, w in lens:
        c.put(c.mask(R(x, cy-4, w, 7, 2)), (43, 32, 58)); c.dot(x+2, cy-3, 2, 1, 'cfe4ff'); c.dot(x+1, cy-2, 1, 1, 'cfe4ff')
    mx = fx+(5 if side else 0)
    c.dot(mx-1, cy+3, 3, 1, INK)
    for x in ((fx-9, fx+7) if not side else (fx-3,)): c.dot(x, cy+4, 2, 1, 'ff8d6b')
    if step in (1, 3) or step == 4:
        c.dot(mx-3, cy+5, 7, 1, INK); c.dot(mx-3, cy+4, 1, 1, INK); c.dot(mx+3, cy+4, 1, 1, INK)
        if step != 4: c.dot(mx-2, cy+6, 5, 2, 'c23b45'); c.dot(mx-1, cy+7, 3, 1, 'ff9a94'); c.dot(mx-3, cy+6, 1, 2, INK); c.dot(mx+3, cy+6, 1, 2, INK); c.dot(mx-2, cy+8, 5, 1, INK)
    else:
        c.put(c.mask(E(mx+.5, cy+6.5, 3, 2.5)), INK); c.dot(mx-1, cy+6, 3, 2, 'c23b45')
    return c.a

def bunny(row, step):
    c = Cel(CW, CH); b = -1 if step in (0, 2) else 0
    side, rear = row == 1, row == 2
    W, S = 'fffaf0', 'eed9d2'
    limbs(c, row, step, W, '4fb98d', 'e94b4b', False)
    m = c.shape(R(17, 34+b, 14, 13-b, 4), '4fb98d')
    low = np.zeros_like(m); low[39+b:] = 1; c.put(m & low, 'f0616a')
    if not side:
        for x in (19, 27): c.dot(x, 35+b, 2, 5, 'f0616a')
        if not rear: c.dot(19, 39+b, 2, 1, 'ffe08a'); c.dot(27, 39+b, 2, 1, 'ffe08a'); c.dot(21, 42+b, 6, 2, 'd84a58')
        else: c.shape(E(24, 45, 3, 3), W)
    else: c.dot(22, 35+b, 3, 5, 'f0616a')
    if side: limbs(c, row, step, W, '4fb98d', 'e94b4b', True)
    # 한쪽 귀가 살짝 접힌 네모 얼굴
    lag = [-1, 0, 1, 0, 0][step]; top = 17+b
    def ear(x, bend, inner):
        p = [(x, top-3), (x+bend*.4-(3 if side else 0), top-9), (x+bend-(5+lag if side else 0), top-13+abs(bend)*.5)]
        c.shape(L(6, *p), W)
        if inner: c.put(c.mask(L(2.4, *p)), 'ff9fa0')
    ear(24+5 if not side else 25, 1+lag if not side else 0, not rear); ear(24-5 if not side else 20, -1+lag if not side else -1, not rear)
    fx = 24+(1 if side else 0)
    c.shape(R(fx-13, top-3, 26, 20, 4.5), W, S)
    if rear: return c.a
    eyes = (fx-7, fx+5) if not side else (fx+2, fx+9)
    for i, x in enumerate(eyes):
        if step == 4: c.dot(x-1, top+6, 3, 1, INK)
        else: c.dot(x, top+4, 2, 3, INK)
        c.dot(x-(0 if i else 1), top+1, 3, 1, 'b58a86')
    for x in ((fx-10, fx+7) if not side else (fx-1,)): c.dot(x, top+8, 3, 2, 'ffb0a8')
    mx = fx+(6 if side else 0)
    c.dot(mx-1, top+7, 2, 1, 'f0616a')
    c.dot(mx-3, top+8, 1, 1, INK); c.dot(mx+2, top+8, 1, 1, INK); c.dot(mx-2, top+9, 4, 1, INK)
    if step != 4:                       # 앞니와 벌린 입
        c.dot(mx-2, top+10, 4, 3, INK); c.dot(mx-1, top+10, 2, 2, 'ffffff'); c.dot(mx-1, top+12, 2, 1, 'e0515c')
    return c.a

def folk(kind, step):
    """옆모습 주민 3명: 배달 기사, 책가방 학생, 장바구니 할머니"""
    c = Cel(CW, CH); b = -1 if step in (0, 2) else 0
    skin = 'ffd9b0'
    top, pant, shoe = [('3f87c9', '4a4a63', 'fff6e4'), ('fff1c9', '6b7fb8', 'e94b4b'), ('b978c4', '7a5b73', 'fff6e4')][kind]
    if kind == 1: c.shape(R(12, 27+b, 9, 13, 3), 'f2a03d', 'd97f2a')
    limbs(c, 1, step, skin, top, shoe, False, 43, 30, pant)
    if kind == 2: c.shape(U(R(15, 27+b, 16, 17-b, 6)), top, '9a5da8')
    else: c.shape(R(17, 27+b, 14, 17-b, 5), top, {0: '2f6ba6', 1: 'ecd6a0'}[kind])
    limbs(c, 1, step, skin, top, shoe, True, 43, 30, pant)
    sw = [1, 0, -1, 0][step]
    hx = 24-sw*7
    if kind == 0: c.shape(R(hx-5, 36+b, 11, 8, 1), 'c98a52', 'ab6d3d'); c.dot(hx-1, 36+b, 2, 8, 'f4dca6')
    if kind == 2:
        c.shape(R(hx-4, 40, 9, 8, 2), '6cbf7b', '4e9f62'); c.shape(L(2, (hx+2, 39), (hx+4, 33)), '8fd46a')
    hx, hy = 25, 16+b
    c.shape(R(hx-11, hy-9, 22, 20, 9), skin, 'f4bd92')
    c.shape(E(hx+11, hy+2, 2.4, 2), skin)                       # 뭉툭한 코
    c.dot(hx+8, hy-1, 2, 3, INK); c.dot(hx+2, hy-1, 2, 3, INK)
    c.dot(hx+3, hy+4, 3, 2, 'ff9f8c')
    if kind == 0:
        c.shape(U(R(hx-12, hy-12, 21, 9, 6)), 'e94b4b', 'c93842'); c.shape(R(hx+4, hy-6, 12, 3, 1), 'c93842'); c.dot(hx-4, hy-9, 5, 3, 'fff6e4')
        c.dot(hx-11, hy-3, 3, 6, '4b3542'); c.dot(hx+5, hy+6, 5, 1, INK); c.dot(hx+9, hy+5, 1, 1, INK)
    if kind == 1:
        c.shape(U(E(hx-2, hy-5, 12, 8), R(hx-13, hy-5, 8, 13, 3)), '3f3350'); c.dot(hx-6, hy-10, 6, 1, '6f5f88')
        c.shape(R(hx, hy-5, 10, 2, 1), '3f3350', line=False)
        c.put(c.mask(E(hx+7, hy+6.5, 2, 1.7)), 'c23b45')
    if kind == 2:
        c.shape(E(hx-12, hy-8, 5, 5), 'c9c3d2', 'a7a0b5'); c.shape(U(E(hx-3, hy-5, 11, 7), R(hx-13, hy-5, 7, 10, 3)), 'c9c3d2', 'a7a0b5')
        c.dot(hx+2, hy-1, 2, 3, skin); c.dot(hx+8, hy-1, 2, 3, skin)
        for x in (hx+1, hx+7): c.dot(x, hy, 4, 1, INK); c.dot(x, hy+1, 1, 1, INK); c.dot(x+3, hy+1, 1, 1, INK)
        c.dot(hx+5, hy+6, 4, 1, INK); c.shape(R(14, 26+b, 19, 4, 2), 'f2a03d', 'd97f2a')
    return c.a

def cast():
    out = np.zeros((CH*9, CW*5, 4), np.uint8)
    for k, fn in enumerate((lion, bunny)):
        for r in range(3):
            for s in range(5): out[(k*3+r)*CH:(k*3+r+1)*CH, s*CW:(s+1)*CW] = fn(r, s)
    for k in range(3):
        for s in range(4): out[(6+k)*CH:(7+k)*CH, s*CW:(s+1)*CW] = folk(k, s)
    return Image.fromarray(out)

# ---------------------------------------------------------------- 배경 원화 → 1:1 도트
FACADES = [[1,0,254,265],[1,4,251,254],[0,3,262,252],[1,5,249,267],[0,0,262,277],[0,1,249,291],[0,2,253,269],[1,3,255,313],[1,2,249,253],[0,4,257,248],[2,0,260,274],[0,5,249,260],[2,2,251,309],[1,1,251,244],[2,3,260,260],[2,1,256,331],[2,4,271,276],[2,5,254,357]]
CROPS = [[[31,14,457,489],[534,10,458,493],[1045,12,461,489],[19,518,465,491],[528,519,473,488],[1037,521,468,488]],[[43,11,453,483],[528,11,474,487],[1039,8,473,492],[28,525,452,485],[513,521,490,489],[1041,521,462,489]],[[40,60,432,443],[562,11,418,490],[1041,5,468,496],[17,550,463,458],[512,536,512,469],[1054,514,453,501]]]
OBJECTS = [[38,38,451,466],[526,32,498,476],[1025,13,496,494],[23,521,472,479],[512,573,482,402],[1025,598,487,376]]
DETAILS = [[68,11,152,244],[317,45,142,209],[581,11,122,245],[813,57,168,186],[1072,23,155,233],[1312,23,185,232],[18,308,235,190],[290,351,199,127],[509,317,256,173],[796,298,202,201],[1061,286,171,210],[1289,317,232,167],[21,534,220,226],[292,546,192,199],[571,528,138,234],[797,535,173,221],[1027,528,236,235],[1323,572,168,185],[35,786,204,231],[277,786,223,230],[540,782,192,234],[763,821,221,174],[1008,802,269,196],[1314,785,205,227]]
CARS = [[28,154,469,293],[551,157,432,290],[1037,154,472,293],[14,652,473,298],[540,664,444,286],[1036,623,483,327]]
CAR_H = [79,73,82,84,74,86]
PROP_H = {0:[150], 1:[158], 2:[100,122,146,174,211], 3:[100,122,146,174,211], 4:[33,53], 5:[53]}
DET_H = {0:[104],1:[74],2:[114],3:[37],4:[54],5:[105],6:[48],7:[23,33],8:[43],9:[43],10:[48],11:[34],12:[53],13:[38],14:[56],15:[27],16:[102],17:[29],18:[46],19:[53],20:[47],21:[31],22:[50,68],23:[96]}
_src = {}
def bake(sheet, box, w, h, colors=26):
    """면적 평균으로 줄이고 색 단계를 줄여 납작하게, 윤곽선은 한 도트로"""
    im = _src.setdefault(sheet, Image.open(os.path.join(ROOT, 'pixel', sheet+'.png')).convert('RGBA'))
    x, y, a, b = box
    n = np.asarray(im.crop((x, y, x+a, y+b)), np.float32)/255
    n[..., :3] *= n[..., 3:]
    w, h = max(3, round(w)), max(3, round(h))
    ch = [np.asarray(Image.fromarray(n[..., i]).resize((w, h), Image.BOX)) for i in range(4)]
    al = ch[3]; col = np.stack(ch[:3], -1)/np.maximum(al, 1e-4)[..., None]
    solid = al > .45
    pic = Image.fromarray((np.clip(col, 0, 1)*255).astype(np.uint8))
    pic = ImageEnhance.Color(pic).enhance(1.12); pic = ImageEnhance.Contrast(pic).enhance(1.1); pic = ImageEnhance.Brightness(pic).enhance(1.1)
    # 투명 영역이 팔레트를 차지하지 않도록 실제 색만으로 색표를 만든다
    px = np.asarray(pic)[solid][None]
    pal = Image.fromarray(px).quantize(colors, method=Image.MEDIANCUT, kmeans=2)
    q = np.asarray(pic.quantize(palette=pal, dither=Image.NONE).convert('RGB'))
    out = np.zeros((h+2, w+2, 4), np.uint8); m = np.zeros((h+2, w+2), bool); m[1:-1, 1:-1] = solid
    out[1:-1, 1:-1][solid] = np.concatenate([q[solid], np.full((solid.sum(), 1), 255, np.uint8)], 1)
    g = m.copy(); g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    out[g & ~m] = (*INK, 255)
    return Image.fromarray(out)

def main():
    os.makedirs(os.path.join(ROOT, 'toon'), exist_ok=True)
    cast().save(os.path.join(ROOT, 'toon', 'cast.png'))
    parts = []
    for j, (s, i, w, h) in enumerate(FACADES): parts.append((f'shop{j}', bake(['shops','homes','blocks'][s], CROPS[s][i], w*Q, h*Q, 40)))
    for i, hs in PROP_H.items():
        for h in hs: r = OBJECTS[i]; parts.append((f'prop{i}_{h}', bake('props', r, h*r[2]/r[3]*Q, h*Q, 9 if i in (2, 3) else 30)))
    for i, hs in DET_H.items():
        for h in hs: r = DETAILS[i]; parts.append((f'det{i}_{h}', bake('details', r, h*r[2]/r[3]*Q, h*Q, 14)))
    for i, r in enumerate(CARS): parts.append((f'car{i}', bake('cars', r, CAR_H[i]*r[2]/r[3]*Q, CAR_H[i]*Q, 14)))
    parts.sort(key=lambda p: -p[1].height)
    W = 1024; x = y = row = 0; at = {}
    for n, im in parts:
        if x+im.width+2 > W: x, y, row = 0, y+row+2, 0
        at[n] = (x, y, im.width, im.height, im); x += im.width+2; row = max(row, im.height)
    sheet = Image.new('RGBA', (W, y+row))
    for x, y, w, h, im in at.values(): sheet.paste(im, (x, y))
    sheet.save(os.path.join(ROOT, 'toon', 'atlas.png'))
    with open(os.path.join(ROOT, 'cells.gd'), 'w', encoding='utf8', newline='\n') as f:
        f.write('# tools/art.py가 만든다. 직접 고치지 않는다.\nconst AT={\n')
        for n in sorted(at): f.write(f'"{n}":[{at[n][0]},{at[n][1]},{at[n][2]},{at[n][3]}],\n')
        f.write('}\nconst HEIGHTS={\n')
        for k, d in (('prop', PROP_H), ('det', DET_H)):
            for i, hs in d.items(): f.write(f'"{k}{i}":{hs},\n')
        f.write('}\n')
    print('atlas', sheet.size, len(at), 'cells')

if __name__ == '__main__': main()
