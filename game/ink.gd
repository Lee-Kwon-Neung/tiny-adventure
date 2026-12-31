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
static var CAST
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
static var BUST
const ACTING=preload("res://toon/acting.png")
static var MOVE
const RIDE=preload("res://toon/ride.png")
static var CAST2
const BUST2=preload("res://toon/bust2.png")
const ROOM=[ROOMS,preload("res://toon/rooms2.png")]
const MEAL=[FOOD,preload("res://toon/food2.png")]
static var FRAMES=[]
static var ACTORS=[]
static var DISC
static var HALO
# 햇빛 그림자. SUN은 키 1만큼에 그림자가 뻗는 방향, SHADE는 진하기. street.gd가 시간과 날씨로 정한다.
static var SUN=Vector2(.3,.34)
static var SHADE=0.
var casts=false
var idle=0.0
var cold=false
var stride=0.0
# 발 위상은 실제로 이동한 거리로 계산한다. 효과음과 이동 판정은 원래 stride를 쓴다.
var step_cycle=-1.
var stopped_at=-9.
func footstep(delta,actor=0):
	if step_cycle<0.: step_cycle=0.
	var distance=Vector2(delta.x,delta.y*1.298).length()
	step_cycle=fposmod(step_cycle+minf(distance,44.)/(66. if actor==1 else 76.),1.)

func gait():
	return step_cycle if step_cycle>=0. else fposmod(stride*5.4/32.,1.)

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
var listening=false
var pop_at=-9.0
var last_mood=-1
var turn_face=-9.      # 표정이 바뀌기 시작한 때. 사이에 눈을 질끈 감는 그림을 한 장 넣는다
# 몸 개그용 늘이기와 좌우 뒤집기
var sq=Vector2.ONE
var mirror=false
# 계단: lift만큼 위에 그리고, tiny만큼 작아지고, crop보다 높은 곳은 출구 턱에 가린다. dim은 안쪽 그늘.
var lift=0.0
var tiny=1.0
var crop=999.0
var dim=0.0

# 계절 옷. 판은 지금 입은 한 벌만 기억에 둔다. 거리에서는 한 장씩 나눠 읽어 끊기지 않게 하고, 다 읽으면 한꺼번에 갈아입는다.
static var worn="?"
static var closet=[]
static var trying="?"
static func dress_step(tag):
	if tag==worn: return
	if trying!=tag:
		trying=tag
		closet=[]
	closet.append(load("res://toon/%s%s.png"%[["cast","move","bust","cast2"][closet.size()],tag]))
	if closet.size()<4: return
	CAST=closet[0]
	MOVE=closet[1]
	BUST=closet[2]
	CAST2=closet[3]
	worn=tag
	trying="?"
	closet=[]
static func dress_now(tag):
	while worn!=tag: dress_step(tag)

func make_cels():
	if worn=="?": dress_now("")
	if ACTORS.size()>0: return
	DISC=Pixel.disc()
	HALO=Pixel.halo()
	for k in 2:
		ACTORS.append(k)
		var cells=[]
		for row in 3:
			for col in 10: cells.append([col*CW,(k*5+row)*CH,CW,CH])
		FRAMES.append(cells)

# 원화 한 도트가 화면 한 도트가 되는 크기로만 그린다. (x, y)는 바닥 중앙.
func cell(id,x,y):
	var r=Cells.AT[id]
	var to=Rect2(x-floor(r[2]*.5)/FINE,y-(r[3]-2)/FINE,r[2]/FINE,r[3]/FINE)
	if casts and y>-7. and y<24.: drape(ATLAS,to,Rect2(r[0],r[1],r[2],r[3]))
	draw_texture_rect_region(ATLAS,to,Rect2(r[0],r[1],r[2],r[3]))

# 그림 모양 그대로 바닥에 눕힌 그림자. 발은 붙어 있고 머리 쪽이 해 반대로 뻗는다.
func drape(tex,to,from,base=0.,flip=1.,power=1.,mirrored=false):
	if SHADE<.02 or absf(rotation)>.2: return
	var size=Vector2(tex.get_size())
	var y=to.end.y-base-2.5
	var h=to.size.y
	var s=Vector2(SUN.x*h*flip,SUN.y*h)
	var a=to.position.x
	var b=to.end.x
	var u=from.position/size
	var v=from.end/size
	if mirrored:
		var w=u.x
		u.x=v.x
		v.x=w
	# 끝으로 갈수록 옅어진다
	var near_=Color(.17,.11,.27,SHADE*power)
	var far_=Color(.17,.11,.27,SHADE*power*.55)
	draw_primitive(PackedVector2Array([Vector2(a,y),Vector2(b,y),Vector2(b,y)+s,Vector2(a,y)+s]),PackedColorArray([near_,near_,far_,far_]),PackedVector2Array([Vector2(u.x,v.y),v,Vector2(v.x,u.y),u]),tex)

