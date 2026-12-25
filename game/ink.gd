extends Node2D
const FONT=preload("res://fonts/Jua.ttf")
const SIGN=FONT
const K="30213f"
const W="fff2c7"
const M="345268"
var t=0.0
func c(s):
	return Color.from_string(s,Color.WHITE)
func line(x,y,u,v,col=K,w=3.0):
	draw_line(Vector2(x,y).round(),Vector2(u,v).round(),c(col),max(1,round(w)),true)
func path(a,col=K,w=3.0):
	var p=PackedVector2Array()
	for i in range(0,a.size(),2): p.append(Vector2(a[i],a[i+1]))
	draw_polyline(p,c(col),w,true)
func poly(a,col,w=0.0,ink=K):
	var p=PackedVector2Array()
	for i in range(0,a.size(),2): p.append(Vector2(a[i],a[i+1]))
	draw_colored_polygon(p,c(col))
	if w:
		p.append(p[0])
		draw_polyline(p,c(ink),w*.8,true)
func box(x,y,b,h,col,w=0.0,r=0,ink=K):
	var rect=Rect2(x,y,b,h)
	if r>0:
		var s=StyleBoxFlat.new()
		s.bg_color=c(col)
		s.set_corner_radius_all(r)
		s.set_border_width_all(int(w))
		s.border_color=c(ink)
		s.corner_detail=8
		draw_style_box(s,rect)
	else:
		draw_rect(rect,c(col))
		if w: draw_rect(rect,c(ink),false,w*.8)
func oval(x,y,rx,ry,col,w=0.0,ink=K):
	# 같은 그림판을 쓰는 사각형은 한 번에 묶여 그려져 다각형보다 훨씬 가볍다.
	if DISC and w==0.0:
		draw_texture_rect(DISC,Rect2(x-rx,y-ry,rx*2,ry*2),false,c(col))
		return
	var p=PackedVector2Array()
	for i in 32: p.append(Vector2(x+rx*cos(i*PI/16),y+ry*sin(i*PI/16)))
	draw_colored_polygon(p,c(col))
	if w:
		p.append(p[0])
		draw_polyline(p,c(ink),w,true)
