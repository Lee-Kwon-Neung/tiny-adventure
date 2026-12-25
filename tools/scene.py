#!/usr/bin/env python3
"""1.2 만화 장면 그리기: python tools/scene.py  (Pillow, numpy 필요)
대화 컷인 뒤에 깔리는 가게 안 다섯 곳(rooms.png, 한 장 480×124)과 음식 클로즈업(food.png, 한 칸 168×124)을 그린다."""
from PIL import Image
import numpy as np, os, math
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
def steam(c, xs, y): [c.pen([(x, y), (x+5, y-7), (x-1, y-14), (x+4, y-21)], 'fffaf0', 3) for x in xs]
def food(k):
    c = Cel(FW, H); m = c.mask(R(0, 0, FW, H)); c.fill(m, ('f3c97e', 'e9a08c', 'a9cfd3', 'd3bfe0', 'c3d8a0', 'f3b98c')[k])
    for i in range(18): a = i*math.tau/18; c.fill(m & c.mask(P((84, 64), (84+190*math.cos(a), 64+190*math.sin(a)), (84+190*math.cos(a+.17), 64+190*math.sin(a+.17)))), ('f8daa0', 'f2b9a6', 'c3dfe2', 'e3d3ec', 'd8e6bc', 'f8d0a8')[k])
    cast.INK = (62, 40, 48)
    if k == 0:                                                 # 반으로 가른 붕어빵
        for d, x in ((-1, 50), (1, 118)):
            c.shape('d99242', E(x+d*6, 66, 36, 27), *([P((x+d*30, 66), (x+d*50, 44), (x+d*52, 88))] if d > 0 else [])); c.fill(c.mask(E(x+d*8, 58, 25, 12)), 'efb862'); c.arc(x+d*14, 66, 12, 17, -80 if d > 0 else 100, 80 if d > 0 else 260, 'a8622e', 1.6)
            c.shape('f7e3b8', E(x-d*24, 68, 9, 25)); c.shape('6f3430', E(x-d*24, 70, 6.4, 18)); [c.fill(c.mask(E(x-d*24+a, 70+b, 1.8, 2.2)), '9a5548') for a, b in ((-2, -9), (2, -3), (-2, 5), (1, 11))]
        c.fill(c.mask(E(18, 58, 2.6, 2.8)), cast.INK); steam(c, (66, 82, 98), 36); c.shape('6f3430', E(84, 104, 5, 4))
    if k == 1:                                                 # 떡볶이와 김밥
        plate(c, 66, 78, 58, 32); c.shape('cf4a36', E(66, 76, 48, 24)); rng = np.random.default_rng(3)
        for x, y, r in ((38, 72, 0), (58, 66, 1), (82, 70, 0), (50, 84, 1), (74, 86, 0), (94, 80, 1)): q = 9 if r else -7; c.shape('ea7350', L(10, (x-9, y-q*.4), (x+9, y+q*.4))); c.pen([(x-7, y-q*.3-3), (x+3, y+q*.2-3)], 'f7b79a', 2)
        c.shape('fbf6ea', E(66, 74, 11, 8)); c.shape('f0b63f', E(66, 74, 5.4, 4.4)); [c.fill(c.mask(R(x, y, 5, 2)), '7fa35f') for x, y in ((44, 78), (84, 62), (70, 92), (30, 80))]; steam(c, (48, 70, 90), 42)
        for x, y in ((136, 92), (150, 72), (132, 58)): c.shape('4a5248', E(x, y, 15, 13)); c.shape('fbf6ea', E(x, y, 11.6, 9.8)); [c.fill(c.mask(E(x+a, y+b, 2.6, 2.4)), q) for a, b, q in ((-4, -2, 'e8974a'), (3, -3, '7fa35f'), (0, 3, 'f0c04f'), (5, 3, 'd9584e'))]
    if k == 2:                                                 # 삼각김밥, 컵라면, 바나나우유
        c.shape('fbf6ea', P((14, 100), (44, 42), (50, 42), (78, 100))); c.shape('4a5248', R(30, 76, 33, 25, 1)); c.fill(c.mask(E(46, 62, 6, 4)), 'e8974a'); c.pen([(24, 92), (30, 80)], 'e4dccb', 1.6)
        c.shape('e4573f', P((86, 56), (130, 56), (122, 106), (94, 106))); c.shape('fbf6ea', E(108, 56, 23, 7)); c.shape('f0b06a', E(108, 56, 18, 5)); [c.arc(98+i*7, 56, 5, 2.4, 180, 360, 'fbe3a0', 1.6) for i in range(4)]; text(c, 108, 68, '컵라면', 'fbf6ea', 16); steam(c, (98, 114), 46); c.pen([(120, 54), (134, 26)], 'c79a5c', 2.4); c.pen([(124, 54), (140, 28)], 'c79a5c', 2.4)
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
        c.shape('e6c56a', E(76, 70, 50, 45)); c.fill(c.mask(E(56, 50, 17, 11)), 'f7e3a4'); rng = np.random.default_rng(4); [c.fill(c.mask(E(76+42*r*math.cos(a), 70+38*r*math.sin(a), 1.4, 1.2)), 'b8923f') for a, r in zip(rng.random(34)*6.28, rng.random(34)**.5)]; c.pen([(76, 27), (80, 10)], '7d5a3f', 4); c.shape('8fbf6a', P((80, 16), (98, 6), (112, 14), (96, 21)))
        c.shape('fffbe6', P((124, 116), (160, 104), (156, 72), (134, 62))); c.pen([(134, 62), (124, 116)], 'd9b84f', 4); [c.shape('5a4038', E(q, y, 2, 3.4)) for q, y in ((143, 86), (146, 96))]; [cast.drop(c, x, y, 2) for x, y in ((132, 40), (148, 48))]
    if k == 1:                                                 # 찜통 가득 왕만두
        c.shape('d9b27c', E(84, 82, 70, 34)); c.shape('ecd3a4', E(84, 76, 62, 28))
        for x, y in ((50, 70), (84, 60), (118, 70), (66, 86), (102, 86)): c.shape('fffaf0', E(x, y, 19, 14)); [c.arc(x+q, y-8, 6, 8, 60, 130, 'd8c9b0', 1.6) for q in (-7, 0, 7)]; c.fill(c.mask(E(x, y-10, 3.4, 2.4)), 'e6d8bf')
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