# 하늘: 시간마다 다른 색 띠, 뭉게구름, 노을 구름, 별과 달. 집 밖과 창밖에 쓴다.
const HEAVEN=preload("res://toon/sky.png")
const SKIES=[[0.,"232c5c","3a4480","5a6098","7a86b8"],[4.8,"2f3a70","5a609c","a08cb4","8f94c4"],[6.3,"7f9fd4","d9b4cc","ffd9b8","ffdcd2"],[8.5,"86c4ee","bfe2f4","fff0d6","fffaf2"],[12.,"5fb2ea","a4d8f6","e2f3f8","ffffff"],[15.5,"74bce8","bfe0f0","fdeccb","fff6e6"],[17.2,"7f9fd6","f2b6a8","ffd08a","ffd9b4"],[18.4,"6a6cb4","e2858e","ffb070","ff9f8c"],[19.6,"3c4688","8a68a4","e08a8a","b07ab0"],[21.5,"232c5c","3a4480","5a6098","7a86b8"],[24.,"232c5c","3a4480","5a6098","7a86b8"]]
func sky_colors(hour):
	hour=fposmod(hour,24.)
	var i=0
	while i<SKIES.size()-2 and hour>SKIES[i+1][0]: i+=1
	var k=smoothstep(SKIES[i][0],SKIES[i+1][0],hour)
	var out=[]
	for j in [1,2,3,4]: out.append(Color(SKIES[i][j]).lerp(Color(SKIES[i+1][j]),k))
	return out