func txt(x,y,s,size,col=K):
	var font=SIGN if size>=25 else FONT
	draw_string(font,Vector2(x-round(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c(col))
# 굵은 테두리를 두른 만화 글씨
func bold(x,y,s,size,col=W,edge=6,ink=K):
	var font_pos=Vector2(x-FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,y)
	draw_string_outline(FONT,font_pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,c(ink))
	draw_string(FONT,font_pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c(col))
# 그림판 조각을 높이에 맞춰 가운데에 찍는다.
func piece(id,x,y,h,shade=Color.WHITE,turn=1.0):
	var r=Cells.AT[id]
	var w=h*r[2]/r[3]*turn
	draw_texture_rect_region(ATLAS,Rect2(x-w/2,y-h/2,w,h),Rect2(r[0],r[1],r[2],r[3]),shade)
func fish(x,y):
	box(x-8,y-4,16,8,K)
	box(x-6,y-6,11,12,K)
	box(x-6,y-3,13,6,"f8993a")
	box(x-4,y-4,8,8,"ffbd5e")
	box(x-4,y-2,2,2,K)
	box(x+6,y-4,4,8,"de6437")
# Rounded key points keep the pen contours stable as the sprite moves.
func brush(a,fill="",width=2.5,ink=K):
	var pts=PackedVector2Array()
	var out=PackedVector2Array()
	for i in range(0,a.size(),2): pts.append(Vector2(a[i],a[i+1]))
	var n=pts.size()
	var ring=fill!=""
	for i in range(n if ring else n-1):
		var p=pts[i]
		var q=pts[(i+1)%n]
		var l=pts[i-1] if ring or i>0 else p
		var r=pts[(i+2)%n] if ring or i+2<n else q
		for j in 6: out.append(p.cubic_interpolate(q,l,r,j/6.0))
	if ring: draw_colored_polygon(out,c(fill))
	out.append(pts[0] if ring else pts[-1])
	if width: draw_polyline(out,c(ink),width,true)

const Pixel=preload("res://pixel.gd")
const Cells=preload("res://cells.gd")
const CAST=preload("res://toon/cast.png")
const ATLAS=preload("res://toon/atlas.png")
# 월드 1 단위를 화면 도트 6/7개로 고정해 원화 도트와 화면 도트를 1:1로 맞춘다.
const GRID=6.0/7.0
const CW=72.0
const CH=84.0
# 원화는 바닥 무늬보다 두 배 촘촘하다. tools/cast.py의 HD와 같다.
const HD=2.0
const FINE=GRID*HD
const BW=225.0
const BH=228.0
const ROOMS=preload("res://toon/rooms.png")
const FOOD=preload("res://toon/food.png")
const BUST=preload("res://toon/bust.png")
const CAST2=preload("res://toon/cast2.png")
const BUST2=preload("res://toon/bust2.png")
const ROOM=[ROOMS,preload("res://toon/rooms2.png")]
const MEAL=[FOOD,preload("res://toon/food2.png")]
static var FRAMES=[]
static var ACTORS=[]
static var DISC
static var HALO
var idle=0.0
var cold=false
var stride=0.0
var coast=0.0
var side=false
var mood=-1
var umbrella=false
# 몸 개그용 늘이기와 좌우 뒤집기
var sq=Vector2.ONE
var mirror=false

func make_cels():
	if ACTORS.size()>0: return
	DISC=Pixel.disc()
	HALO=Pixel.halo()
	for k in 2:
		ACTORS.append(CAST)
		var cells=[]
		for row in 3:
			for col in 10: cells.append([col*CW,(k*5+row)*CH,CW,CH])
		FRAMES.append(cells)

# 원화 한 도트가 화면 한 도트가 되는 크기로만 그린다. (x, y)는 바닥 중앙.
func cell(id,x,y):
	var r=Cells.AT[id]
	draw_texture_rect_region(ATLAS,Rect2(x-floor(r[2]*.5)/FINE,y-(r[3]-2)/FINE,r[2]/FINE,r[3]/FINE),Rect2(r[0],r[1],r[2],r[3]))

func sized(id,x,y,h):
	var best=0
	for v in Cells.HEIGHTS[id]:
		if best==0 or abs(v-h)<abs(best-h): best=v
	cell(id+"_%d"%best,x,y)

func halo(x,y,r,color):
	draw_texture_rect(HALO,Rect2(x-r,y-r,r*2,r*2),false,color)

func image_cell(tex,area,x,y,w,h,shade=Color.WHITE):
	draw_texture_rect_region(tex,Rect2(x-w/2,y-h,w,h),Rect2(area[0]*HD,area[1]*HD,area[2]*HD,area[3]*HD),shade)

# 걷기 0~7, 서기 8, 눈 감기 9가 앞·옆·뒤 세 줄, 그 아래 두 줄이 표정과 동작이다.
# 표정과 생활 동작 칸: 0 기본 1 폭소 2 놀람 3 삐짐 4 당황 5 졸림 6 반짝 7·8 호호 9·10 신발끈 11·12 하품 13 우산 들기 14 눈 튀어나옴 15 하얗게 질림 16 입 절반 웃음 17 눈물 폭포 18 납작
# 20부터는 녹음 20·21, 하트 22, 어질 23, 정색 24, 음흉 25, 버럭 26, 손 흔들기 27·28, 뾰로통 29, 춤 30~33, 손뼉 36, 나눠 주기 37, 새까맣게 38, 영혼 39
func pose_cell(k,i):
	if i>=20: return [(i%10)*CW,(20+k*2+int((i-20)/10))*CH,CW,CH]
	return [(i%10)*CW,(k*5+3+int(i/10))*CH,CW,CH]

func animal(x,y,k,scale1=1.0,run=0.0,face=1,back=false,eat=false,offset=Vector2.ZERO,ratio=1.0):
	var row=2 if back else (1 if side else 0)
	var phase=fposmod(t+k*.7,3.8)
	var step=int(stride*1.35)%8 if run else (9 if phase>3.6 else 8)
	var flip=face if side else 1
	var px=scale1
	oval(x,y-1,px*18,px*4,"40294361")
	var pivot=Vector2(x,y)
	var rest=fposmod(idle,18.)
	var pose=-1
	if mood>=0 and not back: pose=mood
	elif not run and not back:
		if eat: pose=7+int(t*2.4)%2
		elif umbrella: pose=13
		elif rest>5. and rest<7.4: pose=9+int(t*4)%2
		elif rest>9. and rest<11.2: pose=11+int(t*3)%2
		elif rest>15. and rest<17.: pose=3
	if pose>=0: flip=-1 if mirror else 1
	if pose==20: pose+=int(t*3)%2
	draw_set_transform(offset+pivot*ratio,0,Vector2(flip,1)*ratio*sq)
	var cut=pose_cell(k,pose) if pose>=0 else FRAMES[k][10*row+step]
	var hop=roundf(absf(sin(t*9))*4)*px if pose in [1,6,16,22] else 0.
	var shake=roundf(sin(t*40)*1.4)*px if pose in [2,14,15,26,38] else 0.
	# 숨쉬기: 다리는 그대로 두고 윗몸만 한 도트 내려온다.
	var dip=px if not run and phase<1.6 and pose not in [9,10] else 0.
	image_cell(CAST,[cut[0],cut[1],CW,66],shake,-15*px+dip-hop,CW*px,66*px)
	image_cell(CAST,[cut[0],cut[1]+66,CW,18],shake,3*px-hop,CW*px,18*px)
	if umbrella:
		var tip=Vector2(20 if not side or pose>=0 else 9,-28)*px+Vector2(0,dip)
		if back: tip.x=-14*px
		draw_texture_rect_region(CAST,Rect2(tip.x-44*px,tip.y-74*px,84*px,78*px),Rect2(k*144*HD,CH*14*HD,84*HD,78*HD))
	if pose in [11,12] or (pose==5): txt((24+sin(t*3)*3)*px,(-66-fposmod(t*9,12))*px,"z",int(13*px),W)
	if pose in [9,10] and int(t*3)%2: box(24*px,-22*px,2*px,6*px,W)
	if not back and (cold or eat):
		for n in 3:
			var breath=fposmod(t*1.25+n*.33,1.)
			if breath<.74:
				var at=(Vector2((22 if side and pose<0 else 9)+breath*20,-34-12*breath)).round()*px
				draw_rect(Rect2(at,Vector2.ONE*px*roundf(3+5*breath)),Color(1,.98,.92,.8-breath))
	draw_set_transform(offset,0,Vector2.ONE*ratio)
