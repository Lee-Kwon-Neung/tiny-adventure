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
const MOVE=preload("res://toon/move.png")
const RIDE=preload("res://toon/ride.png")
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
# 움직임: 달리기, 미끄러져 멈추기, 방향 바꾸기, 출발 움찔, 눈길, 표정이 바뀐 때
var dash=false
var skid_at=-9.0
var turn_at=-9.0
var start_at=-9.0
var gaze=-1
var pop_at=-9.0
var last_mood=-1
# 몸 개그용 늘이기와 좌우 뒤집기
var sq=Vector2.ONE
var mirror=false
# 계단: lift만큼 위에 그리고, tiny만큼 작아지고, crop보다 높은 곳은 출구 턱에 가린다. dim은 안쪽 그늘.
var lift=0.0
var tiny=1.0
var crop=999.0
var dim=0.0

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

# 같은 바람이 왼쪽에서 오른쪽으로 차례로 지나간다. -1~1. street.gd의 잎 셰이더와 같은 박자다.
func breeze_at(x):
	var phase=x/260.*.75
	return (sin(t*1.5-phase)*.46+sin(t*.53-phase*.7)*.54)*(.55+.45*maxf(0.,sin(t*.31-phase*.5)))

# 음식에서 피어오르는 김: 부드러운 덩어리가 구불구불 올라가며 옅어지고, 윤기가 한 번씩 스친다.
func steamy(on,x,y,w,h,hot):
	if hot:
		for i in 3:
			for n in 9:
				var q=fposmod(n/9.+t*.16+i*.31,1.)
				var at=Vector2(x+w*(.32+.16*i)+sin(q*7.+t*1.1+i*2.)*w*.035*(.4+q),y+h*(.5-.5*q))
				var r=w*(.018+.04*q)
				on.draw_texture_rect(DISC,Rect2(at-Vector2(r,r*1.25),Vector2(r*2.,r*2.5)),false,Color(1,1,.98,.34*sin(PI*q)))
	var g=fposmod(t*.32,1.)*2.2-.6
	if g>-.2 and g<1.2:
		var a=x+clampf(g,0.,1.)*w
		var b=x+clampf(g+.1,0.,1.)*w
		var u=x+clampf(g-.14,0.,1.)*w
		var v=x+clampf(g-.04,0.,1.)*w
		if b-a>1. and v-u>1.: on.draw_colored_polygon(PackedVector2Array([Vector2(a,y),Vector2(b,y),Vector2(v,y+h),Vector2(u,y+h)]),Color(1,1,.94,.2))

# 머리카락, 귀, 옷자락이 몸보다 반 박자 늦게 따라온다. 달리면 뒤로 눕고, 서면 앞으로 넘어왔다가 잦아든다.
var bends={}
var glow_until=-9.
func sway(k,run):
	var b=bends.get(k)
	if b==null:
		b=[0.,0.,t]
		bends[k]=b
	var dt=clampf(t-b[2],0.,.05)
	b[2]=t
	var want=0.
	if run and side: want=-4.6 if dash else -3.
	elif run: want=1.6*sin(t*9.+k)
	elif umbrella or side: want=.5*sin(t*1.7+k)
	b[1]+=((want-b[0])*150.-b[1]*9.)*dt
	b[0]+=b[1]*dt
	return b[0]
# 발은 그대로 두고 위로 갈수록 휘어지게 가로 띠로 나눠 찍는다.
func supple(tex,area,x,y,w,h,bend):
	if absf(bend)<.22 or crop<900.:
		image_cell(tex,area,x,y,w,h)
		return
	var size=Vector2(tex.get_size())
	var u0=area[0]*HD/size.x
	var u1=(area[0]+area[2])*HD/size.x
	var shade=PackedColorArray([Color.WHITE.darkened(dim)])
	var points=PackedVector2Array()
	var uvs=PackedVector2Array()
	var n=7
	for i in n+1:
		var q=1.-i/float(n)          # 1 꼭대기, 0 발
		var lean=bend*w/CW*(pow(q,2.4)-.16*sin(q*PI*2.))
		var v=(area[1]+area[3]*(1.-q))*HD/size.y
		points.append(Vector2(x-w/2+lean,y-h*q))
		points.append(Vector2(x+w/2+lean,y-h*q))
		uvs.append(Vector2(u0,v))
		uvs.append(Vector2(u1,v))
	for i in n: draw_primitive(PackedVector2Array([points[i*2],points[i*2+1],points[i*2+3],points[i*2+2]]),PackedColorArray([shade[0],shade[0],shade[0],shade[0]]),PackedVector2Array([uvs[i*2],uvs[i*2+1],uvs[i*2+3],uvs[i*2+2]]),tex)
# 눈 깜빡임: 간격이 매번 다르고, 가끔 두 번 연달아 깜빡인다.
func blinking(k):
	var q=(t+k*1.7)/3.4
	var a=fposmod(sin(floorf(q)*12.99+k*4.1)*43758.5,1.)
	var p=fposmod(q,1.)*3.4-.5-a*2.
	return (p>0. and p<.13) or (a>.62 and p>.25 and p<.36)

func image_cell(tex,area,x,y,w,h,shade=Color.WHITE):
	if crop<900. and h>crop:
		# 위쪽을 잘라 낸다.
		var cut=clampf((h-crop)/h,0.,.98)
		area=[area[0],area[1]+area[3]*cut,area[2],area[3]*(1.-cut)]
		h*=1.-cut
	if dim>0.: shade=shade.darkened(dim)
	draw_texture_rect_region(tex,Rect2(x-w/2,y-h,w,h),Rect2(area[0]*HD,area[1]*HD,area[2]*HD,area[3]*HD),shade)