func heaven(r,hour,gray=0.,many=5,k=1.):
	var a=sky_colors(hour)
	var dull=Color("aab4c4").darkened(.0 if hour>6. and hour<18. else .45)
	for i in 4: a[i]=a[i].lerp(dull.lightened(.06*i),gray*.78)
	var mid=r.position.y+r.size.y*.48
	for q in [[r.position.y,mid,a[0],a[1]],[mid,r.end.y,a[1],a[2]]]:
		draw_polygon(PackedVector2Array([Vector2(r.position.x,q[0]),Vector2(r.end.x,q[0]),Vector2(r.end.x,q[1]),Vector2(r.position.x,q[1])]),PackedColorArray([q[2],q[2],q[3],q[3]]))
	var h=fposmod(hour,24.)
	var night=clampf(maxf((h-18.8)/1.4,(6.-h)/1.2),0.,1.)*(1.-gray)
	if night>.02:
		for i in int(r.size.x*r.size.y/5200.)+6:
			var p=r.position+Vector2(fposmod(i*137.7,r.size.x),pow(fposmod(i*.6180,1.),1.4)*r.size.y*.86)
			var s=(1.+(i%3)*.55+.5*sin(t*(1.2+i%4*.5)+i*2.1))*k
			if s>.3: draw_texture_rect(DISC,Rect2(p-Vector2.ONE*s,Vector2.ONE*s*2.),false,Color(1,.97,.84,night*(.55+.4*sin(t*1.7+i))))
		var fly=fposmod(t,19.)
		if fly<.7:
			var p=r.position+Vector2(r.size.x*(.15+fly*.5),r.size.y*(.08+fly*.16))
			draw_polygon(PackedVector2Array([p,p+Vector2(-60,-20)*k,p+Vector2(-58,-23)*k]),PackedColorArray([Color(1,1,.9,.9*night),Color(1,1,.9,0),Color(1,1,.9,0)]))
	# 해와 달은 하루 동안 동쪽에서 서쪽으로 넘어간다
	var day=(h-5.8)/12.8
	if day>0. and day<1. and gray<.6:
		var p=r.position+Vector2(r.size.x*(.06+.88*day),r.size.y*(.72-.62*sin(PI*day)))
		var warm=Color("fff6d0").lerp(Color("ffb27a"),pow(absf(day*2.-1.),3.))
		halo(p.x,p.y,74*k,Color(warm,.55*(1.-gray)))
		draw_texture_rect(DISC,Rect2(p-Vector2.ONE*17*k,Vector2.ONE*34*k),false,Color(warm.lightened(.35),1.-gray))
	if night>.02:
		var m=fposmod(h-18.5,24.)/12.
		var p=r.position+Vector2(r.size.x*(.92-.8*(1.-m)*.5-.2*m),r.size.y*(.5-.36*sin(PI*clampf(m,0.,1.))))
		halo(p.x,p.y,70*k,Color(.8,.86,1.,.4*night))
		draw_texture_rect_region(HEAVEN,Rect2(p-Vector2.ONE*24*k,Vector2.ONE*48*k),Rect2(832,320,160,160),Color(1,1,1,night))
	var bank=[Rect2(0,0,420,200),Rect2(430,0,360,200),Rect2(800,0,224,150),Rect2(0,210,400,140),Rect2(410,210,400,100),Rect2(0,360,480,110)]
	for i in many:
		var deep=fposmod(i*.382+.15,1.)
		var q=bank[(i*5)%6 if absf(h-18.)>1.6 else 3+i%3]
		var w=q.size.x*(.34+.5*deep)*k
		var x=r.position.x+fposmod(i*r.size.x*.41+t*(3.+5.*deep),r.size.x+w*2.)-w
		var y=r.position.y+r.size.y*(.05+.5*(1.-deep)*fposmod(i*.71,1.)+.08*i/many)
		var lo=maxf(x,r.position.x)
		var hi=minf(x+w,r.end.x)
		if hi-lo<2.: continue
		var tall_=w*q.size.y/q.size.x
		draw_texture_rect_region(HEAVEN,Rect2(lo,y,hi-lo,tall_),Rect2(q.position.x+(lo-x)/w*q.size.x,q.position.y,(hi-lo)/w*q.size.x,q.size.y),Color(a[3],(.72+.28*deep)*(1.-.45*night)))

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
	if (absf(bend)<.22 and damp_fur<.02) or crop<900.:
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
		var sag=damp_fur*smoothstep(.48,1.,q)*h*.071
		var tip_scale=1.-.12*damp_fur*smoothstep(.46,.86,q)
		points.append(Vector2(x-w*.5*tip_scale+lean,y-h*q+sag))
		points.append(Vector2(x+w*.5*tip_scale+lean,y-h*q+sag*.78))
		uvs.append(Vector2(u0,v))
		uvs.append(Vector2(u1,v))
	for i in n: draw_primitive(PackedVector2Array([points[i*2],points[i*2+1],points[i*2+3],points[i*2+2]]),PackedColorArray([shade[0],shade[0],shade[0],shade[0]]),PackedVector2Array([uvs[i*2],uvs[i*2+1],uvs[i*2+3],uvs[i*2+2]]),tex)
# 눈 깜빡임: 간격이 매번 다르고, 가끔 두 번 연달아 깜빡인다.
func lids(k):
	var q=(t+k*1.7)/3.4
	var a=fposmod(sin(floorf(q)*12.99+k*4.1)*43758.5,1.)
	var p=fposmod(q,1.)*3.4-.5-a*2.
	if a>.62 and p>.24: p-=.24
	if p<0. or p>.184: return 0
	return 1 if p<.05 or p>.122 else 2

func kind_casts(): return true
func image_cell(tex,area,x,y,w,h,shade=Color.WHITE):
	if crop<900. and h>crop:
		# 위쪽을 잘라 낸다.
		var cut=clampf((h-crop)/h,0.,.98)
		area=[area[0],area[1]+area[3]*cut,area[2],area[3]*(1.-cut)]
		h*=1.-cut
	if dim>0.: shade=shade.darkened(dim)
	if casts and shade.a>.9 and kind_casts(): drape(tex,Rect2(x-w/2,y-h,w,h),Rect2(area[0]*HD,area[1]*HD,area[2]*HD,area[3]*HD))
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

# 산책 원화의 코·귀·어깨 위치에 붙는 작은 계절 작화. 진행 상태나 속도는 바꾸지 않는다.
var angle_walk=0
var damp_fur=0.
var snow_cap=0.
var litter=-1
var hot_day=false
var pool_depth=0.

