extends Node2D
const FONT=preload("res://fonts/Galmuri11.ttf")
const SIGN=preload("res://fonts/Galmuri11-Bold.ttf")
const K="30213f"
const W="fff2c7"
const M="345268"
var t=0.0
func c(s):
	return Color.from_string(s,Color.WHITE)
func line(x,y,u,v,col=K,w=3.0):
	draw_line(Vector2(x,y).round(),Vector2(u,v).round(),c(col),max(1,round(w)),false)
func path(a,col=K,w=3.0):
	var p=PackedVector2Array()
	for i in range(0,a.size(),2): p.append(Vector2(a[i],a[i+1]))
	draw_polyline(p,c(col),w,false)
func poly(a,col,w=0.0,ink=K):
	var p=PackedVector2Array()
	for i in range(0,a.size(),2): p.append(Vector2(a[i],a[i+1]))
	draw_colored_polygon(p,c(col))
	if w:
		p.append(p[0])
		draw_polyline(p,c(ink),w*.8,false)
func box(x,y,b,h,col,w=0.0,r=0,ink=K):
	var rect=Rect2(x,y,b,h)
	if r>0:
		var s=StyleBoxFlat.new()
		s.bg_color=c(col)
		s.set_corner_radius_all(r)
		s.set_border_width_all(int(w))
		s.border_color=c(ink)
		s.corner_detail=5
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
		draw_polyline(p,c(ink),w,false)
func txt(x,y,s,size,col=K):
	var font=SIGN if size>=25 else FONT
	draw_string(font,Vector2(x-round(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c(col))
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
	if width: draw_polyline(out,c(ink),width,false)

const Pixel=preload("res://pixel.gd")
const Cells=preload("res://cells.gd")
const CAST=preload("res://toon/cast.png")
const ATLAS=preload("res://toon/atlas.png")
# 월드 1 단위를 화면 도트 4/7개로 고정해 원화 도트와 화면 도트를 1:1로 맞춘다.
const GRID=4.0/7.0
const CW=48.0
const CH=56.0
static var FRAMES=[]
static var ACTORS=[]
static var DISC
static var HALO
var idle=0.0
var cold=false
var stride=0.0
var coast=0.0
var side=false

func make_cels():
	if ACTORS.size()>0: return
	DISC=Pixel.disc()
	HALO=Pixel.halo()
	for k in 2:
		ACTORS.append(CAST)
		var cells=[]
		for row in 3:
			for col in 5: cells.append([col*CW,(k*3+row)*CH,CW,CH])
		FRAMES.append(cells)

# 원화 한 도트가 화면 한 도트가 되는 크기로만 그린다. (x, y)는 바닥 중앙.
func cell(id,x,y):
	var r=Cells.AT[id]
	draw_texture_rect_region(ATLAS,Rect2(x-floor(r[2]*.5)/GRID,y-(r[3]-1)/GRID,r[2]/GRID,r[3]/GRID),Rect2(r[0],r[1],r[2],r[3]))

func sized(id,x,y,h):
	var best=0
	for v in Cells.HEIGHTS[id]:
		if best==0 or abs(v-h)<abs(best-h): best=v
	cell(id+"_%d"%best,x,y)

func halo(x,y,r,color):
	draw_texture_rect(HALO,Rect2(x-r,y-r,r*2,r*2),false,color)

func image_cell(tex,area,x,y,w,h,shade=Color.WHITE):
	draw_texture_rect_region(tex,Rect2(x-w/2,y-h,w,h),Rect2(area[0],area[1],area[2],area[3]),shade)

func animal(x,y,k,scale1=1.0,run=0.0,face=1,back=false,eat=false,offset=Vector2.ZERO,ratio=1.0):
	var row=2 if back else (1 if side else 0)
	var phase=fposmod(t+k*.7,3.8)
	var step=int(stride*.74)%4 if run else (4 if phase>3.4 or phase<1.7 else 1)
	var flip=face if side else 1
	var px=scale1
	oval(x,y-1,px*12,px*2.6,"40294361")
	var pivot=Vector2(x,y)
	draw_set_transform(offset+pivot*ratio,0,Vector2(flip,1)*ratio)
	var cut=FRAMES[k][5*row+step]
	var rest=fposmod(idle,12.)
	var trick=not run and not back and not eat and rest>5. and rest<6.6
	var hop=roundf(absf(sin((rest-5.)*PI/.8))*3)*px if trick else 0.
	# 숨쉬기: 머리와 몸통 위쪽만 한 도트 내려온다.
	var dip=px if not run and not trick and phase<.95 else 0.
	image_cell(ACTORS[k],[cut[0],cut[1],CW,40],0,-13*px+dip-hop,CW*px,40*px)
	image_cell(ACTORS[k],[cut[0],cut[1]+40,CW,16],0,3*px-hop,CW*px,16*px)
	if trick:
		# 만화식 반짝 표정선
		for i in 3:
			var a=-PI*.5+(i-1)*.55
			var p=Vector2(cos(a),sin(a))*px
			for n in [31,34]: box((p.x*n)-px,-19*px+p.y*n-px-hop,px*2,px*2,W)
	if not back and not eat and rest>8 and rest<9.6:
		txt(17*px,-42*px,"z",13,W)
	if not back and (cold or eat):
		for n in 3:
			var breath=fposmod(t*1.25+n*.23,1.)
			if breath<.74:
				var at=(Vector2((14 if side else 6)+breath*14,-22-9*breath)).round()*px
				draw_rect(Rect2(at,Vector2.ONE*px*roundf(2+4*breath)),Color(1,.98,.92,.8-breath))
	if eat and not back:
		var bite=Vector2(11 if side else 1,-20+int(t*5)%2)*px
		draw_set_transform(offset+(pivot+Vector2(bite.x*flip,bite.y))*ratio,0,Vector2(flip,1)*ratio*px*.62)
		fish(0,0)
	draw_set_transform(offset,0,Vector2.ONE*ratio)