# 걷기 0~7, 서기 8, 눈 감기 9가 앞·옆·뒤 세 줄, 그 아래 두 줄이 표정과 동작이다.
# 표정과 생활 동작 칸: 0 기본 1 폭소 2 놀람 3 삐짐 4 당황 5 졸림 6 반짝 7·8 호호 9·10 신발끈 11·12 하품 13 우산 들기 14 눈 튀어나옴 15 하얗게 질림 16 입 절반 웃음 17 눈물 폭포 18 납작
# 20부터는 녹음 20·21, 하트 22, 어질 23, 정색 24, 음흉 25, 버럭 26, 손 흔들기 27·28, 뾰로통 29, 춤 30~33, 손뼉 36, 나눠 주기 37, 새까맣게 38, 영혼 39
func pose_cell(k,i):
	if i>=20: return [(i%10)*CW,(20+k*2+int((i-20)/10))*CH,CW,CH]
	return [(i%10)*CW,(k*5+3+int(i/10))*CH,CW,CH]

# 표정이 바뀔 때: 움찔 눌렸다가 확 늘어나고 출렁이며 제자리로
func snap():
	var a=t-pop_at
	if a<.07: return Vector2(1.13,.84)
	if a<.8: return Vector2.ONE+Vector2(-.15,.2)*exp(-6.5*(a-.07))*cos((a-.07)*25)
	return Vector2.ONE

# move.png는 주인공마다 일곱 줄: 앞 걷기, 옆 걷기, 뒤 걷기, 달리기, 숨쉬기와 눈길, 멈춤·방향·출발·눈물·김, 빨개지기
func animal(x,y,k,scale1=1.0,run=0.0,face=1,back=false,eat=false,offset=Vector2.ZERO,ratio=1.0):
	var flip=face if side else 1
	var px=scale1
	var pivot=Vector2(x,y)
	var rest=fposmod(idle,18.)
	var pose=-1
	if mood!=last_mood:
		if mood>=0 and mood not in [27,28,30,31,32,33]: pop_at=t
		last_mood=mood
	if mood>=0 and not back: pose=mood
	elif not run and not back:
		if eat: pose=7+int(t*2.4)%2
		elif umbrella: pose=13
		elif rest>5. and rest<7.4: pose=9+int(t*4)%2
		elif rest>9. and rest<11.2: pose=11+int(t*3)%2
		elif rest>15. and rest<17.: pose=3
	if pose>=0: flip=-1 if mirror else 1
	if pose==20: pose+=int(t*3)%2
	var tex=MOVE
	var cut=[0,0]
	var ghost=false
	if pose>=0:
		# 우는 얼굴은 분수로, 버럭은 김이 나는 화로 이어진다.
		if pose==17 and t-pop_at>.3: cut=[7+int(t*11)%4,5]
		elif pose==26 and t-pop_at>.35: cut=[11+int(t*8)%3,5]
		elif pose==42: cut=[clampi(int((t-pop_at)*4.5),0,3),6]
		else:
			tex=CAST
			cut=pose_cell(k,pose)
	elif run and t-start_at<.07: cut=[5 if side else 6,5]
	elif run and side and t-turn_at<.13: cut=[3 if t-turn_at<.05 else 4,5]
	elif run and dash and side:
		cut=[int(stride*4.)%16,3]
		ghost=true
	elif run: cut=[int(stride*2.7)%16,2 if back else (1 if side else 0)]
	elif t-skid_at<.34 and side: cut=[clampi(int((t-skid_at)*9.),0,2),5]
	elif back or side:
		tex=CAST
		cut=FRAMES[k][(20 if back else 10)+8]
	elif gaze>=0: cut=[12+gaze,4]
	elif blinking(k): cut=[15,4]
	else: cut=[int(fposmod(t/2.3+k*.37,1.)*12.),4]
	if tex==MOVE: cut=[cut[0]*CW,(k*7+cut[1])*CH,CW,CH]
	oval(x,y-1,px*(21 if ghost else 18),px*4,"40294361")
	draw_set_transform(offset+pivot*ratio,0,Vector2(flip,1)*ratio*sq*(snap() if pose>=0 else Vector2.ONE))
	var hop=absf(sin(t*9))*4*px if pose in [1,6,16,22] else 0.
	var shake=sin(t*40)*1.4*px if pose in [2,14,15,38] else 0.
	if ghost:
		image_cell(tex,cut,-24*px,3*px,CW*px,CH*px,Color(1,1,1,.16))
		image_cell(tex,cut,-12*px,3*px,CW*px,CH*px,Color(1,1,1,.3))
		for i in 3: draw_rect(Rect2(-px*(38+fposmod(t*90+i*17,26)),-px*(16+i*19),px*(18-i*3),px*1.6),Color(1,1,.95,.75))
	supple(tex,cut,shake,3*px-hop,CW*px,CH*px,sway(k,run))
	if tex==MOVE and pose<0 and not run and not back and not side:
		# 볼: 추우면 코와 볼이 천천히 빨개지고, 사랑받으면 발그레해진다.
		var warm=maxf((.55+.15*sin(t*1.1)) if cold else 0.,clampf((glow_until-t)*.5,0.,.8))
		if warm>.02:
			for d in [-1,1]:
				for i in 3: oval(d*(10.4 if k==0 else 14.)*px,(-45.3 if k==0 else -40.5)*px-hop,(5.2-i*1.3)*px,(3.6-i*.9)*px,"f0506a%02x"%int(warm*62.))
	var dip=0.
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