func season_detail(k,px,run,profile,rear,pose,hop,bend):
	if crop<900. or pose in [9,10,18,20,21,34,35,38,39,42]: return
	var bob=(absf(cos(gait()*TAU-.55))*2. if run else 0.)
	var dy=hop+px*bob
	var cx=px*(bend*.76+(2. if profile else 0.))
	var head=Vector2(cx,(-49. if k==0 else -43.)*px-dy)
	var white=Color("fffdf6")
	if run and litter>=0 and pool_depth<.05 and pose<0:
		for i in 4:
			var u=fposmod(gait()*2.+.25*i,1.)
			var sign_x=-1 if profile or i%2 else 1
			var at=Vector2(sign_x*(7.+(12+i*3)*u),-2.-sin(u*PI)*(5.+i*2))*px
			var hue="ffc8d9" if litter==0 else ("ffc452" if i%2 else "e98644")
			piece("b_petal" if litter==0 else "b_leaf",at.x,at.y,(6+i)*px,Color(Color(hue),sin(u*PI)),.3+.7*absf(sin(i+u*PI)))
	if run and pool_depth>.05:
		# 수면과 신발이 만나는 두 박자. 바닥에 닿으면 가로로 퍼진다.
		for i in 2:
			var u=fposmod(gait()*2.+.5*i,1.)
			var foot=Vector2((-8.+16.*i)*px,0)
			var col=Color(.78,.93,1.,.86*(1.-u)*pool_depth)
			draw_texture_rect(DISC,Rect2(foot-Vector2(16.*u,1.3)*px,Vector2(32.*u+1.,2.6)*px),false,col)
			for j in 4:
				var off=Vector2((1. if j%2 else -1.)*(9.+4.*j)*u,-(9.+j*2.)*sin(PI*u))
				draw_circle(foot+off*px,px*(1.8-u),col,true,-1.,true)
	if damp_fur>.08:
		for i in 3:
			var u=fposmod(t*.82+i*.37,1.)
			var drop_at=head+Vector2((18.-i*2.)*(-1 if i%2 else 1),9.+20.*u*u)*px
			draw_circle(drop_at,px*(1.+u),Color(.65,.86,1.,damp_fur*(1.-u)),true,-1.,true)
			draw_circle(drop_at-Vector2(.5,.6)*px,.58*px,Color(white,damp_fur*(1.-u)))
	if snow_cap>.05:
		var load_=snow_cap*(.54 if run else 1.)
		for i in 5:
			var d=1 if i%2 else -1
			var anchor=Vector2(0,-20) if k==0 else Vector2(d*10,-31)
			if i in [1,2]: anchor=Vector2(d*13,-16 if k==0 else -12)
			if i>=3: anchor=Vector2(d*13,19 if k==0 else 13)
			if profile and k==1 and i==0: anchor.x=-9
			var p=head+anchor*px
			var r=Vector2(5.1,2.5)*px*load_
			draw_texture_rect(DISC,Rect2(p-r+Vector2(0,px),r*2.),false,Color("b2cfec"))
			draw_texture_rect(DISC,Rect2(p-r,r*2.),false,white)
			if run:
				var u=fposmod(t*1.9+.24*i,1.)
				draw_circle(p+Vector2(d*13.*u,25.*u*u-5.*u)*px,px*1.9*(1.-u)*snow_cap,white)
		if worn=="_w" and not rear:
			for i in 4:
				draw_circle(head+Vector2(-8.+i*4.,(15. if k==0 else 13.)+sin(i*4.))*px,px*(.6+.5*load_),white)
	if hot_day and not rear and pose<0:
		var phase=fposmod(t*.68+k*.47,1.)
		if phase<.72:
			var p=head+Vector2(-11.,-6.+phase*phase*17.)*px
			draw_circle(p,2.1*px,Color("74b8da"),true,-1.,true)
			draw_circle(p+Vector2(-.5,-.5)*px,.94*px,white)
	if not rear and (cold or pose in [7,8]):
		var u=fposmod(t*.74+.38*k,1.)
		var lip=head+Vector2(11 if profile else 3,8)*px
		for i in 4:
			var q=u-.052*i
			if q<=0. or q>.8: continue
			var p=lip+Vector2(6.+q*28.,-q*q*26.+sin(i*2.)*q*6.)*px
			var r=Vector2(3.+8.*q,2.+7.*q)*px
			draw_texture_rect(DISC,Rect2(p-r,r*2.),false,Color(1,.99,.97,.38*sin(q*PI/.8)))

