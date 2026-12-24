#!/usr/bin/env python3
"""0.7 배경 굽기: python tools/art.py  (Pillow, numpy 필요)
game/pixel 원화를 화면 도트와 1:1인 크기로 줄이고 색을 바래게 해 game/toon/atlas.png에 모은다.
소나무 길, 벽돌 빌라, 식당, 방음벽 같은 대흥역 요소는 아래 코드로 직접 그린다. 인물은 tools/cast.py가 맡는다.
배치 정보는 game/cells.gd에 기록한다. 게임 실행에는 Python이 필요 없다."""
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
import numpy as np, os, math, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game')
Q = 6 / 7            # 월드 1 단위당 화면 도트 수. street.gd의 GRID와 같아야 한다.
INK = (96, 70, 74)       # 배경 선은 인물보다 옅게
cast.INK = INK
from cast import Cel, E, R, P, L

def rgb(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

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
    pic = ImageEnhance.Color(pic).enhance(.72); pic = ImageEnhance.Contrast(pic).enhance(.82); pic = ImageEnhance.Brightness(pic).enhance(1.13)
    # 오래된 TV 화면처럼 살짝 크림색으로 바랜다
    pic = Image.blend(pic, Image.new('RGB', pic.size, (240, 224, 196)), .13)
    # 투명 영역이 팔레트를 차지하지 않도록 실제 색만으로 색표를 만든다
    px = np.asarray(pic)[solid][None]
    pal = Image.fromarray(px).quantize(colors, method=Image.MEDIANCUT, kmeans=2)
    q = np.asarray(pic.quantize(palette=pal, dither=Image.NONE).convert('RGB'))
    out = np.zeros((h+2, w+2, 4), np.uint8); m = np.zeros((h+2, w+2), bool); m[1:-1, 1:-1] = solid
    out[1:-1, 1:-1][solid] = np.concatenate([q[solid], np.full((solid.sum(), 1), 255, np.uint8)], 1)
    g = m.copy(); g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    out[g & ~m] = (*INK, 255)
    return Image.fromarray(out)

FONT = os.path.join(ROOT, 'fonts', 'Galmuri11-Bold.ttf')
def text(c, x, y, t, col, size=12, gap=None):
    """도트 글꼴을 번짐 없이 찍는다. gap을 주면 세로쓰기"""
    im = Image.new('1', (c.w, c.h)); d = ImageDraw.Draw(im); d.fontmode = '1'; f = ImageFont.truetype(FONT, size)
    if gap:
        for i, ch in enumerate(t): d.text((x, y+i*gap), ch, fill=1, font=f)
    else: d.text((x, y), t, fill=1, font=f)
    c.fill(np.asarray(im), col)

def pine(h):
    """경의선숲길의 키 큰 소나무: 붉은 줄기, 위쪽에만 납작한 잎 덩어리"""
    w = int(h*.62); c = Cel(w, h+2); m = w/2; g, g2 = '7f9a72', '9bb286'
    c.shape('b07a5e', P((m-4, h), (m-2.6, h*.45), (m-5, h*.16), (m-1, h*.16), (m+2.6, h*.45), (m+4.4, h)))
    c.shape('b07a5e', L(3, (m, h*.5), (m+w*.24, h*.37))); c.shape('b07a5e', L(3, (m-2, h*.4), (m-w*.26, h*.28)))
    for q in (.92, .8, .7, .6): c.pen([(m-2, h*q), (m+1, h*q-4)], '8d5c46')
    for x, y, a, b in ((.24, .3, .2, .06), (.77, .37, .19, .055), (.5, .23, .3, .075), (.36, .14, .24, .06), (.62, .1, .2, .055), (.5, .055, .14, .04)):
        c.shape(g, E(w*x, h*y, w*a, h*b), E(w*(x-.1), h*(y+.012), w*a*.6, h*b*.8), E(w*(x+.11), h*(y+.01), w*a*.6, h*b*.8)); c.fill(c.mask(E(w*x-1, h*(y-.018), w*a*.72, h*b*.45)), g2)
    return Image.fromarray(c.a)

def plane(h):
    """겨울 가로수: 가지를 짧게 친 플라타너스와 버팀목"""
    w = int(h*.62); c = Cel(w, h+2); m = w/2; t = 'a8917c'
    for a, b, k in ((-.34, .2, .5), (-.18, .06, .46), (.02, .02, .44), (.2, .08, .46), (.35, .22, .52)):
        c.shape(t, L(6, (m, h*k), (m+w*a*.7, h*(b+.13)), (m+w*a, h*b+4))); c.shape(t, E(m+w*a, h*b+4, 4.6, 4.4))
        for q in (-3, 0, 3): c.pen([(m+w*a+q*.6, h*b+1), (m+w*a+q*1.5, h*b-5)], INK)
    c.shape(t, P((m-9, h), (m-7, h*.42), (m+7, h*.42), (m+9, h)))
    for x, y in ((-3, .5), (2, .6), (-2, .72), (3, .84)): c.fill(c.mask(E(m+x, h*y, 2.6, 3.6)), 'c7b39c')
    for x in (-19, 19): c.shape('8b6b52', L(3.4, (m+x*.7, h*.66), (m+x, h-1)))
    c.shape('8b6b52', L(3.6, (m-17, h*.7), (m+17, h*.7)))
    return Image.fromarray(c.a)

def window(c, x, y, w, h, lit=False):
    c.shape('f4e3b8' if lit else 'b9cdd2', R(x, y, w, h)); c.pen([(x+w/2, y), (x+w/2, y+h-1)])
    if not lit: c.pen([(x+2, y+h*.6), (x+w*.35, y+2)], 'dfeaea')

def villa(w, h):
    """붉은 벽돌 빌라 5층: 1층 주차장, 층마다 실외기와 난간"""
    c = Cel(w, h); c.shape('c08f7c', R(4, 12, w-8, h-13)); c.shape('d9cbb8', R(1, 7, w-2, 7, 1)); c.shape('8f9488', R(4, 14, 40, h-15))
    for y in range(18, h-46, 6):
        for x in range(48+(y//6 % 2)*6, w-12, 26): c.pen([(x, y), (x+7, y)], 'ad7c6b')
    for f in range(4):
        y = 24+f*int((h-78)/4); window(c, 12, y+3, 22, 18, f == 1)
        for i, x in enumerate((58, 108, 158)):
            window(c, x, y, 32, 23, (f*3+i) % 4 == 1); c.shape('d9cbb8', R(x-3, y+25, 38, 3))
            if (f+i) % 2: c.shape('e8e2d4', R(x+18, y+14, 15, 11, 1)); c.shape('c9c6bc', E(x+25, y+19.5, 3.6, 3.6)); c.pen([(x+23, y+19), (x+27, y+20)])
            else: [c.pen([(x+q, y+17), (x+q, y+24)], '6f6a66') for q in range(1, 32, 5)]; c.pen([(x-1, y+16), (x+33, y+16)], '6f6a66')
    b = h-42; c.shape('6d6468', R(48, b, w-58, 41)); [c.shape('d9cbb8', R(x, b, 8, 41)) for x in (92, 144)]
    c.shape('d5d2c8', R(56, b+20, 30, 13, 5)); c.shape('d5d2c8', R(62, b+13, 18, 10, 4)); [c.shape(INK, E(x, b+34, 4, 4)) for x in (63, 79)]
    c.shape('7f9a8d', R(12, b+6, 24, 35)); window(c, 16, b+11, 16, 14, True); text(c, 10, h-66, '한빛빌라', 'f3ead6', 8) if False else None
    return Image.fromarray(c.a)

def diner(w, h):
    """둥근 등과 자주색 차양이 달린 오래된 식당 (상호와 차림표는 지어낸 것)"""
    c = Cel(w, h); base = h-1
    c.shape('8b8078', R(3, 10, w-6, h-11)); c.shape('6b6560', P((0, 14), (10, 3), (w-10, 3), (w-1, 14)))
    for y in range(20, 60, 5): c.pen([(5, y), (w-6, y)], '7b7169')
    for x in (24, 78, 150): window(c, x, 24, 34, 24, x == 78)
    c.shape('f0e6cf', R(8, 56, w-16, 26, 2)); text(c, 66, 58, '골목식당', 'a8443f', 24)
    c.shape('8f4a55', P((6, 84), (w-6, 84), (w-1, 104), (1, 104))); [c.pen([(x, 85), (x-(1 if x < w/2 else -1)*2, 103)], '763a45') for x in range(24, w-10, 22)]
    c.shape('54605a', R(10, 107, w-20, base-107)); c.shape('8fa59a', R(16, 112, 48, base-116)); c.shape('8fa59a', R(122, 112, 82, base-132))
    c.shape('a9b8a8', R(70, 110, 46, base-111)); c.pen([(108, 150), (108, 164)], 'e8e2d4', 2)
    text(c, 81, 116, '골목식당', 'c8483f', 24, 0) if False else text(c, 86, 114, '골목식당', 'c8483f', 12, 17)
    for i, t in enumerate(('돈까스', '제육', '순두부')): text(c, 130+i*24, 116, t, 'f3ead6', 12, 14)
    text(c, 22, 118, '백반', 'f3ead6', 12, 16)
    for x in (66, 122, 190): c.pen([(x, 88), (x, 100)]); c.shape('fff6da', E(x, 104, 7.4, 7.4)); c.fill(c.mask(E(x-2, 102, 2.4, 2.4)), 'ffffff')
    for i, q in enumerate(('6f9a7c', '6f9a7c', 'd3a86c')): c.shape(q, R(26+i*2, base-14*(i+1), 34-i*3, 13, 1)); c.pen([(30, base-14*i-8), (54, base-14*i-8)], '54735f' if i < 2 else 'a87f48')
    for x in (150, 178): c.shape('c65a52', R(x, base-19, 17, 4, 1)); c.shape('c65a52', R(x+1, base-36, 4, 18, 1)); c.shape('c65a52', L(2.4, (x+3, base-14), (x+1, base-1))); c.shape('c65a52', L(2.4, (x+14, base-14), (x+16, base-1)))
    return Image.fromarray(c.a)

def tower(w, h, k):
    c = Cel(w, h); wall, band = [('e6dcc8', 'd9a184'), ('dcd9d0', '9fb0b0'), ('e9dfcf', 'c7b08c')][k]
    c.shape(wall, R(2, 10, w-4, h)); c.shape(wall, R(w*.3, 2, w*.4, 10)); c.fill(c.mask(R(w*.4, 11, w*.2, h)), band)
    for y in range(18, h, 12):
        for x in (8, 22, w-34, w-20): c.fill(c.mask(R(x, y, 10, 6)), 'a9bcc2' if (x*7+y*3+k*5) % 11 else 'f2dfae')
        c.pen([(3, y+8), (w*.38, y+8)], 'cfc4b0'); c.pen([(w*.62, y+8), (w-4, y+8)], 'cfc4b0')
    return Image.fromarray(c.a)

def barrier(w, h):
    """길가 방음벽 한 칸: 아래는 나무 살, 위는 유리"""
    c = Cel(w, h); c.shape('b9d3d8', R(0, 4, w, h*.55)); c.pen([(8, h*.45), (30, 8)], 'dcebea', 2); c.pen([(44, h*.5), (66, 14)], 'dcebea')
    c.shape('8d6f62', R(0, h*.55, w, h*.45)); [c.pen([(x, h*.57), (x, h)], '745a50') for x in range(4, w, 6)]
    for y in (2, h*.28, h*.54): c.shape('6f7b82', R(0, y, w, 3))
    c.shape('6f7b82', R(0, 0, 5, h)); return Image.fromarray(c.a)

def trafo():
    c = Cel(46, 34); c.shape('8d857c', R(1, 6, 44, 4))
    for x in (4, 28): c.shape('b7bab6', R(x, 9, 14, 22, 4)); c.pen([(x+3, 14), (x+3, 27)], 'd9dbd5'); c.shape('a8744f', R(x+5, 2, 4, 7, 1))
    return Image.fromarray(c.a)

EXTRA = {}
def extras(parts):
    W = lambda v: round(v*Q)
    for h in (150, 190, 236): parts.append((f'pine_{h}', pine(W(h))))
    parts += [('plane', plane(W(211))), ('shop18', diner(W(262), W(236))), ('shop19', villa(W(256), W(338))), ('barrier', barrier(W(98), W(104))), ('trafo', trafo())]
    for k in range(3): parts.append((f'tower{k}', tower(W(118), W(236-k*34), k)))

def main():
    os.makedirs(os.path.join(ROOT, 'toon'), exist_ok=True)
    cast.INK = (62, 40, 48); cast.main(); cast.INK = INK
    parts = []
    for j, (s, i, w, h) in enumerate(FACADES): parts.append((f'shop{j}', bake(['shops','homes','blocks'][s], CROPS[s][i], w*Q, h*Q, 40)))
    for i, hs in PROP_H.items():
        for h in hs: r = OBJECTS[i]; parts.append((f'prop{i}_{h}', bake('props', r, h*r[2]/r[3]*Q, h*Q, 9 if i in (2, 3) else 30)))
    for i, hs in DET_H.items():
        for h in hs: r = DETAILS[i]; parts.append((f'det{i}_{h}', bake('details', r, h*r[2]/r[3]*Q, h*Q, 14)))
    for i, r in enumerate(CARS): parts.append((f'car{i}', bake('cars', r, CAR_H[i]*r[2]/r[3]*Q, CAR_H[i]*Q, 14)))
    extras(parts)
    parts.sort(key=lambda p: -p[1].height)
    W = 1536; x = y = row = 0; at = {}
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
        f.write('"pine":[150,190,236],\n}\n')
    print('atlas', sheet.size, len(at), 'cells')

if __name__ == '__main__': main()
