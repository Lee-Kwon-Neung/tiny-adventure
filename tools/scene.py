#!/usr/bin/env python3
"""1.2 만화 장면 그리기: python tools/scene.py  (Pillow, numpy 필요)
대화 컷인 뒤에 깔리는 가게 안 다섯 곳(rooms.png, 한 장 480×124)과 음식 클로즈업(food.png, 한 칸 168×124)을 그린다."""
from PIL import Image, ImageFilter
import numpy as np, os, math, sys
import art, cast
from art import Cel, E, R, P, L, text, pot, fish, window, LIT, LIT2, GLASS, CREAM, WOOD
W, H = 480, 124
def base(wall, floor, seed, fy=92):
    c = Cel(W, H); m = c.mask(R(0, 0, W, H)); c.fill(m, wall); c.wash(m, seed, 40, 7); f = c.mask(R(0, fy, W, H)); c.fill(f, floor); c.wash(f, seed+1, 30, 7); c.pen([(0, fy), (W, fy)], w=1.6); return c

def tracks():
    """열차가 들어오기 전의 승강장"""
    c = subway(False); return c
def subway(train=True):
    c = base('cfd8d6', 'b9b3ab', 1, 98); [c.pen([(q, 0), (q, 97)], 'b4c0be') for q in range(0, W, 30)]; [c.pen([(0, q), (W, q)], 'b4c0be') for q in (22, 44, 66)]
    c.shape('c98d3f', R(-4, 6, W+8, 9)); text(c, W/2, 18, '대흥', '5a4436', 26); c.shape('e8d3b0', R(168, 20, 144, 30, 3), line=False) if False else None
    if not train:
        c.fill(c.mask(R(0, 46, W, 52)), '6f6a72'); [c.fill(c.mask(R(q, 46, 8, 46)), '615c65') for q in range(10, W, 60)]; c.fill(c.mask(R(0, 88, W, 3), R(0, 94, W, 2)), 'b9b4b0'); [c.lit(LIT2, R(q, 54, 26, 5, 1)) for q in range(34, W, 120)]
        c.fill(c.mask(R(0, 100, W, 5)), 'f0c95e'); return c
    m = c.shape('d8d4c8', R(-6, 46, W+12, 46, 6)); c.fill(m & c.mask(R(-6, 74, W+12, 7)), 'b5793a')
    for q in range(8, W, 78): c.shape('f0c98a', R(q, 50, 26, 40, 1)); c.pen([(q+13, 50), (q+13, 89)]); c.lit(LIT2, R(q+34, 53, 34, 16, 3)); c.shape('6a5a58', E(q+44, 63, 4, 4), E(q+58, 62, 4, 4), line=False)
    c.fill(c.mask(R(0, 100, W, 5)), 'f0c95e'); [c.pen([(q, 34+(q*7) % 50), (q+26, 34+(q*7) % 50)], 'f7f4ea') for q in range(0, W, 47)]; return c
def bungeo():
    c = base('e9c48f', 'b98d68', 3, 84); art.awning(c, -8, -6, W+16, 16, 'd9584e', 'f7f1e2', 26); [(c.pen([(q, 12), (q, 20)]), c.shape('fffbe8', E(q, 25, 6, 6))) for q in range(30, W, 84)]
    c.shape('8a837b', R(-4, 72, W+8, 26, 2)); 
    for q in range(6, W, 48): c.shape('5f585a', R(q, 66, 42, 16, 3)); fish(c, q+20, 73, 1.7)
    for q in range(20, W, 62): [c.pen([(q+k*3, 62-k*8), (q+4+k*3, 56-k*8), (q+k*3, 50-k*8)], 'fffaf0', 1.6) for k in range(3)]
    c.shape('e9d3a8', R(-4, 98, W+8, 30)); [text(c, q, 101, t, 'b8392f', 18) for q, t in ((70, '팥'), (170, '슈크림'), (300, '3개 천원'), (420, '따끈따끈'))]; return c
def snack():
    c = base('f0d9b0', 'c99a72', 5, 76); 
    for i, t in enumerate(('떡볶이', '김밥', '순대', '어묵', '튀김', '라면', '쫄면', '만두')): c.shape('fbf6ea', R(14+i*60, 6, 34, 46, 1)); text(c, 31+i*60, 6, t, 'b8443a', 17, 15)
    c.shape(WOOD, R(-4, 72, W+8, 11)); 
    for q in range(20, W, 120): c.shape('b9c4c0', R(q, 58, 56, 18, 5)); c.shape('d9573f', E(q+28, 60, 25, 6)); [c.fill(c.mask(R(q+10+k*9, 57+(k % 2)*2, 7, 4, 2)), 'f8dcc0') for k in range(4)]; [c.pen([(q+12+k*14, 50), (q+15+k*14, 44), (q+12+k*14, 38)], 'fffaf0', 1.6) for k in range(3)]; c.shape('7fa56f', R(q+74, 58, 12, 16, 2)); c.shape('e8b04a', R(q+90, 56, 8, 18, 3)); c.shape('d9584e', R(q+90, 53, 8, 5, 2))
    [c.shape('cf5a4c', E(q, 104, 17, 6)) for q in range(40, W, 90)]; [c.shape('9a9a98', R(q-2, 109, 4, 20)) for q in range(40, W, 90)]; return c
def store():
    c = base('dfe9e4', 'cfd3cc', 7, 94)
    for b in range(4):
        x = b*122-4; c.shape('f4f1e6', R(x, 4, 80, 88, 2))
        for r in range(4): c.pen([(x, 25+r*22), (x+80, 25+r*22)], 'b9b4a6', 2); [c.shape(('e8877a', '8cc0a9', 'f2cd72', '9dbbdc', 'f7f0e2')[(i*3+r+b) % 5], R(x+5+i*12, 11+r*22+(i % 2)*2, 9, 13-(i % 2)*2, 1)) for i in range(6)]
        c.shape('a9cfd0', R(x+86, 4, 32, 88, 3)); c.lit('e4f3f2', R(x+91, 10, 22, 72, 1)); [c.shape(('d9584e', '7fae90', 'f0c04f')[(r+b) % 3], R(x+94+i*8, 16+r*22, 6, 13, 2)) for r in range(3) for i in range(2)]
    c.shape('8d857c', R(-4, 98, W+8, 6)); [c.shape('cf6a5c', E(q, 116, 14, 5)) for q in range(30, W, 70)]; return c
def paper():
    c = base('f3dfc0', 'cfae8a', 9, 98)
    for r in range(3):
        y = 30+r*30; c.pen([(0, y), (W, y)], 'a9774f', 3); u = 4; i = r*3
        while u < W-10:
            t = (i*7+r) % 5; k = (10, 9, 16, 12, 14)[t]; col = ('e8a0a4', 'f2cd72', '9ccab0', 'a9c4e0', 'c9a9d3', 'f0b07a')[(i*5+r) % 6]
            if t == 2: c.shape(col, E(u+8, y-9, 7, 7)); c.fill(c.mask(E(u+5, y-10, 1, 1), E(u+11, y-10, 1, 1)), art.INK)
            elif t == 4: c.shape(col, P((u+1, y-2), (u+3, y-18), (u+11, y-18), (u+13, y-2))); c.shape('fbf6ea', R(u+4, y-12, 6, 5))
            else: c.shape(col, R(u, y-10-(i*3) % 10, k, 9+(i*3) % 10, 1))
            u += k+3; i += 1
    for i, q in enumerate(range(20, W, 54)): c.pen([(q, 0), (q, 4)]); cast.star(c, q, 9, 6, ('f0c04f', 'e8a0a4', '9ccab0')[i % 3])
    return c
def park():
    """경의선숲길: 옛 철길과 나무, 산책로"""
    c = base('cfe3e4', 'a9bf86', 11, 78); [c.fill(c.mask(E(q, 78, 60, 26)), 'b4cba0') for q in range(0, W+60, 90)]; [(c.shape(('f0e6d2', 'dcaa8e', 'd8d4c8')[i % 3], R(q, 26-(i % 3)*8, 46, 60)), [window(c, q+8+k*18, 34-(i % 3)*8, 9, 10, (i+k) % 2 == 0) for k in range(2)]) for i, q in enumerate(range(20, W, 150))]
    for i, q in enumerate(range(-10, W, 74)): c.shape('a37f68', R(q+16, 40, 7, 46)); art.clump(c, [(q+20, 24, 26, 16), (q+4, 36, 18, 11), (q+38, 36, 18, 11)], ('ffd45e', 'ee9a55', '9cba7c')[i % 3], ('ffe48e', 'f6b57c', 'b4cd92')[i % 3], i)
    m = c.mask(R(0, 88, W, 14)); c.fill(m, 'dcc9a6'); [c.fill(c.mask(R(q, 106, 6, 14)), '9a7a5c') for q in range(0, W, 14)]; c.fill(c.mask(R(0, 108, W, 2), R(0, 116, W, 2)), '8d959a'); [c.fill(c.mask(E((q*53) % W, 84+(q*17) % 36, 2.6, 1.6)), ('f0c04f', 'e8925a')[q % 2]) for q in range(50)]; return c
def hill():
    """언덕 위에서 본 서울: 지붕들과 탑이 선 산"""
    c = base('f3c9a6', 'b9ad98', 13, 104); [c.fill(c.mask(R(0, y, W, 60)), q) for y, q in ((26, 'f6d4ac'), (46, 'f9e0b8'))]; c.fill(c.mask(P((0, 84), (90, 62), (190, 72), (280, 40), (330, 36), (400, 58), (W, 70), (W, 124), (0, 124))), 'a9a3bd'); c.fill(c.mask(R(303, 6, 3, 34), E(304.5, 20, 6, 5), R(301, 24, 7, 6)), '8a84a4'); c.lit('fff3d2', E(120, 40, 12, 12))
    for i in range(26): q = (i*47) % W; y = 66+(i*13) % 22; k = 26+(i*7) % 18; c.shape(('f0e6d2', 'dcaa8e', 'd8d4c8', 'c9b7a0')[i % 4], R(q, y+8, k, 40)); c.shape(('c0705c', '7d858c', '6fae90')[i % 3], P((q-3, y+9), (q+5, y), (q+k-5, y), (q+k+3, y+9))); c.lit(LIT2, R(q+6, y+14, 6, 6)) if i % 2 else None
    c.shape('8d959a', R(-4, 100, W+8, 4)); [c.shape('8d959a', R(q, 100, 4, 26)) for q in range(12, W, 38)]; return c