# 20열 × 24행. 주인공당 32장 6동작을 먼저, 다음에 16장씩 표정·정지·전환을 배치한다.
static func gesture_rect(k,clip,frame):
	var suit=1 if worn=="_s" else (2 if worn=="_w" else 0)
	return [CW*clampi(frame,0,11),CH*((suit*2+k)*4+clip),CW,CH]

static func move_rect(k,clip,frame):
	var index=k*240+clip*32+frame
	return [index%20*CW,int(index/20)*CH,CW,CH]

# 대화와 네 컷에 같은 색의 종이 테두리, 얇은 역광, 아래쪽 인쇄 그림자를 쓴다.
static func portrait(on,tex,to,source,hour):
	var warm=clampf(1.-absf(hour-17.5)/3.,0.,1.)
	var night=clampf((absf(hour-12.)-6.8)*.65,0.,1.)
	var color=Color.WHITE.lerp(Color("ffeacb"),warm*.64).lerp(Color("e2e3ff"),night*.73)
	var delta=Vector2(2.,3.)*clampf(to.size.y/210.,.6,1.4)
	on.draw_texture_rect_region(tex,Rect2(to.position+delta,to.size),source,Color(.22,.13,.26,.43))
	on.draw_texture_rect_region(tex,Rect2(to.position-delta*.67,to.size),source,Color(1.,.84,.63,.71))
	on.draw_texture_rect_region(tex,to,source,color)

static func speech_shape(code):
	if code<0xac00 or code>0xd7a3:
		return int((code>=65 and code<=90) or (code>=97 and code<=122))
	var vowel=int((code-0xac00)/28)%21
	if vowel>=8 and vowel<=17: return 2
	if vowel in [1,3,5,7,18,19,20]: return 3
	return 1