def main():
    out = os.path.join(art.ROOT, 'toon'); D = cast.HD; rooms = Image.new('RGB', (W*D, H*8*D))
    for i, f in enumerate((subway, bungeo, snack, store, paper, park, hill, tracks)): c = f(); c.wobble(i+70, 1); rooms.paste(c.image(False).convert('RGB'), (0, i*H*D))
    rooms.save(os.path.join(out, 'rooms.png')); foods = Image.new('RGB', (FW*6*D, H*D))
    for k in range(6): c = food(k); c.wobble(k+80, .8); foods.paste(c.image(False).convert('RGB'), (k*FW*D, 0))
    foods.save(os.path.join(out, 'food.png')); r2 = Image.new('RGB', (W*D, H*8*D)); f2 = Image.new('RGB', (FW*6*D, H*D))
    for i, f in enumerate((line7, pearshop, mandushop, inkroom, rosestreet, stream, tunnel, lambda: line7(False))): c = f(); c.wobble(i+90, 1); r2.paste(c.image(False).convert('RGB'), (0, i*H*D))
    for k in range(6): c = food2(k); c.wobble(k+110, .8); f2.paste(c.image(False).convert('RGB'), (k*FW*D, 0))
    r2.save(os.path.join(out, 'rooms2.png')); f2.save(os.path.join(out, 'food2.png')); print('rooms', rooms.size, 'food', foods.size)
if __name__ == '__main__': main()