FW = 168
def plate(c, x, y, rx, ry): c.shape('fbf6ea', E(x, y, rx, ry)); c.arc(x, y, rx*.8, ry*.78, 0, 360, 'd9cfc0', 1.4)
def steam(c, xs, y): pass                                      # 김은 2.6부터 ink.gd steamy()가 움직이게 그린다
def cook(c, m, x, y, rx, ry, near=1.12, far=.8, grain=0, seed=1):
    """가운데는 밝고 가장자리는 노릇하게 네 단계로 익힌 색. grain은 바삭한 결의 세기"""
    if not m.any(): return
    yy, xx = np.where(m); d = np.hypot((xx/c.s-x)/rx, (yy/c.s-y)/ry); k = near+(far-near)*np.round(np.clip(d, 0, 1)*4)/4
    if grain:
        z = max(3, round(3.2*c.s)); n = np.asarray(Image.fromarray(np.random.default_rng(seed).random((c.h//z+3, c.w//z+3)).astype(np.float32)).resize((c.w, c.h), Image.BICUBIC))[yy, xx]
        k = k+grain*((n > .78)*.9-(n < .2)*.9)
    c.a[yy, xx, :3] = np.clip(c.a[yy, xx, :3]*np.stack([k**.62, k, k**1.35], 1), 0, 255).astype(np.uint8)   # 어두워질수록 붉고 따뜻하게
def shine(c, *spots): [c.fill(c.mask(E(x, y, rx, ry)), 'fffdf2') for x, y, rx, ry in spots]
def food(k):
    c = Cel(FW, H); m = c.mask(R(0, 0, FW, H)); c.fill(m, ('f3c97e', 'e9a08c', 'a9cfd3', 'd3bfe0', 'c3d8a0', 'f3b98c')[k])
    for i in range(18): a = i*math.tau/18; c.fill(m & c.mask(P((84, 64), (84+190*math.cos(a), 64+190*math.sin(a)), (84+190*math.cos(a+.17), 64+190*math.sin(a+.17)))), ('f8daa0', 'f2b9a6', 'c3dfe2', 'e3d3ec', 'd8e6bc', 'f8d0a8')[k])
    cast.INK = (62, 40, 48)
    if k == 0:                                                 # 반으로 가른 붕어빵
        for d, x in ((-1, 50), (1, 118)):
            c.shape('d99242', E(x+d*6, 66, 36, 27), *([P((x+d*30, 66), (x+d*50, 44), (x+d*52, 88))] if d > 0 else [])); m2 = c.mask(E(x+d*6, 66, 36, 27), *([P((x+d*30, 66), (x+d*50, 44), (x+d*52, 88))] if d > 0 else [])); c.fill(m2, 'eaa850'); cook(c, m2, x+d*2, 58, 46, 40, 1.12, .74, .1, 5+d)
            for r2 in range(3):                                # 틀에 눌린 비늘
                for q in range(4): c.arc(x+d*(2+r2*10), 50+q*11+(r2 % 2)*5, 6, 6, -70 if d > 0 else 110, 70 if d > 0 else 250, 'a8622e', 1.5); c.arc(x+d*(.6+r2*10), 49.4+q*11+(r2 % 2)*5, 6, 6, -50 if d > 0 else 130, 30 if d > 0 else 210, 'ffdc92', 1)
            if d > 0: [c.pen([(x+33, 66+q*5), (x+48, 66+q*15)], 'a8622e', 1.3) for q in (-1, 0, 1)]
            c.pen([(x+d*-6, 42.6), (x+d*10, 41), (x+d*24, 47)], 'fff0c0', 2.6); shine(c, (x+d*29, 52, 2.4, 1.8))
            c.shape('f7e3b8', E(x-d*24, 68, 9, 25)); c.shape('6f3430', E(x-d*24, 70, 6.4, 18)); [c.fill(c.mask(E(x-d*24+a, 70+b, 1.8, 2.2)), '9a5548') for a, b in ((-2, -9), (2, -3), (-2, 5), (1, 11))]; shine(c, *[(x-d*24+a, 70+b, .8, .9) for a, b in ((-2.6, -10), (1.4, -4), (-2.6, 4), (.4, 10))]); [c.fill(c.mask(E(x-d*24+a, 68+b, 1, 1.4)), 'e2bd78') for a, b in ((-7.4, -8), (7.2, 6), (-7, 12), (6.6, -14))]
        c.fill(c.mask(E(18, 58, 2.6, 2.8)), cast.INK); steam(c, (66, 82, 98), 36); c.shape('6f3430', E(84, 104, 5, 4)); shine(c, (82.4, 102.6, 1.3, .9)); [c.fill(c.mask(E(x, y, r3, r3*.7)), 'c98a45') for x, y, r3 in ((64, 104, 1.8), (102, 108, 1.4), (72, 112, 1.2), (96, 100, 1))]
    if k == 1:                                                 # 떡볶이와 김밥
        plate(c, 66, 78, 58, 32); m2 = c.shape('cf4a36', E(66, 76, 48, 24)); cook(c, m2, 66, 70, 50, 26, 1.08, .8); c.arc(66, 76, 43, 20, 196, 250, 'f58a68', 2.4); c.arc(66, 76, 43, 20, 20, 62, 'f58a68', 1.8); rng = np.random.default_rng(3)
        for x, y, r in ((38, 72, 0), (58, 66, 1), (82, 70, 0), (50, 84, 1), (74, 86, 0), (94, 80, 1)): q = 9 if r else -7; c.shape('ea7350', L(10, (x-9, y-q*.4), (x+9, y+q*.4))); m2 = c.mask(L(10, (x-9, y-q*.4), (x+9, y+q*.4))); cook(c, m2, x-2, y-3, 14, 9, 1.1, .8); c.pen([(x-8, y-q*.35-3), (x+4, y+q*.2-3)], 'ffd9bd', 2.2); shine(c, (x+7, y+q*.3-2.4, 1.3, 1))
        c.shape('fbf6ea', E(66, 74, 11, 8)); c.shape('f0b63f', E(66, 74, 5.4, 4.4)); [c.fill(c.mask(R(x, y, 5, 2)), '7fa35f') for x, y in ((44, 78), (84, 62), (70, 92), (30, 80))]; shine(c, (63, 71, 3, 1.6), (64, 72.6, 1.4, 1.2)); [c.fill(c.mask(E(24+rng.random()*84, 60+rng.random()*32, 1, .8)), 'fff0c8') for _ in range(16)]; steam(c, (48, 70, 90), 42)
        for x, y in ((136, 92), (150, 72), (132, 58)): c.shape('4a5248', E(x, y, 15, 13)); c.arc(x, y, 13.4, 11.4, 200, 262, '8fa08e', 1.4); m2 = c.shape('fbf6ea', E(x, y, 11.6, 9.8)); cook(c, m2, x, y, 12, 10, 1, .95, .07, x); [c.fill(c.mask(E(x+a, y+b, 2.6, 2.4)), q) for a, b, q in ((-4, -2, 'e8974a'), (3, -3, '7fa35f'), (0, 3, 'f0c04f'), (5, 3, 'd9584e'))]
    if k == 2:                                                 # 삼각김밥, 컵라면, 바나나우유
        m2 = c.shape('fbf6ea', P((14, 100), (44, 42), (50, 42), (78, 100))); cook(c, m2, 44, 72, 40, 40, 1, .93, .07, 9); [c.arc(18+(q*17) % 54, 98-(q*23) % 44, 1.8, 1.2, 0, 200, 'ddd3c0', .9) for q in range(22) if abs(18+(q*17) % 54-47) < (54-(q*23) % 44*.95)*.42]; m2 = c.shape('4a5248', R(30, 76, 33, 25, 1)); cook(c, m2, 40, 82, 26, 20, 1.2, .9, .08, 3); c.pen([(34, 79), (42, 79)], '9db09a', 1.4); c.fill(c.mask(E(46, 62, 6, 4)), 'e8974a'); c.pen([(24, 92), (30, 80)], 'e4dccb', 1.6)
        c.shape('e4573f', P((86, 56), (130, 56), (122, 106), (94, 106))); c.shape('fbf6ea', E(108, 56, 23, 7)); c.shape('e9994e', E(108, 56, 18, 5)); [c.arc(97+i*4.4, 56+(i % 2), 5, 2.6, 180, 360, 'fbe3a0', 1.5) for i in range(6)]; [c.fill(c.mask(E(x, y, 1.5, 1)), q) for x, y, q in ((97, 57.6, '7fa35f'), (112, 58.4, '7fa35f'), (119, 56, 'd9584e'))]; shine(c, (102, 53.6, 2, .7)); m2 = c.mask(P((86, 60), (130, 60), (122, 106), (94, 106))); cook(c, m2, 102, 76, 34, 44, 1.08, .84); c.pen([(93, 66), (98, 100)], 'ffb09a', 2.4); text(c, 108, 68, '컵라면', 'fbf6ea', 16); steam(c, (98, 114), 46); c.pen([(120, 54), (134, 26)], 'c79a5c', 2.4); c.pen([(124, 54), (140, 28)], 'c79a5c', 2.4)
        c.shape('f7e08f', R(138, 58, 24, 46, 9)); c.shape('7fae78', R(142, 52, 16, 8, 2)); c.pen([(150, 52), (154, 36)], 'e8877a', 2.4); c.shape('fbf6ea', R(138, 70, 24, 14, 1)); c.arc(150, 71, 7, 8, 20, 160, 'e0a93f', 3)
    if k == 3:                                                 # 스티커를 붙인 그림일기
        c.shape('fbf6ea', P((26, 22), (136, 16), (144, 104), (34, 112))); c.fill(c.mask(P((36, 80), (138, 74), (142, 100), (38, 106))), 'b9d39a'); c.fill(c.mask(E(120, 34, 9, 9)), 'f3b04a')
        c.shape('dd7f3e', E(68, 62, 18, 17)); c.shape('f7cd6b', E(68, 63, 11, 11)); c.fill(c.mask(R(59, 58, 8, 5, 2), R(69, 58, 8, 5, 2)), cast.INK); c.arc(68, 67, 4, 3, 10, 170); c.shape('fdf6ea', R(94, 54, 24, 20, 5), L(6, (100, 54), (99, 40)), L(6, (112, 54), (113, 40))); [c.fill(c.mask(E(q, 62, 1.6, 2.2)), cast.INK) for q in (101, 111)]; c.arc(106, 66, 3, 2.4, 10, 170)
        c.pen([(62, 80), (58, 94)], w=2); c.pen([(74, 80), (78, 94)], w=2); c.pen([(100, 76), (97, 92)], w=2); c.pen([(112, 76), (115, 92)], w=2); [cast.star(c, x, y, r, q) for x, y, r, q in ((140, 22, 13, 'f0c04f'), (32, 104, 10, 'e8877a'), (148, 88, 9, '86b09a'))]
        c.shape('d9584e', L(6, (150, 50), (160, 70))); c.shape('f4cfa8', P((158, 68), (163, 66), (164, 76)))
    if k == 4:                                                 # 낙엽을 쓴 강아지 콩이
        [c.shape('f3e6cf', L(13, (x, 84), (x, 106))) for x in (64, 104)]; c.shape('f3e6cf', E(84, 88, 32, 20)); c.shape('f3e6cf', L(9, (114, 84), (130, 66))); c.shape('f3e6cf', E(78, 52, 34, 29)); [c.shape('c58a5c', E(x, 54, 10, 20)) for x in (45, 111)]; [c.fill(c.mask(E(x, 49, 3.4, 4.4)), cast.INK) for x in (66, 90)]; [c.fill(c.mask(E(x-1, 47, 1.2, 1.4)), 'ffffff') for x in (66, 90)]; c.shape(cast.INK, E(78, 58, 5, 3.6), line=False); c.shape('b8434a', P((70, 65), (86, 65), (82, 74), (74, 74))); c.shape('f29a92', E(78, 74, 5, 6)); [c.fill(c.mask(E(x, 60, 5, 3)), 'f2a08e') for x in (56, 100)]
        c.shape('f0c04f', P((78, 25), (60, 14), (68, 6), (78, 10), (88, 6), (96, 14))); c.pen([(78, 25), (78, 31)], 'c08f36', 2.4); [c.shape(q, P((x, y), (x-8, y-6), (x, y-11), (x+8, y-6))) for x, y, q in ((24, 34, 'e8925a'), (146, 32, 'f0c04f'), (20, 96, 'f0c04f'), (150, 100, 'e8925a'))]
    if k == 5:                                                 # 계단 꼭대기에서 본 노을
        c.fill(m & c.mask(P((0, 78), (50, 58), (96, 40), (130, 56), (FW, 66), (FW, H), (0, H))), 'b08fa8'); c.lit('fff0c0', E(46, 36, 16, 16)); c.shape('8d7a9a', R(94, 12, 4, 30)); c.shape('8d7a9a', E(96, 24, 8, 6))
        for i in range(15): q = (i*37) % 160; y = 68+(i*11) % 34; u = 24+(i*5) % 14; c.shape(('f0e6d2', 'dcaa8e', 'd8d4c8')[i % 3], R(q, y+8, u, 60)); c.shape(('c0705c', '7d858c', '6fae90')[i % 3], P((q-3, y+9), (q+4, y), (q+u-4, y), (q+u+3, y+9))); c.lit(LIT2, R(q+6, y+15, 7, 7))
    cast.INK = art.INK; return c

# ------------------------------------------------ 1.8 먹골: 7호선, 배 가게, 만두집, 붓글씨방, 장미 거리, 징검다리, 장미터널
def line7(train=True):
    c = base('dfe2d2', 'bdb7ae', 1, 98); [c.pen([(q, 0), (q, 97)], 'c6cab6') for q in range(0, W, 30)]; [c.pen([(0, q), (W, q)], 'c6cab6') for q in (22, 44, 66)]
    c.shape('7d8a34', R(-4, 6, W+8, 9)); text(c, W/2, 18, '먹골', '5a4436', 26)
    if not train:
        c.fill(c.mask(R(0, 46, W, 52)), '6f6a72'); [c.fill(c.mask(R(q, 46, 8, 46)), '615c65') for q in range(10, W, 60)]; c.fill(c.mask(R(0, 88, W, 3), R(0, 94, W, 2)), 'b9b4b0'); [c.lit(LIT2, R(q, 54, 26, 5, 1)) for q in range(34, W, 120)]; c.fill(c.mask(R(0, 100, W, 5)), 'f0c95e'); return c
    m = c.shape('dcdcd4', R(-6, 46, W+12, 46, 6)); c.fill(m & c.mask(R(-6, 74, W+12, 7)), '8a9638')
    for q in range(8, W, 78): c.shape('dfe0b0', R(q, 50, 26, 40, 1)); c.pen([(q+13, 50), (q+13, 89)]); c.lit(LIT2, R(q+34, 53, 34, 16, 3)); c.shape('6a5a58', E(q+44, 63, 4, 4), E(q+58, 62, 4, 4), line=False)
    c.fill(c.mask(R(0, 100, W, 5)), 'f0c95e'); return c
def pearshop():
    c = base('f3ecc6', 'c9a478', 21, 96); [c.pen([(0, y), (W, y)], 'a9774f', 3) for y in (34, 66)]; [art.pear(c, 12+i*20, 25+r*32, 8) for r in range(2) for i in range(24)]
    for q in range(4, W, 80): c.shape('c39a68', R(q, 84, 72, 34, 2)); [art.pear(c, q+10+i*13, 80-(i % 2)*4, 7.4) for i in range(5)]; [c.pen([(q+3, y), (q+69, y)], '9f7a4d') for y in (95, 106)]
    return c
def mandushop():
    c = base('f6d9bd', 'c08f6a', 22, 90); art.awning(c, -8, -6, W+16, 15, 'd9584e', 'f7f1e2', 26)
    for q in range(16, W, 96):
        for k in range(4): c.shape('d9b27c', R(q, 82-k*16, 60, 15, 2)); c.pen([(q+4, 89-k*16), (q+56, 89-k*16)], 'b08850')
        [(c.shape('fffaf0', E(q+12+i*18, 31, 9, 7)), c.arc(q+12+i*18, 30, 4, 3, 190, 350, 'd8c9b0')) for i in range(3)]; [c.pen([(q+a, 22), (q+a+5, 16), (q+a, 11)], 'ffffff', 3) for a in (14, 40)]
    c.shape(WOOD, R(-4, 98, W+8, 9)); [text(c, q, 106, t, 'b8392f', 15) for q, t in ((90, '고기'), (240, '김치'), (390, '왕만두'))]; return c
def inkroom():
    c = base('e6d9bf', 'a9805c', 23, 92); [c.pen([(0, y), (W, y)], 'd6c6a6') for y in range(14, 90, 15)]
    for i, t in enumerate(('먹골', '웃음', '봄날', '산책', '장미', '둘이')): q = 34+i*82; c.shape('fffdf4', R(q-19, 8, 38, 70, 1)); c.shape('8a6a4a', R(q-22, 4, 44, 4, 1), R(q-22, 77, 44, 4, 1)); text(c, q, 10, t, '3f383c', 31, 31); c.shape('d9483f', R(q+8, 68, 7, 7, 1), line=False)
    c.shape('8a5f48', R(-4, 98, W+8, 8)); [(c.shape('4a4448', R(q, 90, 30, 9, 2)), c.fill(c.mask(R(q+4, 92, 16, 4, 1)), '2f2a30'), c.shape('a9774f', L(3, (q+42, 98), (q+50, 74))), c.shape('3f383c', E(q+51, 71, 3, 5))) for q in range(24, W, 110)]; return c
def rosestreet():
    c = base('8fa3d0', 'c9b8a8', 24, 96); [c.fill(c.mask(R(0, y, W, 60)), q) for y, q in ((30, 'b3afd6'), (56, 'e6bccb'))]; [(c.shape(q, R(x, 40, 62, 56)), [c.lit(LIT, R(x+8+k*24, 50+r*20, 14, 12, 1)) for k in range(2) for r in range(2)]) for x, q in ((14, 'e8cfae'), (150, 'cfd3c4'), (300, 'e3b6a4'), (420, 'dccbb4'))]
    for q in (76, 236, 396): top = [(q-66+132*i/10, 42-34*math.sin(math.pi*i/10)) for i in range(11)]; art.vine(c, [(q-66, 100), (q-66, 46)]+top+[(q+66, 46), (q+66, 100)], 6, q); [c.lit('fff0a8', E(x, y+12, 3.4, 3.8)) for x, y in top[1:-1]]
    [c.fill(c.mask(E((q*53) % W, 100+(q*17) % 22, 3, 1.8)), ('f59ab0', 'e8566c')[q % 2]) for q in range(40)]; return c
def stream():
    c = base('cbe6ec', '9fd0dc', 25, 66); [c.fill(c.mask(E(q, 20, 30, 8), E(q+22, 16, 20, 9)), 'f4fbfb') for q in (60, 230, 400)]; [(c.shape(('f0e6d2', 'dcaa8e', 'd8d4c8')[i % 3], R(q, 18+(i % 3)*6, 34, 40)), [c.fill(c.mask(R(q+6+k*13, 26+(i % 3)*6, 7, 7)), 'a9c7cf') for k in range(2)]) for i, q in enumerate(range(8, W, 66))]
    c.shape('a9c97e', R(-4, 50, W+8, 16)); [c.fill(c.mask(E((q*37) % W, 50+(q*13) % 13, 3.4, 3)), ('ffd94f', 'ffe680')[q % 2]) for q in range(90)]; [c.pen([((q*61) % W, 72+(q*19) % 48), ((q*61) % W+22, 72+(q*19) % 48)], 'e6f6f8', 2) for q in range(26)]
    for q in range(20, W, 74): c.shape('b9b4ac', R(q, 92, 48, 17, 7)); c.fill(c.mask(R(q+5, 94, 34, 5, 2)), 'd6d1c8'); c.arc(q+24, 113, 30, 5, 10, 170, 'f2fbfc', 2)
    return c
def tunnel():
    c = base('cfe8c8', 'd8c8a6', 26, 100); [art.vine(c, [(0, y), (W, y)], 8, 60+y, gap=13) for y in (8, 24, 42)]; [art.vine(c, [(x, 54), (x, 100)], 6, x+3) for x in range(6, W, 78)]; [c.lit('fff0a8', E(q, 56+3*(q % 2), 3.4, 3.8)) for q in range(24, W, 27)]; [c.fill(c.mask(E((q*53) % W, 104+(q*17) % 18, 3, 1.8)), ('f59ab0', 'e8566c')[q % 2]) for q in range(44)]; return c
def food2(k):
    c = Cel(FW, H); m = c.mask(R(0, 0, FW, H)); c.fill(m, ('cfdc8a', 'f0ab98', 'd9d3c6', 'f6b6c4', 'a9dbe6', 'bfe0b4')[k])
    for i in range(18): a = i*math.tau/18; c.fill(m & c.mask(P((84, 64), (84+190*math.cos(a), 64+190*math.sin(a)), (84+190*math.cos(a+.17), 64+190*math.sin(a+.17)))), ('e0e9ac', 'f6c6b6', 'e8e3d8', 'fbd0da', 'c6eaf0', 'd6eccc')[k])
    cast.INK = (62, 40, 48)
    if k == 0:                                                 # 얼굴만 한 먹골배
        m2 = c.shape('e6c56a', E(76, 70, 50, 45)); cook(c, m2, 62, 54, 72, 68, 1.12, .78, .05, 6); c.arc(76, 70, 45, 40, 188, 248, 'fff3c4', 3.4); shine(c, (57, 48, 6, 3.4), (47, 58, 2.2, 2.6)); [(c.fill(c.mask(E(x, y, r3, r3*1.2)), 'bfe4ee'), shine(c, (x-r3*.3, y-r3*.4, r3*.36, r3*.4))) for x, y, r3 in ((98, 52, 3.4), (106, 70, 2.6), (88, 88, 3), (60, 96, 2.4), (44, 82, 2.8))]; rng = np.random.default_rng(4); [c.fill(c.mask(E(76+42*r*math.cos(a), 70+38*r*math.sin(a), 1.4, 1.2)), 'b8923f') for a, r in zip(rng.random(34)*6.28, rng.random(34)**.5)]; c.pen([(76, 27), (80, 10)], '7d5a3f', 4); c.shape('8fbf6a', P((80, 16), (98, 6), (112, 14), (96, 21)))
        c.shape('fffbe6', P((124, 116), (160, 104), (156, 72), (134, 62))); c.pen([(134, 62), (124, 116)], 'd9b84f', 4); [c.shape('5a4038', E(q, y, 2, 3.4)) for q, y in ((143, 86), (146, 96))]; [cast.drop(c, x, y, 2) for x, y in ((132, 40), (148, 48))]
    if k == 1:                                                 # 찜통 가득 왕만두
        c.shape('d9b27c', E(84, 82, 70, 34)); m2 = c.shape('ecd3a4', E(84, 76, 62, 28)); cook(c, m2, 84, 70, 64, 30, 1.04, .84, .06, 2); [c.pen([(20+q*9, 92+18*(1-((q-7)/7.5)**2)**.5-6), (20+q*9, 92+18*(1-((q-7)/7.5)**2)**.5+3)], 'b98d58', 1.2) for q in range(1, 14)]
        for x, y in ((50, 70), (84, 60), (118, 70), (66, 86), (102, 86)): m2 = c.shape('fffaf0', E(x, y, 19, 14)); cook(c, m2, x-4, y-4, 22, 17, 1.02, .87); [c.pen([(x, y-9), (x+q, y-4+abs(q)*.22), (x+q*1.5, y+3)], 'd2c0a4', 1.3) for q in (-9, -5, -1.6, 1.6, 5, 9)]; shine(c, (x-9, y-4, 2.6, 1.6), (x+11, y+4, 1.6, 1)); c.fill(c.mask(E(x, y-10, 3.4, 2.4)), 'e6d8bf')
        steam(c, (46, 84, 122), 38); c.pen([(150, 20), (112, 62)], 'a9774f', 4); c.pen([(162, 30), (120, 66)], 'a9774f', 4)
    if k == 2:                                                 # 재채기로 완성한 붓글씨
        c.shape('fffdf4', R(24, 10, 104, 104, 1)); I = cast.INK; text(c, 70, 14, '먹', '3a3238', 78); [c.fill(c.mask(E(x, y, r, r*.9)), I) for x, y, r in ((108, 34, 9), (116, 48, 4), (100, 22, 4), (121, 28, 3), (40, 98, 5), (52, 104, 3))]; c.shape('d9483f', R(108, 94, 13, 13, 1)); c.shape('a9774f', L(7, (156, 14), (142, 66))); c.shape('3f383c', P((134, 64), (149, 68), (136, 96)))
    if k == 3:                                                 # 장미 한 송이
        c.pen([(84, 78), (80, 122)], '6fa060', 5); c.shape('8fc07e', P((82, 100), (108, 86), (120, 96), (98, 108))); c.shape('8fc07e', P((81, 106), (56, 94), (46, 104), (66, 114))); art.rose(c, 84, 54, 40); [cast.star(c, x, y, r, 'fff0a8') for x, y, r in ((26, 30, 10), (142, 26, 12), (148, 78, 8), (20, 82, 7))]
    if k == 4:                                                 # 풍덩 직전의 징검다리
        c.fill(m & c.mask(R(0, 62, FW, 64)), '86c8dc'); [c.pen([(x, y), (x+26, y)], 'e6f6f8', 3) for x, y in ((8, 74), (120, 70), (70, 112), (134, 100), (4, 108))]; [(c.shape('b9b4ac', E(x, y, 27, 12)), c.fill(c.mask(E(x-4, y-3, 18, 5)), 'd9d4cb')) for x, y in ((34, 92), (134, 88))]
        c.shape('fffaf0', E(84, 48, 20, 15)); c.shape('fffaf0', E(102, 30, 11, 11)); c.shape('f2a03e', P((111, 27), (124, 31), (111, 36))); c.fill(c.mask(E(105, 28, 2, 2.6)), cast.INK); c.shape('fffaf0', P((74, 46), (50, 26), (66, 56))); [cast.drop(c, x, y, 2.4) for x, y in ((60, 78), (84, 86), (106, 76))]; text(c, 40, 8, '꽥!', 'e8566c', 28)
    if k == 5:                                                 # 끝없는 장미터널
        for i in range(5): r = 1-i*.19; top = [(84-76*r*math.cos(math.pi*j/12), 72-62*r*math.sin(math.pi*j/12)) for j in range(13)]; c.fill(c.mask(P(*top, (84+76*r, 124), (84-76*r, 124))), ('9fcf90', 'b4dca4', 'cbe8ba', 'e2f2cf', 'fffbe0')[i]); art.vine(c, [(84-76*r, 122)]+top+[(84+76*r, 122)], 9*r, i+90, gap=13*r)
        c.shape('ead8b4', P((74, 84), (94, 84), (132, 124), (36, 124)))
    cast.INK = art.INK; return c

# ------------------------------------------------ 2.3 둘이 사는 집: 방 두 칸, 집에 놓는 물건, 집에서만 하는 자세
NW, WALL, FLOOR = 420, 176, 134                               # 방 한 칸의 폭, 벽 높이, 바닥 깊이. nest.gd와 같아야 한다
def wallpaper(k):
    c = Cel(NW, WALL); m = c.mask(R(0, 0, NW, WALL)); c.fill(m, ('fbe6c4', 'd8e8dc', 'f8d9d6', '8fa4c8')[k]); c.wash(m, 130+k, 46, 6); b = ('f3d3a4', 'c3dac9', 'f0c3c2', '7d92b8')[k]
    if k == 0: [c.fill(c.mask(R(q, 0, 12, WALL)), b) for q in range(8, NW, 34)]
    if k == 1: [[c.fill(c.mask(E(q+(r % 2)*19+a*3.4, 16+r*27+d*3.4, 2.7, 2.7)), 'fffaf0') for a, d in ((-1, 0), (1, 0), (0, -1), (0, 1))]+[c.fill(c.mask(E(q+(r % 2)*19, 16+r*27, 2, 2)), 'f2cd72')] for r in range(7) for q in range(12, NW, 38)]
    if k == 2: [[c.fill(c.mask(E(q+a, 6+r*30, 2.4, 2.4)), b) for a in (0, 15)]+[cast.heart(c, q+7+(r % 2)*15, 20+r*30, 4, 'e9a3a6')] for r in range(6) for q in range(4, NW, 34)]
    if k == 3: [cast.star(c, (q*61+17) % NW, (q*37+9) % (WALL-20), 3+q % 3*1.6, ('ffe7ae', 'fbf6ea', 'c9d6ee')[q % 3]) for q in range(44)]
    c.fill(c.mask(R(0, WALL-20, NW, 20)), ('c99a72', '9fb9a6', 'd9a3a0', '62769c')[k]); [c.pen([(q, WALL-18), (q, WALL-2)], ('b3835c', '8aa592', 'c58c8a', '53668a')[k]) for q in range(10, NW, 26)]; c.pen([(0, WALL-20), (NW, WALL-20)], w=1.6); c.pen([(0, WALL-1), (NW, WALL-1)], w=1.8); return c
def flooring(k):
    c = Cel(NW, FLOOR); m = c.mask(R(0, 0, NW, FLOOR)); c.fill(m, ('e6b987', 'f1dfb4', 'c9d8dc', 'b98a68')[k]); c.wash(m, 140+k, 40, 8); d = ('cf9d6b', 'dcc48f', 'b2c5ca', 'a07454')[k]; ys = [0, 16, 37, 63, 95, FLOOR]
    if k in (0, 3):
        for i in range(5): c.pen([(0, ys[i]), (NW, ys[i])], d, 1.4); [c.pen([(q+(q-NW/2)*ys[i]*.0022, ys[i]), (q+(q-NW/2)*ys[i+1]*.0022, ys[i+1])], d, 1.4) for q in range((i % 2)*48-60, NW+60, 96)]
    elif k == 1: [c.pen([(q+(q-NW/2)*0, 0), (NW/2+(q-NW/2)*1.36, FLOOR)], d, 1.4) for q in range(-120, NW+130, 70)]; [c.pen([(0, y), (NW, y)], 'e6d09c', 1) for y in range(5, FLOOR, 7)]; [c.fill(c.mask(P((q-3, 0), (q+3, 0), (NW/2+(q-NW/2)*1.36+4, FLOOR), (NW/2+(q-NW/2)*1.36-4, FLOOR))), 'a9b57c') for q in (0, 140, 280, 420)]
    else: [[c.fill(c.mask(P(*[(NW/2+(NW/2-(q+a)*44)*-(1+ys[i+e]*.0022), ys[i+e]) for a, e in ((0, 0), (1, 0), (1, 1), (0, 1))])), 'fbf6ea') for q in range(-2, 13) if (q+i) % 2] for i in range(5)]
    c.fill(c.mask(R(0, 0, NW, 5)), d); return c

def leaves(c, x, y, r, col, n=9, seed=0): rng = np.random.default_rng(seed); [c.shape(col if i % 3 else 'b9d38f', E(x+r*math.cos(i*math.tau/n)*(.55+.45*rng.random()), y+r*.8*math.sin(i*math.tau/n)*(.55+.45*rng.random()), r*.42, r*.36)) for i in range(n)]
def things():
    """집에 놓는 물건. 발이 닿는 아래쪽 가운데가 자리다. _로 끝나는 짝은 앞이나 다른 순간의 그림"""
    o = {}
    def new(n, w, h): c = Cel(w, h); o[n] = c; return c
    # 처음부터 있는 것
    c = new('futon', 138, 62); c.shape('f7eed9', R(4, 14, 128, 44, 10)); [(c.shape('a9c4e0', R(q, 5, 56, 27, 9)), c.shape('ffffff', R(q+4, 8, 48, 20, 8))) for q in (9, 71)]
    c = new('blanket', 134, 46); m = c.shape('ef9a86', P((8, 6), (124, 6), (130, 38), (2, 38)), *[E(10+q*16.4, 37, 9, 5) for q in range(8)]); [c.fill(m & c.mask(E((q*31) % 126+4, (q*17) % 36+5, 4.4, 4.2)), 'fbd9c6') for q in range(20)]; c.fill(m & c.mask(R(0, 0, 134, 13)), 'fffaf0'); c.pen([(6, 14), (126, 14)], w=1.4)
    c = new('table', 92, 44); [c.shape('a97148', P((q, 18), (q+8, 18), (q+7+d, 42), (q+1+d, 42))) for q, d in ((12, -3), (68, 3))]; c.shape('c98d5a', E(45, 17, 43, 14)); c.shape('dca670', E(45, 14, 43, 13)); c.arc(45, 14, 30, 8, 200, 330, 'c98d5a'); c.arc(45, 14, 16, 4, 20, 160, 'c98d5a')
    c = new('cushion', 58, 30); m = c.shape('7fae90', E(28, 18, 26, 10), E(28, 13, 25, 10)); c.fill(m & c.mask(E(28, 12, 14, 5)), 'a9cfb4'); c.shape('f2cd72', E(28, 12, 3, 2)); [c.shape('f2cd72', L(2.4, (q, 20), (q+d, 26))) for q, d in ((4, -2), (52, 2))]
    # 대흥에서 받는 것
    c = new('train', 128, 58); c.arc(63, 33, 56, 20, 0, 360, '8d959a', 6); c.arc(63, 33, 56, 20, 0, 360, 'd5d9da', 3); [c.pen([(63+50*math.cos(a), 33+17*math.sin(a)), (63+61*math.cos(a), 33+23*math.sin(a))], 'a97148', 2.4) for a in np.arange(0, 6.28, .33)]
    c = new('train_', 52, 34); m = c.shape('fbf6ea', R(3, 5, 45, 21, 7)); c.fill(m & c.mask(R(0, 16, 52, 5)), 'c98d3f'); [c.lit('d4ecee', R(q, 9, 8, 6, 2)) for q in (8, 19, 30)]; c.lit('ffe7ae', E(46, 20, 2, 2)); [c.shape('5a5054', E(q, 27, 3.6, 3.6)) for q in (12, 24, 38)]
    c = new('fishpillow', 80, 48); c.shape('d99242', E(35, 26, 30, 19), P((58, 26), (77, 9), (75, 26), (77, 43))); c.fill(c.mask(E(30, 19, 18, 8)), 'efb862'); [c.arc(q, 27, 6, 9, -70, 70, 'b5702f', 1.6) for q in (32, 41, 50)]; c.shape('ffffff', E(16, 21, 4.6, 4.6)); c.fill(c.mask(E(15, 21, 2, 2.4)), cast.INK); c.arc(10, 30, 5, 4, 20, 130); [c.pen([(q, 41), (q+4, 45)], 'fbe3a0', 1.6) for q in (24, 34, 44)]
    c = new('burner', 82, 52); c.shape('6f9fc0', R(9, 34, 62, 14, 3)); c.shape('5a5054', E(62, 41, 4, 4)); c.shape('5a5054', R(18, 30, 44, 5, 2)); c.shape('d5d9da', P((12, 14), (68, 14), (63, 32), (17, 32))); [c.shape('5a5054', R(q, 16, 9, 5, 2)) for q in (2, 69)]; c.shape('d9573f', E(40, 14, 28, 8)); [c.shape('fbe0cc', L(5, (x, y), (x+8, y+d))) for x, y, d in ((20, 13, 2), (34, 17, -2), (47, 13, 2), (36, 10, 1))]; c.shape('fbf6ea', E(57, 13, 5, 3.4)); c.fill(c.mask(E(57, 13, 2.4, 1.8)), 'f0b63f')
    for n, op in (('fridge', 0), ('fridge_', 1)):
        c = new(n, 92 if op else 60, 104); c.shape('8fc6c4', R(4, 4, 50, 94, 8)); [c.shape('5a5054', R(q, 97, 7, 5, 1)) for q in (10, 41)]
        if not op: c.pen([(4, 38), (54, 38)], w=1.6); c.fill(c.mask(R(10, 9, 5, 24, 2)), 'c3e6e2'); [c.shape('fbf6ea', R(44, y, 4, h, 2)) for y, h in ((18, 13), (46, 22))]; c.shape('fbf6ea', R(17, 50, 16, 18)); cast.heart(c, 25, 58, 5); c.shape('f2cd72', E(18, 26, 3, 3)); c.shape('ee6b84', E(30, 23, 3, 3))
        else:
            c.lit('fff6dc', R(9, 10, 40, 82, 3)); [c.pen([(9, y), (48, y)], 'b9c9c6', 2) for y in (34, 58, 80)]; c.shape('f7e08f', R(13, 19, 9, 14, 3)); c.shape('7fae78', R(14, 16, 7, 4, 1)); c.shape('d9584e', E(34, 28, 6, 5)); [c.shape('f7a24a', E(q, 53, 5, 5)) for q in (16, 26, 36)]; c.shape('c98d5a', R(14, 66, 28, 13, 3)); c.shape('8ec07c', E(28, 89, 14, 3)); c.shape('8fc6c4', P((54, 6), (84, 12), (84, 102), (54, 97))); [c.shape('fbf6ea', P((58, y), (80, y+3), (80, y+14), (58, y+11))) for y in (24, 50, 76)]
    c = new('drawing', 82, 66); c.shape('c98d5a', R(3, 8, 74, 54, 3)); m = c.shape('fdf8e8', R(9, 14, 62, 42)); c.pen([(28, 8), (40, 1), (52, 8)], w=1.4); c.fill(m & c.mask(R(8, 44, 66, 20)), 'b9d39a'); c.fill(m & c.mask(E(63, 20, 6, 6)), 'f3b04a')
    c.shape('dd7f3e', E(28, 33, 11, 10)); c.fill(c.mask(E(28, 34, 7, 7)), 'f7cd6b'); c.fill(c.mask(R(22, 30, 5, 4, 1), R(29, 30, 5, 4, 1)), cast.INK); c.arc(28, 36, 3, 2.4, 10, 170, w=1.2); c.shape('fdf6ea', R(44, 27, 17, 15, 3), L(4, (48, 28), (47, 18)), L(4, (57, 28), (58, 18))); [c.fill(c.mask(E(q, 33, 1.1, 1.5)), cast.INK) for q in (49, 56)]; c.arc(52.5, 36, 2.4, 2, 10, 170, w=1.2); cast.heart(c, 39, 22, 4); [c.pen([(q, 43), (q+d, 52)], w=1.6) for q, d in ((24, -2), (32, 2), (49, -1), (56, 1))]
    c = new('plant', 72, 98); c.pen([(35, 70), (35, 44)], '9a6a4a', 5); c.pen([(35, 54), (22, 40)], '9a6a4a', 3); c.pen([(35, 52), (49, 38)], '9a6a4a', 3); art.clump(c, [(35, 26, 24, 17), (18, 38, 15, 11), (53, 38, 15, 11)], 'f2a552', 'ffd45e', 4); c.shape('fbf6ea', P((17, 68), (54, 68), (49, 94), (22, 94))); c.shape('fbf6ea', R(14, 63, 43, 8, 2)); c.pen([(21, 80), (28, 76), (35, 81), (42, 76), (50, 80)], '7fae90', 2)
    c = new('telescope', 70, 82); [c.shape('a97148', L(4, (34, 40), (q, 78))) for q in (14, 34, 56)]; c.shape('4f7f94', L(15, (16, 46), (46, 22))); c.shape('f2cd72', L(17, (45, 23), (49, 20))); c.shape('6fa2b6', L(18, (52, 17), (57, 13))); c.shape('5a5054', L(9, (9, 51), (13, 48))); c.shape('f2cd72', E(34, 40, 4, 4))
    # 먹골에서 받는 것
    c = new('clock', 62, 66); c.shape('7d8a34', E(30, 34, 27, 27)); c.shape('fdf8e8', E(30, 34, 21, 21)); [c.fill(c.mask(E(30+17*math.sin(i*math.tau/12), 34-17*math.cos(i*math.tau/12), 1.4, 1.4)), cast.INK) for i in range(12)]; c.shape('7d8a34', R(24, 2, 12, 7, 2)); text(c, 30, 38, '7', '7d8a34', 11)
    for n, r in (('pear', 1), ('pear_', 2)):
        c = new(n, 78, 76); m = c.shape('e6c56a', E(38, 42, 33, 30)); c.fill(c.mask(E(26, 28, 11, 7)), 'f7e3a4'); [c.fill(c.mask(E(12+(q*31) % 54, 24+(q*23) % 42, 1, 1)), 'b8923f') for q in range(20)]; c.pen([(38, 13), (41, 3)], '7d5a3f', 3.4); c.shape('8fbf6a', P((41, 8), (54, 2), (63, 8), (52, 13)))
        if r == 2: c.fill(c.grow(c.mask(E(66, 28, 15, 14), E(70, 48, 13, 12)), c.lw*2) & m, cast.INK); c.fill(c.mask(E(66, 28, 15, 14), E(70, 48, 13, 12)) & c.grow(m, c.lw*2), 'fffbe6'); c.shape('5a4038', E(58, 40, 2, 3.4))
    c = new('steamer', 78, 74); [(c.shape('d9b27c', R(8, 52-i*18, 60, 18, 4)), c.pen([(12, 61-i*18), (64, 61-i*18)], 'b08850'), c.pen([(9, 55-i*18), (67, 55-i*18)], 'c79a5c', 2)) for i in range(2)]; c.shape('ecd3a4', E(38, 33, 29, 8)); [(c.shape('fffaf0', E(x, y, 9, 7)), c.arc(x, y-3, 3, 4, 40, 140, 'd8c9b0')) for x, y in ((24, 30), (52, 30), (38, 33))]
    c = new('steamer_', 72, 34); c.shape('d9b27c', E(35, 22, 31, 9)); c.shape('ecd3a4', E(35, 17, 30, 10)); [c.arc(35, 17, q, q*.32, 0, 360, 'c79a5c') for q in (10, 20)]; c.shape('a97148', R(28, 4, 14, 8, 3))
    c = new('scroll', 54, 104); c.pen([(12, 10), (27, 2), (42, 10)], w=1.4); c.shape('b9d3c4', R(8, 10, 38, 84)); c.shape('fdf8e8', R(13, 20, 28, 62)); text(c, 27, 22, '먹고', '3a3238', 20, 19); [c.shape('a97148', R(4, y, 46, 6, 3)) for y in (7, 92)]; c.shape('d9483f', R(31, 70, 7, 7, 1)); text(c, 27, 56, '자', '3a3238', 20, 19)
    c = new('rose', 56, 82); [c.pen([(28, 56), (q, 28)], '6fa060', 2.6) for q in (13, 28, 43)]; [c.shape('8fc07e', E(q, y, 5, 3)) for q, y in ((18, 44), (38, 43), (28, 40))]; [art.rose(c, x, y, r, q) for x, y, r, q in ((13, 25, 9, 'f59ab0'), (43, 26, 9, 'e8566c'), (28, 15, 11, 'e8566c'))]; m = c.shape('9fcbe0', P((18, 48), (38, 48), (42, 62), (38, 78), (18, 78), (14, 62))); c.fill(m & c.mask(R(0, 60, 60, 4)), 'fbf6ea'); c.fill(c.mask(E(21, 68, 2, 5)), 'd4ecf4')
    c = new('tub', 124, 60); c.shape('c9584e', E(60, 18, 55, 14)); c.shape('8fd0e4', E(60, 19, 49, 10)); [c.arc(q, 19, 8, 3, 190, 340, 'e6f6f8', 1.6) for q in (28, 60, 90)]
    c = new('tub_', 124, 60); c.shape('d9584e', P(*[(60+55*math.cos(a), 18+14*math.sin(a)) for a in np.linspace(math.pi, 0, 20)], *[(60+46*math.cos(a), 42+13*math.sin(a)) for a in np.linspace(0, math.pi, 20)])); c.arc(60, 18, 55, 14, 2, 178, 'f09a90', 2.6); c.shape('ffd257', E(97, 16, 8, 6)); c.shape('ffd257', E(102, 8, 5.4, 5.2)); c.shape('f2914e', P((106, 7), (112, 9), (106, 11))); c.fill(c.mask(E(103, 7, 1, 1.2)), cast.INK)
    c = new('garland', 168, 62); p = [(4+i*8, 8+34*(1-((i-10)/10)**2)*.9) for i in range(21)]; c.pen(p, '6fa060', 2.6); [c.shape('8fc07e', E(x, y+3, 4, 2.6)) for x, y in p[1::2]]; [art.rose(c, x, y, 6.4, ('e8566c', 'f59ab0', 'fbe3e2')[i % 3]) for i, (x, y) in enumerate(p[2::4])]; [(c.pen([(x, y), (x, y+9)], w=1), c.lit(('ffe7ae', 'ffd9a0')[i % 2], E(x, y+12, 3.6, 4.4))) for i, (x, y) in enumerate(p[::2])]
    # 동네를 만지다 찾는 것
    c = new('tv', 86, 86); c.shape('a97148', R(8, 56, 68, 14, 2)); [c.shape('a97148', L(5, (q, 70), (q+d, 82))) for q, d in ((16, -3), (68, 3))]; c.pen([(42, 14), (30, 2)], '8d959a', 2.4); c.pen([(42, 14), (56, 3)], '8d959a', 2.4); c.shape('d9704e', R(12, 13, 60, 44, 6)); c.shape('5a6a74', R(17, 18, 39, 33, 6)); [c.shape('fbf6ea', E(64, y, 3.2, 3.2)) for y in (24, 34)]; [c.pen([(60, y), (68, y)], 'a94f34') for y in (43, 47, 51)]
    c = new('sofa', 164, 82); c.shape('e08a5a', R(14, 6, 134, 52, 14)); [c.pen([(q, 12), (q, 42)], 'c06f42', 1.6) for q in (58, 104)]; c.shape('eda071', R(18, 38, 126, 26, 7)); c.pen([(81, 41), (81, 62)], 'c06f42', 1.6); [c.shape('e08a5a', R(q, 28, 24, 42, 10)) for q in (4, 134)]; [c.shape('7d5a44', R(q, 69, 8, 9, 2)) for q in (16, 138)]; c.shape('e08a5a', R(22, 60, 118, 10, 3)); c.pen([(30, 14), (44, 13)], 'f6bd96', 2.4); c.shape('f2cd72', R(112, 46, 9, 9, 1)); c.pen([(114, 50), (119, 51)], w=1)
    c = new('catbed', 74, 40); c.shape('9a86c4', E(36, 22, 33, 15)); c.shape('fbeef0', E(36, 18, 25, 9)); c.shape('b6a4da', P(*[(36+33*math.cos(a), 22+15*math.sin(a)) for a in np.linspace(math.pi, 0, 16)], *[(36+25*math.cos(a), 20+9*math.sin(a)) for a in np.linspace(0, math.pi, 16)])); [c.fill(c.mask(E(36+d*4, 31+y, 1.6, 1.6)), 'fbf6ea') for d, y in ((-1.4, -1.6), (0, -2.8), (1.4, -1.6))]; c.fill(c.mask(E(36, 31.6, 3, 2.4)), 'fbf6ea')
    c = new('box', 86, 66); c.shape('b98350', P((8, 24), (74, 24), (70, 10), (14, 10))); c.shape('8a6040', P((14, 24), (68, 24), (65, 14), (18, 14)))
    c = new('box_', 100, 66); m = c.shape('d3a86c', R(14, 24, 68, 38, 1)); c.shape('e4c08a', P((14, 24), (2, 36), (4, 40), (16, 30))); c.shape('e4c08a', P((82, 24), (95, 35), (92, 40), (80, 30))); c.fill(m & c.mask(R(42, 24, 12, 38)), 'ecd3a4'); text(c, 32, 36, '집', '8a5a3a', 19); c.arc(68, 47, 6, 6, 0, 360, '8a5a3a', 1.4)
    for n, a in (('fan', 0), ('fan_', .6)):
        c = new(n, 58, 84); c.shape('6fa2b6', E(28, 76, 19, 5)); c.shape('6fa2b6', R(25, 48, 6, 27, 2)); c.shape('d4ecf0', E(28, 28, 25, 25)); [c.shape('8fd0c4', E(28+12*math.cos(a+q*math.tau/3), 28+12*math.sin(a+q*math.tau/3), 9, 7)) for q in range(3)]; c.arc(28, 28, 17, 17, 0, 360, 'fbf6ea', 1.4); [c.pen([(28, 28), (28+24*math.cos(q*math.tau/8), 28+24*math.sin(q*math.tau/8))], 'fbf6ea', 1) for q in range(8)]; c.shape('6fa2b6', E(28, 28, 4.6, 4.6))
    c = new('rocker', 88, 88); c.arc(42, 40, 44, 42, 48, 132, 'a97148', 5); [c.shape('c98d5a', L(5, *q)) for q in (((18, 10), (24, 52)), ((24, 52), (62, 52)), ((28, 52), (22, 76)), ((58, 52), (62, 76)), ((27, 36), (60, 36)), ((58, 36), (59, 52)))]; [c.pen([(18+i*1.6, 16+i*10), (30+i*1.2, 14+i*10)], 'c98d5a', 3) for i in range(4)]; c.shape('ef9a86', R(25, 44, 38, 8, 3)); c.shape('ef9a86', R(17, 8, 13, 30, 5))
    c = new('piano', 104, 66); c.shape('d9584e', R(6, 6, 90, 24, 4)); c.shape('c9483f', R(4, 28, 94, 10, 2)); c.shape('fffdf6', R(9, 24, 84, 12, 1)); [c.pen([(9+q*8.4, 25), (9+q*8.4, 35)], w=1) for q in range(1, 10)]; [c.fill(c.mask(R(15+q*8.4, 24, 4.6, 7)), cast.INK) for q in (0, 1, 3, 4, 5, 7, 8)]; [c.shape('d9584e', R(q, 38, 7, 24, 2)) for q in (10, 86)]; [cast.star(c, q, 15, 5, 'ffd257') for q in (24, 51, 78)]
    c = new('stand', 52, 104); c.shape('8d7060', E(25, 97, 14, 4)); c.shape('8d7060', R(23, 34, 4, 62, 1)); c.lit('fff0c0', P((14, 6), (36, 6), (46, 36), (4, 36))); c.pen([(6, 33), (44, 33)], 'e8b04a', 2); c.pen([(34, 37), (34, 48)], w=1.2); c.shape('e8b04a', E(34, 49, 2, 2))
    c = new('books', 66, 78); c.shape('b98350', R(4, 4, 56, 70, 2)); [c.shape('8a6040', R(9, y, 46, 18, 1), line=False) for y in (9, 31, 53)]; [[c.shape(('e8877a', '8cc0a9', 'f2cd72', '9dbbdc', 'c9a9d3')[(i*2+r) % 5], R(10+i*8.6, 11+r*22+(i*3+r) % 4, 7, 16-(i*3+r) % 4, 1)) for i in range(5 if r != 1 else 3)] for r in range(3)]; c.shape('f0a04c', E(44, 44, 6, 4.6), E(48, 39, 4, 3.6))
    c = new('disco', 46, 74); c.pen([(22, 0), (22, 28)], '8d959a', 1.8); m = c.shape('b9d3e6', E(22, 46, 18, 18)); [c.fill(m & c.mask(R(4+i*7.4, 28+j*7.4, 6, 6)), ('f4fbff', 'ffd9ec', 'fff0a8', 'c9e6ff', '9fb8d6')[(i*3+j*2) % 5]) for i in range(5) for j in range(5)]; c.arc(22, 46, 18, 18, 0, 360)
    # 방에 붙박이로 있는 것
    c = new('frame', 92, 82); c.shape('fbf6ea', R(3, 5, 84, 70, 3)); c.a[c.mask(R(10, 12, 70, 56, 1))] = 0; c.arc(45, 40, 1, 1, 0, 360) if 0 else None; c.pen([(45, 12), (45, 68)], 'fbf6ea', 5); c.pen([(10, 40), (80, 40)], 'fbf6ea', 4); c.pen([(10, 12), (80, 12), (80, 68), (10, 68), (10, 12)], w=1.4); c.shape('e8dcc0', R(0, 73, 90, 7, 2))
    c = new('curtain', 34, 90); m = c.shape('f2a99a', P((4, 4), (30, 4), (22, 44), (26, 84), (4, 84))); [c.pen([(q, 6), (q-(q-6)*.3, 44), (q, 82)], 'd9877a', 1.4) for q in (11, 19)]; c.shape('f2cd72', L(4, (5, 46), (21, 46)))
    c = new('door', 68, 126); c.shape('8d6a50', R(3, 3, 60, 122, 3)); c.shape('c98d5a', R(8, 8, 50, 117, 1)); c.shape('d9a470', R(14, 16, 38, 42, 2)); c.shape('d9a470', R(14, 68, 38, 46, 2)); c.shape('f2cd72', E(51, 66, 3, 3)); c.shape('fdf8e8', R(21, 25, 24, 15, 2)); cast.heart(c, 33, 31.6, 4.4)
    c = new('door_', 68, 126); c.shape('8d6a50', R(3, 3, 60, 122, 3)); c.shape('4a3a44', R(8, 8, 50, 117, 1)); c.shape('b57c4c', P((8, 8), (19, 14), (19, 125), (8, 125)))
    return {k: v.image() for k, v in o.items() if (v.wobble(len(k)*11+v.w, .7) or True)}

def myhouse(w, h):
    """동네에서 보이는 우리 집: 노란 벽, 주황 지붕, 다락 창문"""
    c = Cel(w+2, h); base = h-1; m = c.shape('fbe3ae', R(12, 96, w-24, base-96)); c.wash(m, 71, 34, 8); art.bricks(c, m, 'ead09a', 71, 14)
    r = c.shape('e8824e', P((w/2, 10), (w-2, 104), (2, 104))); [c.pen([(w/2-(k*w/2-6)*.98, 14+k*92), (w/2+(k*w/2-6)*.98, 14+k*92)], 'c9653a', 1.6) for k in (.3, .48, .66, .84)]; c.shape('c9653a', R(w*.74, 26, 18, 40)); c.shape('fbf6ea', R(w*.74-3, 22, 24, 7, 1))
    c.shape('fbf6ea', E(w/2, 74, 25, 25)); c.lit(LIT, E(w/2, 74, 19, 19)); c.pen([(w/2, 55), (w/2, 93)], 'fbf6ea', 3); c.pen([(w/2-19, 74), (w/2+19, 74)], 'fbf6ea', 3); c.shape('fbf6ea', R(2, 100, w-4, 8, 2))
    c.shape('fbf6ea', R(w-95, 125, 66, 50, 1)); m = c.lit(LIT, R(w-92, 128, 60, 44)); [c.fill(m & c.mask(P((w-62+d*30, 128), (w-62+d*8, 128), (w-62+d*24, 160), (w-62+d*30, 172))), 'f1a99b') for d in (-1, 1)]; c.pen([(w-62, 128), (w-62, 171)]); c.pen([(w-92, 148), (w-33, 148)]); c.shape('b98d68', R(w-98, 182, 72, 12, 1)); [c.shape(q, E(w-90+i*11, 178, 6, 6)) for i, q in enumerate(('e8566c', '8fc07e', 'f2cd72', 'e8877a', '8fc07e', 'f59ab0'))]
    x = 38; c.shape('8f9a90', R(x-12, base-9, 80, 9, 1)); art.awning(c, x-12, 126, 80, 15, 'e8566c', 'fbf6ea', 6); c.shape('7d5a44', R(x, base-88, 56, 80, 4)); c.shape('5f9a8a', R(x+4, base-84, 48, 76, 3)); c.lit(LIT, R(x+12, base-74, 32, 24, 4)); c.shape('f2cd72', E(x+44, base-38, 3, 3)); cast.heart(c, x+28, base-34, 7)
    c.shape('fbf6ea', R(w-80, base-46, 48, 22, 3)); text(c, w-56, base-43, '우리집', 'b8443a', 15); c.shape('8d6a50', R(w-58, base-24, 5, 24)); pot(c, w-22, base, bloom='f2cd72'); pot(c, x+80, base, bloom='e8877a'); c.wobble(19); return c.image()

def lounge(who, k):
    """집에서만 하는 자세. 앉기 0 보통 1 폭소 2 냠냠 3 꾸벅 4 책 5 놀람 6 삐짐 7 하트, 8 뒤돌아 앉기, 9·10 피아노, 11 번쩍 들기, 12 대롱대롱, 13 엎드려 뒹굴, 14 후후 불기"""
    c = cast.Cel(cast.CW*DR_, cast.CH*DR_, DR_); skin, sleeve, shoe = cast.LOOK[who]; head = cast.lion_head if who == 'lion' else cast.bunny_head; x = cast.MID; hy = (30 if who == 'lion' else 36); S = cast.SOLE
    e = {1: cast.LAUGH, 2: cast.EAT, 3: cast.SLEEPY, 5: cast.SHOCK, 6: cast.POUT, 7: cast.LOVE, 9: cast.BASE, 10: cast.LAUGH, 11: cast.LAUGH, 12: cast.SWEAT, 14: cast.EAT}.get(k, cast.BASE)
    def arm(d, a, b, h, v): c.shape(sleeve, L(6.6, (x+d*11, 64 if k != 12 and k != 11 else 53), (x+d*a, b))); c.shape(skin, L(4.6, (x+d*a, b), (x+d*h, v))); cast.hand(c, x+d*h, v, skin, -d)
    if who == 'lion' and k not in (8, 13): c.shape(skin, L(2.6, (x+9, 72), (x+18, 74), (x+22, 66))); c.shape(cast.MANE, E(x+23, 63, 4, 4.4))
    if k in (11, 12):
        for d in (-1, 1): c.shape(skin, L(6.4, (x+d*6, 66), (x+d*(6 if k == 11 else 8), S-4))); c.shape(shoe, R(x+d*(6 if k == 11 else 8)-5, S-5, 10, 5, 2.3))
        cast.outfit(c, who, x, 47, 25, 23, 0); head(c, x, hy, 0, e)
        for d in (-1, 1): arm(d, 18, 45, 17 if k == 11 else 20, 30 if k == 11 else 36)
        return c.finish()
    if k == 13:                                                # 엎드려 발을 까딱까딱
        for d in (0, 1): c.shape(skin, L(6, (x-20, 72), (x-26+d*5, 58))); c.shape(shoe, R(x-31+d*5, 52, 9, 7, 2.4))
        c.shape(cast.LOOK[who][1] if who == 'bunny' else 'fbf3e2', R(x-24, 63, 38, 16, 7)); m = c.shape('dd6a66' if who == 'bunny' else '4c5f92', R(x-26, 63, 21, 16, 7))
        if who == 'lion': [c.fill(c.mask(R(x-3+q*6, 64, 2.8, 14)), 'd9584e') for q in range(3)]
        head(c, x+12, 52 if who == 'lion' else 57, 0, cast.LAUGH); [cast.hand(c, x+q, S-4, skin) for q in (2, 24)]; return c.finish()
    if k == 8:
        c.shape('fbf3e2' if who == 'lion' else sleeve, L(6.6, (x-11, 62), (x-15, 70))); c.shape('d9584e' if who == 'lion' else sleeve, L(6.6, (x+11, 62), (x+15, 70))); cast.outfit(c, who, x, 58, 27, 21, 2); head(c, x, hy+12, 2, cast.BASE)
        if who == 'bunny': c.shape(cast.WHITE, E(x, 75, 5, 4.6))
        else: c.shape(skin, L(2.6, (x+4, 75), (x+17, 78))); c.shape(cast.MANE, E(x+19, 77, 4, 3.6))
        return c.finish()
    cast.outfit(c, who, x, 58, 26, 18, 0)
    for d in (-1, 1): c.shape(skin if who == 'bunny' else '4c5f92', L(7, (x+d*7, 74), (x+d*11, 76))); c.shape(shoe, E(x+d*13, 76.4, 5.6, 4.6)); c.pen([(x+d*13-2, 77.6), (x+d*13+2, 77.6)], 'c9a28a', 1)
    if k in (0, 3, 5, 6, 7): [arm(d, 15, 67, 8 if k in (6,) else 13, 71 if k != 5 else 56) for d in (-1, 1)]
    head(c, x+(2 if k == 3 else 0), hy+11+(2 if k == 3 else 0), 0, e)
    if k == 1: [arm(d, 18, 60, 24, 53) for d in (-1, 1)]
    if k in (2, 14): [arm(d, 14, 68, 7, 66) for d in (-1, 1)]; c.shape('fbf6ea' if k == 2 else '9fcbe0', P((x-8, 62), (x+8, 62), (x+5, 70), (x-5, 70))); c.fill(c.mask(E(x, 62, 7, 2.2)), 'f0b06a' if k == 2 else 'b98350'); c.arc(x, 62, 8, 2.4, 0, 360, w=1)
    if k == 4: c.shape('6f9fc0', P((x-15, 60), (x, 63), (x+15, 60), (x+15, 74), (x, 77), (x-15, 74))); c.pen([(x, 63), (x, 77)]); [cast.hand(c, x+d*14, 69, skin, -d) for d in (-1, 1)]; cast.star(c, x+7, 68, 3, 'ffe28a')
    if k in (9, 10): [arm(d, 14, 66, 9, 72-(3 if (d > 0) == (k == 9) else 0)) for d in (-1, 1)]
    return c.finish()
DR_ = cast.DR

def nest():
    """home.png(방과 물건)와 lounge.png(집 자세, 15칸×2줄), 자리표 game/nestcells.gd"""
    D = cast.HD; out = os.path.join(art.ROOT, 'toon'); keep = cast.INK; cast.INK = (80, 58, 62); parts = list(things().items()); parts.append(('myhouse', myhouse(round(262*art.Q), round(300*art.Q))))
    for k in range(4): c = wallpaper(k); c.wobble(k+150, .8); parts.append((f'wall{k}', c.image(False))); c = flooring(k); c.wobble(k+160, .8); parts.append((f'floor{k}', c.image(False)))
    parts.sort(key=lambda p: -p[1].height); SW = 2048; x = y = row = 0; at = {}
    for n, im in parts:
        if x+im.width+2 > SW: x, y, row = 0, y+row+2, 0
        at[n] = (x, y, im.width, im.height, im); x += im.width+2; row = max(row, im.height)
    sheet = Image.new('RGBA', (SW, y+row)); [sheet.paste(im, (x, y)) for x, y, w, h, im in at.values()]; sheet.save(os.path.join(out, 'home.png'))
    with open(os.path.join(art.ROOT, 'nestcells.gd'), 'w', encoding='utf8', newline='\n') as f: f.write('# tools/scene.py가 만든다. 직접 고치지 않는다.\nconst AT={\n'+''.join(f'"{n}":[{v[0]},{v[1]},{v[2]},{v[3]}],\n' for n, v in sorted(at.items()))+'}\n')
    cast.INK = (52, 34, 42); s = Image.new('RGBA', (cast.CW*D*15, cast.CH*D*2))
    for i, who in enumerate(('lion', 'bunny')):
        for k in range(15): s.paste(Image.fromarray(cast.settle(lounge(who, k))), (k*cast.CW*D, i*cast.CH*D))
    s.save(os.path.join(out, 'lounge.png')); cast.INK = keep; print('home', sheet.size, len(at))

# ------------------------------------------------ 3.1 골목식당: 주방, 홀, 설거지하는 상어. python tools/scene.py diner
def curve(pts, n=6, closed=False):
    """점들을 지나는 매끈한 선"""
    q = [pts[-1]]+list(pts)+[pts[0], pts[1]] if closed else [pts[0]]+list(pts)+[pts[-1]]; o = []
    for i in range(1, len(q)-2):
        a, b, c, d = q[i-1:i+3]
        for k in range(n): t = k/n; o.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0, 1)))
    return o if closed else o+[q[-2]]

SHARK = (178, 206, 20, 68)                                      # 칸 폭, 높이, 그림 좌표의 왼쪽 위
def shark(arm=(0, 0), head=0, jaw=0, tail=0, eye='base', bob=0):
    """소유자가 준 손그림 그대로: 위를 보고 선 흰 상어, 톱니 이빨, 속눈썹 눈, 줄무늬 지느러미, 배의 반달 셋, 파란 수세미와 노란 스펀지.
    접시와 막대는 게임이 코끝에 따로 그린다. 돌려주는 값은 (그림, 코끝, 왼손, 오른손)"""
    w, h, ox, oy = SHARK; c = Cel(w, h); c.lw = max(1, round(c.s*1.45)); INK = cast.INK      # 사인펜처럼 굵은 선
    def turn(p, o, a): a = math.radians(a); x, y = p[0]-o[0], p[1]-o[1]; return (o[0]+x*math.cos(a)-y*math.sin(a), o[1]+x*math.sin(a)+y*math.cos(a))
    def H(p):                                                  # 목 위쪽은 높이에 따라 조금씩 더 기운다
        k = min(1, max(0, (152-p[1])/62)); q = turn(p, (100, 152), head*k); return (q[0]-ox, q[1]-oy+bob*(.4+.6*k))
    def T(p): k = max(0, (p[1]-190)/70); q = (p[0]+tail*k*k, p[1]); return (q[0]-ox, q[1]-oy)
    def A(p, s, k=1.): q = turn(p, (84, 162) if s == 0 else (131, 151), arm[s]*k); return (q[0]-ox, q[1]-oy+bob*.4)
    corner = (72, 110); J = lambda p: H(turn(p, corner, jaw))
    snout, chin = H((77.5, 81)), J((56, 95)); cm = H(corner)
    back = curve([snout, H((92, 95)), H((110, 114)), H((132, 139))], 5); right = curve([A((133, 139), 1, .2), A((151, 138.6), 1), A((171, 137.5), 1)], 5)+curve([A((171, 141.5), 1), A((155, 156), 1), A((135.6, 165), 1, .25)], 5)
    flank = curve([(135.6-ox, 165-oy), T((132, 186)), T((125, 205)), T((118, 222))], 5); fin = curve([T((118, 222)), T((128, 232)), T((141, 242.5))], 4)+curve([T((141, 242.5)), T((130, 248)), T((121, 260.5))], 4)+curve([T((121, 260.5)), T((111, 247)), T((105, 232)), T((105.6, 217.5))], 5)
    belly = curve([T((105.6, 217.5)), T((97.5, 196)), T((89, 180)), (84-ox, 173-oy)], 5); left = curve([A((84, 173), 0, .2), A((65, 165), 0), A((50, 155), 0)], 5)+curve([A((49, 151), 0), A((60, 150.8), 0), A((77.5, 151), 0, .25)], 5)
    throat = curve([(77.5-ox, 151-oy+bob*.4), H((70, 135)), H((62.5, 113)), chin], 5)
    # 등지느러미는 몸 뒤에서 나온다
    f = [H((108, 112)), H((133, 109)), H((124, 132))]; m = c.shape('fdfaf2', P(*f)); mid = lambda a, b, t: (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t)
    for t0, t1 in ((.2, .36), (.52, .68), (.84, 1.)): c.fill(m & c.mask(P(mid(f[0], f[1], t0), mid(f[0], f[1], t1), mid(f[0], f[2], t1), mid(f[0], f[2], t0))), INK)
    # 입 안
    c.shape('8e3341', P(cm, snout, chin))
    c.shape('fdfaf2', P(snout, *back, *right, *flank, *fin, *belly, *left, *throat, chin, cm))
    # 톱니 이빨: 위턱과 아래턱의 안쪽을 따라 지그재그
    for a, b, n, out in ((snout, cm, 5, -1), (chin, cm, 4, 1)):
        dx, dy = b[0]-a[0], b[1]-a[1]; l = math.hypot(dx, dy); nx, ny = -dy/l*out, dx/l*out
        teeth = [(P((a[0]+dx*i/n*.94, a[1]+dy*i/n*.94), (a[0]+dx*(i+1)/n*.94, a[1]+dy*(i+1)/n*.94), (a[0]+dx*(i+.5)/n*.94-nx*4.6, a[1]+dy*(i+.5)/n*.94-ny*4.6))) for i in range(n)]
        c.shape('ffffff', *teeth)
    c.pen([snout, cm], w=1.9); c.pen([chin, cm], w=1.9); q = H((72.6, 115)); c.pen([cm, q], w=2)
    n = H((81, 96)); c.fill(c.mask(E(n[0], n[1], 1.25, 1.3)), INK)
    x, y = H((90, 115.6))
    if eye in ('base', 'wink'):
        m = c.shape('ffffff', E(x, y, 6.3, 6.8)); c.fill(m & c.mask(L(4.2, (x-6, y+4), (x+5, y-4))), INK)
    if eye == 'blink': c.arc(x, y-1, 6, 4, 15, 165, w=1.8)
    if eye == 'happy': c.arc(x, y+3, 6, 6.4, 200, 340, w=1.9)
    if eye == 'shock': c.shape('ffffff', E(x, y-1, 7.6, 8.4)); c.fill(c.mask(E(x-.6, y-1, 1.7, 1.9)), INK)
    if eye == 'love': [c.fill(c.mask(E(x-2.6, y-1.6, 3.2, 3), E(x+2.6, y-1.6, 3.2, 3), P((x-5.6, y-.4), (x+5.6, y-.4), (x, y+6))), 'e8576f')]
    for a, b in ((-3.2, -4.6), (0, -.8)): c.pen([(x+6.2, y+a), (x+11, y+b)], w=2)
    for gx, gy, gw in ((109, 169.5, 6.4), (113.6, 181.5, 8), (115.6, 194.5, 6.4)):
        gx, gy = T((gx, gy)); c.fill(c.mask(P(*curve([(gx-gw, gy-1), (gx, gy+.4), (gx+gw*.8, gy-6)], 5), *curve([(gx+gw*.95, gy-1), (gx+gw*.3, gy+4.6), (gx-gw*.5, gy+4)], 5))), INK)
    # 왼손의 파란 수세미, 오른손의 노란 스펀지
    a = A((43.4, 149), 0); b = [turn((a[0]+u, a[1]+v), a, arm[0]) for u, v in ((-.6, -8), (-1, 7.6))]
    c.shape('45a5dc', E(*b[0], 7.2, 6.4)); c.shape('45a5dc', E(*b[1], 7.4, 6.8)); [c.pen([(q[0]-3+k*3, q[1]-2), (q[0]-1.6+k*3, q[1]+1.6)], '8ccbef', 1) for q in b for k in (0, 1)]; c.shape('6b4bd0', E(a[0], a[1], 3.1, 5.6))
    d = A((177.4, 134), 1); m = c.shape('efb24a', E(d[0], d[1], 7, 10)); [c.fill(m & c.mask(E(d[0]+u, d[1]+v, 1.1, 1.2)), 'cf8f2e') for u, v in ((-2, -5), (2.4, -2), (-1.6, 2), (2, 6))]
    c.finish(); return Image.fromarray(cast.settle(c.a)), snout, a, d

def shark_frames():
    f = []
    for i in range(16):                                        # 쓱쓱 싹싹: 두 손이 엇갈려 문지른다
        q = i*math.tau/16; f.append(shark((-9*math.sin(q*2)-2, 8*math.sin(q*2+1.2)), 1.8*math.sin(q), 2*math.sin(q*2), 5*math.sin(q-.6), 'blink' if i in (11, 12) else 'base', -1.2*abs(math.sin(q*2))))
    for i in range(6): q = i*math.tau/6; f.append(shark((10+8*math.sin(q), -10+8*math.sin(q)), -2+2*math.sin(q), (-14, -4, 8, 12, 4, -8)[i], 6*math.sin(q), 'happy', -2*abs(math.sin(q))))       # 깔깔
    for i in range(4): q = i*math.tau/4; f.append(shark((13+6*math.sin(q), -24+9*math.sin(q)), 5*math.sin(q), 9, 9*math.sin(q+1), 'shock'))                                              # 접시가 기우뚱
    for i in range(4): q = i*math.tau/4; f.append(shark((4, -30+12*math.sin(q)), -2, 4+3*math.sin(q), 5*math.sin(q), 'love' if i > 1 else 'happy', -1.5*abs(math.sin(q))))                    # 인사
    f.append(shark((2, -2), 0, 0, 0, 'base')); f.append(shark((2, -2), 0, 0, 0, 'blink')); return f

def dish(kind=0):
    """그림의 접시: 위가 평평하고 아래가 둥근 접시. 1은 덜 닦인 것"""
    c = Cel(58, 16); m = c.shape('fdfaf2', P((3, 4), (55, 4), *curve([(55, 4), (43, 10.5), (29, 13), (15, 10.5), (3, 4)], 5))); c.pen([(5, 5.6), (53, 5.6)], 'c9d3da', 1)
    if kind: [c.fill(m & c.mask(E(x, 4.8, a, 2.2)), q) for x, a, q in ((16, 7, 'd9694a'), (35, 9, 'e9a24c'), (47, 3, '86a862'))]; c.fill(m & c.mask(L(2.2, (22, 4), (23, 9))), 'd9694a')
    return c.image()
def stem(): c = Cel(12, 40); m = c.shape('fdfaf2', P((4, 2), *curve([(6, 2), (9.4, 12), (8.6, 27), (5, 38)], 6), (3.6, 38))); return c.image()
def foam(k):
    c = Cel(96, 34); rng = np.random.default_rng(k+5); pts = [(12+i*8+rng.uniform(-2, 2), 24-7*math.sin(math.pi*(i+.5)/10)-rng.uniform(0, 4), rng.uniform(6, 9.6)) for i in range(10)]
    m = c.shape('f4fbff', *[E(x, y, r, r*.94) for x, y, r in pts], R(10, 22, 76, 9, 4)); [c.arc(x-1, y-1, r*.62, r*.6, 190, 285, 'b9dcec', 1.1) for x, y, r in pts]; [c.fill(m & c.mask(E(x+r*.2, y+r*.45, r*.5, r*.3)), 'dceff8') for x, y, r in pts]; return c.image()
def sinkbox():
    c = Cel(112, 112); m = c.shape('c9d2d4', R(4, 14, 104, 14, 3)); c.shape('8b979b', R(12, 17, 88, 8, 2)); m = c.shape('b9c4c6', R(9, 28, 94, 78, 2)); [c.pen([(q, 34), (q, 100)], '9ba7aa') for q in (40, 72)]; c.pen([(12, 33), (100, 33)], 'e4ebec', 1.6)
    for q in (26, 88): c.pen([(q-5, 48), (q+5, 48)], '7b878a', 2.4)
    c.shape('d9584e', R(48, 42, 18, 22, 2)); c.shape('fbf6ea', R(50, 47, 14, 8, 1)); c.wobble(71, .7); return c.image()
def faucet(): c = Cel(48, 48); c.shape('c3ccd0', L(5, (38, 46), (38, 14), (34, 8), (22, 7), (15, 11), (15, 20))); c.shape('d9584e', E(43, 26, 3.4, 3.4)); return c.image()
def dolly():
    c = Cel(86, 74); c.shape('c39a68', R(4, 6, 78, 9, 2)); [c.shape('9a7350', R(q, 15, 6, 48)) for q in (9, 71)]; c.shape('b58a5a', R(9, 44, 68, 6, 1)); c.shape('7fa3bf', R(20, 30, 22, 14, 3)); c.shape('e8a79c', R(46, 26, 18, 18, 3)); [c.shape('6f6a72', E(q, 67, 5, 5)) for q in (12, 74)]; c.wobble(72, .6); return c.image()
def dtable():
    c = Cel(176, 66); [c.shape('8a6248', R(q, 26, 8, 36, 2)) for q in (18, 150)]; [c.shape('7b5540', R(q, 24, 7, 26, 2)) for q in (44, 126)]; m = c.shape('c98f5c', E(88, 20, 84, 17)); c.fill(m & c.mask(E(86, 17.5, 78, 13)), 'd9a36c'); [c.arc(86, 18, a, a*.16, 200, 330, 'c08850') for a in (30, 52, 70)]; c.wobble(73, .5); return c.image()
def dstool(): c = Cel(44, 34); [c.shape('9a9a98', L(3.4, (22+d*8, 10), (22+d*13, 31))) for d in (-1, 1)]; c.shape('d9584e', E(22, 9, 18, 7)); c.arc(20, 8, 12, 3.4, 190, 300, 'f0938a', 1.6); return c.image()
def meal(k):
    """0 갓 나온 백반, 1 먹는 중, 2 빈 그릇"""
    c = Cel(128, 40); m = c.shape('b5794c', R(4, 14, 120, 22, 9)); c.fill(m & c.mask(R(8, 17, 112, 15, 7)), 'c98d5c')
    def bowl(x, y, r, col, food=None):
        c.shape(col, P((x-r, y), (x+r, y), *curve([(x+r, y), (x+r*.6, y+r*.62), (x-r*.6, y+r*.62), (x-r, y)], 4))); c.shape(col, E(x, y, r, r*.34)); c.fill(c.mask(E(x, y, r*.8, r*.24)), food or 'e9e3d6')
    for i, x in enumerate((24, 104)):
        bowl(x, 21, 11, 'fbf6ea')
        if k < 2: c.shape('ffffff', E(x, 17.5-(2 if k == 0 else 0), 9, 6-(2 if k else 0))); c.arc(x-1, 16, 5, 2.6, 200, 300, 'ddd6c8', 1)
    bowl(48, 24, 10, '8a6a58', 'cf6a44' if k < 2 else None); [c.fill(c.mask(R(44+i*4, 22.6, 3, 2, .5)), 'fff6e2') for i in range(3)] if k < 2 else None; bowl(80, 24, 10, '8a6a58', 'd98a4c' if k < 2 else None); [c.fill(c.mask(E(77+i*5, 23.6, 1.6, 1)), '6f9a55') for i in range(2)] if k < 2 else None
    c.shape('fbf6ea', E(64, 13.5, 13, 5)); [c.shape('f3c94f', R(55+i*6, 8.6, 5.4, 6, 2)) for i in range((3, 1, 0)[k])]
    return c.image()
def kitchen():
    c = Cel(420, 310); m = c.mask(R(0, 0, 420, 176)); c.fill(m, 'e9f0e2'); c.wash(m, 61, 46, 4)
    [c.pen([(x, 0), (x, 118)], 'd2dfd0') for x in range(14, 420, 28)]; [c.pen([(0, y), (420, y)], 'd2dfd0') for y in range(20, 118, 22)]; [c.fill(c.mask(R(14+x*28, 64+(x % 2)*0, 28, 22)), 'bfe0d4') for x in range(0, 15, 2)]
    f = c.mask(R(0, 176, 420, 134)); c.fill(f, 'd9c3a4'); [c.fill(c.mask(R(x*42+(21 if y % 2 else 0)-21, 176+y*27, 42, 27)), 'e6d4b6') for y in range(5) for x in range(y % 2, 12, 2)]; c.fill(c.mask(R(0, 176, 420, 5)), 'b99c7c')
    # 벽에 붙은 조리대
    c.shape('c6d0d1', R(-6, 116, 432, 11, 2)); c.shape('dfe6e4', R(-6, 127, 432, 50)); [c.shape('eef2ec', R(8+i*70, 133, 60, 40, 3)) for i in range(6)]; [c.pen([(30+i*70, 139), (46+i*70, 139)], '8b979b', 2.4) for i in range(6)]
    # 환풍기와 냄비
    c.shape('b3bfc2', P((14, 0), (112, 0), (124, 34), (2, 34))); c.shape('93a0a4', R(2, 34, 122, 7, 2)); [c.pen([(24+i*14, 8), (20+i*15, 28)], '9aa7ab') for i in range(6)]
    c.shape('5f585a', R(14, 109, 96, 8, 2)); [c.shape('f59a4a', E(38+i*48+d, 107, 3, 4), line=False) for i in range(2) for d in (-9, 0, 9)]
    c.shape('8a6a58', R(20, 84, 38, 22, 6)); c.shape('6f5246', E(39, 84, 20, 5)); c.fill(c.mask(E(39, 84, 16, 3.4)), 'd9573f'); c.shape('c9b04c', R(68, 78, 40, 28, 5)); c.shape('d9c468', E(88, 78, 21, 5)); c.shape('8b7430', E(88, 73, 4, 3)); c.pen([(62, 88), (68, 88)], w=3)
    # 접시 선반 두 단
    [c.shape(WOOD, R(284, y, 128, 6, 1)) for y in (46, 92)]; [c.shape('8a6248', R(x, y, 4, 9)) for x in (292, 400) for y in (52, 98)]
    c.shape('fbf6ea', R(150, 8, 96, 26, 3)); text(c, 198, 13, '그릇은 반짝반짝', 'b8443a', 15)
    c.shape('e8877a', L(7, (262, 14), (260, 34), (266, 44))); c.shape('e8877a', L(7, (274, 14), (276, 36), (270, 46))); c.pen([(256, 12), (280, 12)], '8b979b', 2.4)
    c.wobble(63, .8); return c.image(False)
def hall():
    c = Cel(420, 310); m = c.mask(R(0, 0, 420, 176)); c.fill(m, 'f5e3bd'); c.wash(m, 64, 50, 4); c.fill(c.mask(R(0, 118, 420, 58)), 'b98a5e'); [c.pen([(x, 121), (x, 175)], '9c7048') for x in range(10, 420, 22)]; c.shape('a3774e', R(-4, 112, 428, 7, 1)); c.shape('8f6844', R(-4, 168, 428, 8, 1))
    f = c.mask(R(0, 176, 420, 134)); c.fill(f, 'cfc0a6'); [c.fill(c.mask(R(x*60+(30 if y % 2 else 0)-30, 176+y*34, 60, 34)), 'd9ccb4') for y in range(4) for x in range(y % 2, 9, 2)]; c.fill(c.mask(R(0, 176, 420, 5)), 'b09c80')
    for i, (n, q) in enumerate((('백반', 'b8443a'), ('제육', 'b8443a'), ('순두부', 'b8443a'), ('돈까스', '3f6f9a'))): c.shape('fffaf0', R(178+i*36, 14, 28, 72, 1)); text(c, 192+i*36, 18 if len(n) > 2 else 26, n, q, 19, 20); c.fill(c.mask(E(192+i*36, 13, 2, 2)), 'd9584e')
    # 주방으로 이어지는 문과 천
    c.shape('8a6248', R(348, 60, 64, 116, 2)); c.fill(c.mask(R(354, 66, 52, 110)), 'f3e2b4'); [c.shape('4f86a8', R(353+i*18, 64, 17, 44, 1)) for i in range(3)]; text(c, 380, 74, '주방', 'fffaf0', 17)
    c.shape('fffaf0', E(26, 40, 15, 15)); c.pen([(26, 40), (26, 30)], w=1.8); c.pen([(26, 40), (33, 43)], w=1.8); c.shape('d9584e', E(26, 40, 1.8, 1.8), line=False)
    c.wobble(65, .8); return c.image(False)
def diner():
    keep = cast.INK; cast.INK = (52, 34, 42); f = shark_frames(); w, h, ox, oy = SHARK; k = f[0][0].width/w; N = 8
    sheet = Image.new('RGBA', (f[0][0].width*N, f[0][0].height*4)); [sheet.paste(q[0], (i % N*q[0].width, i//N*q[0].height)) for i, q in enumerate(f)]; sheet.save(os.path.join(art.ROOT, 'toon', 'shark.png')); cast.INK = (80, 58, 62)
    parts = [('kitchen', kitchen()), ('hall', hall()), ('dish', dish()), ('dish_', dish(1)), ('stem', stem()), ('foam0', foam(0)), ('foam1', foam(1)), ('sink', sinkbox()), ('faucet', faucet()), ('dolly', dolly()), ('table', dtable()), ('stool', dstool())]+[(f'meal{i}', meal(i)) for i in range(3)]
    parts.sort(key=lambda p: -p[1].height); x = y = row = 0; at = {}; SW = 1684
    for n, im in parts:
        if x+im.width > SW: x, y, row = 0, y+row+2, 0
        at[n] = (x, y, im.width, im.height, im); x += im.width+2; row = max(row, im.height)
    out = Image.new('RGBA', (SW, y+row)); [out.paste(v[4], v[:2]) for v in at.values()]; out.save(os.path.join(art.ROOT, 'toon', 'diner.png')); cast.INK = keep
    with open(os.path.join(art.ROOT, 'dinercells.gd'), 'w', encoding='utf8', newline='\n') as g:
        g.write('# tools/scene.py diner가 만든다. 직접 고치지 않는다. FOOT은 상어 칸 안의 꼬리 끝, NOSE와 HANDS는 장마다의 코끝과 두 손.\nconst AT={\n'+''.join(f'"{n}":[{v[0]},{v[1]},{v[2]},{v[3]}],\n' for n, v in sorted(at.items()))+'}\n')
        g.write(f'const COLS={N}\nconst SIZE=[{w},{h}]\nconst FOOT=Vector2({121-ox},{261-oy})\nconst NOSE={[[round(q[1][0], 1), round(q[1][1], 1)] for q in f]}\nconst HANDS={[[round(v, 1) for v in (*q[2], *q[3])] for q in f]}\n')
    print('diner', out.size, 'shark', sheet.size, len(f), k)


def meals():
    """음식 클로즈업만 다시 굽기: python tools/scene.py food"""
    D = cast.HD
    for f, seed, name in ((food, 80, 'food'), (food2, 110, 'food2')):
        sheet = Image.new('RGB', (FW*6*D, H*D))
        for k in range(6): c = f(k); c.wobble(k+seed, .8); sheet.paste(c.image(False).convert('RGB'), (k*FW*D, 0))
        sheet.save(os.path.join(art.ROOT, 'toon', name+'.png'))
def near():
    """카메라 앞을 스치는 흐린 가지. 회색으로 굽고 weather.gd가 계절 색을 곱한다: python tools/scene.py near"""
    c = Cel(240, 120); rng = np.random.default_rng(12); c.pen([(-6, 6), (60, 22), (130, 26), (206, 50)], '8a8078', 5); c.pen([(60, 22), (96, 58), (120, 84)], '8a8078', 3.4)
    for i in range(150):
        q = rng.random(); x, y = ((q*210, 6+q*44) if i % 3 else (60+q*62, 22+q*64)); a = rng.random()*6.28; r = 9+rng.random()*7; x += rng.normal()*9; y += rng.normal()*9+4; g = ('f4f4f4', 'dcdcdc', 'c4c4c4')[i % 3]
        c.fill(c.mask(P((x-r*math.cos(a), y-r*math.sin(a)), (x-r*.5*math.sin(a), y+r*.5*math.cos(a)), (x+r*math.cos(a), y+r*math.sin(a)), (x+r*.5*math.sin(a), y-r*.5*math.cos(a))), E(x, y, r*.62, r*.5)), g)
    im = c.image(False).convert('RGBa').resize((480, 240), Image.LANCZOS); big = Image.new('RGBa', (520, 280)); big.paste(im, (0, 0)); big.filter(ImageFilter.GaussianBlur(4)).convert('RGBA').save(os.path.join(art.ROOT, 'toon', 'near.png'))
def sky():
    """구름 여섯과 달을 흰 바탕 세 단계로 굽는다. 색은 ink.gd heaven()이 시간에 맞춰 곱한다: python tools/scene.py sky"""
    k = 2; im = np.zeros((480*k, 1024*k, 4), np.float32); yy, xx = np.mgrid[0:480*k, 0:1024*k]/k; rng = np.random.default_rng(31)
    def puff(x0, y0, w, h, n, seed):
        """아래는 평평하고 위는 몽글몽글한 뭉게구름. 빛은 왼쪽 위"""
        r = np.random.default_rng(seed); base = y0+h*.86; blobs = []
        for i in range(n):
            u = (i+.5)/n; peak = math.sin(math.pi*u)**.75; rad = h*(.13+.2*peak*(.7+.6*r.random())); blobs.append((x0+w*(.09+.82*u), base-rad*.62-h*.36*peak*r.random(), rad))
        for i in range(n//2): u = .25+.5*r.random(); blobs.append((x0+w*u, base-h*(.34+.3*r.random()*math.sin(math.pi*u)), h*(.16+.1*r.random())))
        body = np.zeros(im.shape[:2], bool); lit = body.copy(); core = body.copy()
        for x, y, q in blobs:
            body |= ((xx-x)**2+(yy-y)**2 < q*q) & (yy < base); lit |= ((xx-x+q*.2)**2+(yy-y+q*.24)**2 < (q*.84)**2) & (yy < base-h*.08); core |= ((xx-x+q*.34)**2+(yy-y+q*.42)**2 < (q*.5)**2)
        for m, v in ((body, (206, 214, 236)), (body & lit, (238, 241, 250)), (body & core, (255, 255, 255))): im[m] = (*v, 255)
    puff(6, 6, 408, 190, 9, 3); puff(436, 6, 348, 190, 7, 8); puff(806, 6, 212, 140, 5, 5)
    def streak(x0, y0, w, h, n, seed):
        """노을에 어울리는 얇은 붓 자국 구름"""
        r = np.random.default_rng(seed)
        for i in range(n):
            cx = x0+w*(.2+.6*r.random()); cy = y0+h*(.12+.76*(i+.5)/n); a = w*(.16+.24*r.random()); b = h*(.035+.05*r.random()); a = min(a, cx-x0-3, x0+w-cx-3)
            d = ((xx-cx)/a)**2+((yy-cy-4*np.sin((xx-cx)/a*2.4+i))/(b*(1.15-.5*(xx-cx)/a)))**2; im[d < 1] = (236, 236, 246, 235); im[d < .42] = (255, 255, 255, 255)
    streak(4, 212, 392, 136, 9, 2); streak(414, 212, 392, 96, 6, 4); streak(4, 362, 472, 106, 7, 6)
    d = np.hypot(xx-912, yy-400); im[d < 66] = (255, 246, 214, 255); [im.__setitem__((np.hypot(xx-912-a, yy-400-b) < q) & (d < 66), (240, 224, 184, 255)) for a, b, q in ((-22, -16, 15), (20, 8, 20), (-14, 28, 10), (26, -30, 8), (-36, 10, 6))]; im[(np.hypot(xx-912-30, yy-400+10) > 74) & (d < 66)] = (255, 252, 232, 255)
    a = im[..., 3:]/255; im[..., :3] *= a; out = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8), 'RGBa').resize((1024, 480), Image.LANCZOS).convert('RGBA'); out.save(os.path.join(art.ROOT, 'toon', 'sky.png'))
def main():
    out = os.path.join(art.ROOT, 'toon'); D = cast.HD; rooms = Image.new('RGB', (W*D, H*8*D))
    for i, f in enumerate((subway, bungeo, snack, store, paper, park, hill, tracks)): c = f(); c.wobble(i+70, 1); rooms.paste(c.image(False).convert('RGB'), (0, i*H*D))
    rooms.save(os.path.join(out, 'rooms.png')); r2 = Image.new('RGB', (W*D, H*8*D))
    for i, f in enumerate((line7, pearshop, mandushop, inkroom, rosestreet, stream, tunnel, lambda: line7(False))): c = f(); c.wobble(i+90, 1); r2.paste(c.image(False).convert('RGB'), (0, i*H*D))
    r2.save(os.path.join(out, 'rooms2.png')); print('rooms', rooms.size); meals(); near(); sky(); nest()
if __name__ == '__main__': {'nest': nest, 'diner': diner, 'food': meals, 'near': near, 'sky': sky}.get(''.join(sys.argv[1:2]), main)()