func animal(x,y,k,scale1=1.0,run=0.0,face=1,back=false,eat=false,offset=Vector2.ZERO,ratio=1.0):
	var diagonal=angle_walk if run and mood<0 else 0
	var flip=face if (side or diagonal!=0) and not listening else 1
	var px=scale1
	var pivot=Vector2(x,y)
	var rest=fposmod(idle,18.)
	var pose=-1
	if mood!=last_mood:
		if mood>=0 and mood not in [27,28,30,31,32,33]: pop_at=t
		if last_mood>=0 or mood>=0: turn_face=t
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
	var blink=lids(k)
	var phase=int(gait()*32.)%32
	var stop=t-stopped_at
	if pose==2 and t-pop_at<.62:
		tex=ACTING
		cut=gesture_rect(k,2,int((t-pop_at)*19.4))
	elif pose>=0:
		# 우는 얼굴은 분수로, 버럭은 김이 나는 화로 이어진다.
		if pose==17 and t-pop_at>.3: cut=[7+int(t*11)%4,5]
		elif pose==26 and t-pop_at>.35: cut=[11+int(t*8)%3,5]
		elif pose==42: cut=[clampi(int((t-pop_at)*4.5),0,3),6]
		else:
			tex=CAST
			cut=pose_cell(k,pose)
	elif listening and gaze>=0:
		cut=[12+gaze,4] if blink==0 else ([5,6] if blink==1 else [15,4])
	elif run and (side or diagonal!=0) and t-turn_at<.184:
		# 방금 전 방향을 보고 있던 몸은 잠시 남겨 두고, 시선과 고개부터 새 방향을 향한다.
		var turn=t-turn_at
		if turn<.045:
			flip=-face
			cut=[8,6]
		elif turn<.091: cut=[9,6]
		elif turn<.135: cut=[4,6]
		else: cut=[4,5]
	elif run and side and t-start_at<.098: cut=[10 if t-start_at<.046 else 11,6]
	elif run and t-start_at<.062: cut=[6,5]
	elif diagonal!=0:
		cut=move_rect(k,4+int(diagonal<0),phase)
	elif run and dash and side:
		cut=move_rect(k,3,phase)
		ghost=true
	elif run and side and (umbrella or pool_depth>.1 or damp_fur>.2):
		tex=ACTING
		cut=gesture_rect(k,3,int(gait()*12.))
	elif run: cut=move_rect(k,2 if back else (1 if side else 0),phase)
	elif t-skid_at<.34 and side: cut=[clampi(int((t-skid_at)*9.),0,2),5]
	elif not back and stop>=0. and stop<.20: cut=[(12 if side else 14)+int(stop>.09),6]
	elif not back and not side and stop>=.20 and stop<1.20:
		tex=ACTING
		cut=gesture_rect(k,0,int((stop-.2)*12.))
	elif not back and not side and rest>=2.3 and rest<4.1:
		tex=ACTING
		cut=gesture_rect(k,1,int((rest-2.3)*6.67))
	elif not back and blink>0:
		cut=[5+blink,6] if side else ([5,6] if blink==1 else [15,4])
	elif back or side:
		tex=CAST
		cut=FRAMES[k][(20 if back else 10)+8]
	elif gaze>=0: cut=[12+gaze,4]
	else: cut=[int(fposmod(t/2.3+k*.37,1.)*12.),4]
	if t-turn_face<.075 and t>=turn_face and not run and not back and not side:
		tex=MOVE
		cut=[15,4]
		flip=1
	if tex==MOVE and cut.size()==2: cut=move_rect(k,6,(cut[1]-4)*16+cut[0])
	if lift<.1 and crop>900.:
		for foot in [-1,1]:
			var planted=.6 if not run else clampf(.58-.55*foot*cos(gait()*TAU),.06,1.)
			var at=foot*6.
			if run and side:
				var step=sin(gait()*TAU)
				at=flip*foot*(1.+12.*(step if foot*cos(gait()*TAU)>0. else asin(clampf(step,-1.,1.))*2./PI))
			oval(x+at*px,y-1.5*px,px*(4.+3.*planted),px*2.15,"402037%02x"%int(106.*planted))
	oval(x,y-1,px*(21 if ghost else 18)*(1.-.25*float(casts)),px*4,"40294361")
	var settle_scale=Vector2.ONE
	if run and pose<0 and t-start_at>=.07 and t-start_at<.21:
		var spring=.065*sin((t-start_at-.07)*PI/.14)
		settle_scale+=Vector2(-spring,spring)
	var braking=t-skid_at
	if not run and braking>=.0 and braking<.52 and pose<0:
		var recoil=.09*exp(-5.6*braking)*sin(22.*braking)
		settle_scale+=Vector2(recoil,-recoil)
	draw_set_transform(offset+pivot*ratio,0,Vector2(flip,1)*ratio*sq*settle_scale*(snap() if pose>=0 else Vector2.ONE))
	var hop=absf(sin(t*9))*4*px if pose in [1,6,16,22] else 0.
	var shake=sin(t*40)*1.4*px if pose in [2,14,15,38] else 0.
	if casts and lift<=0.: drape(tex,Rect2(-CW*px*.5,3*px-CH*px,CW*px,CH*px),Rect2(cut[0]*HD,cut[1]*HD,cut[2]*HD,cut[3]*HD),0.,flip)
	if ghost:
		var smear=move_rect(k,3,posmod(phase-4,32))
		image_cell(tex,smear,-10*px,3*px,CW*px,CH*px,Color(1,.91,.76,.22))
		for i in 3: draw_rect(Rect2(-px*(38+fposmod(t*90+i*17,26)),-px*(16+i*19),px*(18-i*3),px*1.6),Color(1,1,.95,.75))
	var bend=sway(k,run)
	if not run and stop>=0. and stop<.46 and pose<0:
		bend+=sin(stop*21.)*exp(-stop*6.)*(4. if k==1 else 2.7)
	supple(tex,cut,shake,3*px-hop,CW*px,CH*px,bend)
	season_detail(k,px,run,(side or diagonal!=0) and pose<0,back or diagonal<0,pose,hop,bend)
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
		if not cold:
			for i in 6:
				var u=fposmod(t*3.3+i*.371,1.)
				var dx=(i-2.5)*12
				var splash=tip+Vector2(dx+signf(dx)*6*u,-69.+dx*dx*.017-27.*u*(1.-u))*px
				draw_line(splash,splash+Vector2(1,2)*px,Color(.86,.96,1.,.86*(1.-u)),1.6*px,true)
	if pose in [11,12] or (pose==5): txt((24+sin(t*3)*3)*px,(-66-fposmod(t*9,12))*px,"z",int(13*px),W)
	if pose in [9,10] and int(t*3)%2: box(24*px,-22*px,2*px,6*px,W)
	draw_set_transform(offset,0,Vector2.ONE*ratio)
