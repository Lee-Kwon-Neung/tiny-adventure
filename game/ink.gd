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
static var FRAMES=[]
static var ACTORS=[]
var idle=0.0
var cold=false
var stride=0.0
var coast=0.0
var side=false

func make_cels():
	if ACTORS.size()>0: return
	for k in 2:
		ACTORS.append(Pixel.new().bake(k==1))
		var cells=[]
		for row in 3:
			for col in 5: cells.append([col*40,row*44,40,44])
		FRAMES.append(cells)

func image_cell(tex,area,x,y,w,h,shade=Color.WHITE):
	draw_texture_rect_region(tex,Rect2(x-w/2,y-h,w,h),Rect2(area[0],area[1],area[2],area[3]),shade)

func animal(x,y,k,scale1=1.0,run=0.0,face=1,back=false,eat=false,offset=Vector2.ZERO,ratio=1.0):
	var row=2 if back else (1 if side else 0)
	var phase=fposmod(t+k*.7,3.8)
	var step=int(stride*.74)%4 if run else (4 if phase>3.55 else 1)
	var flip=face if side else 1
	var px=scale1*3.64
	var shift=px if (run and step%2==1) or (not run and phase<.95) else 0
	oval(x,y-1,px*11,px*2,"40294361")
	var pivot=Vector2(x,y)
	draw_set_transform((offset+pivot*ratio).round(),0,Vector2(flip,1)*ratio)
	var cell=FRAMES[k][5*row+step]
	var rest=fposmod(idle,12.)
	var trick=not run and not back and not eat and rest>5. and rest<6.6
	if k and trick:
		var fold=round(6*sin((rest-5.)*PI/1.6))
		image_cell(ACTORS[k],[cell[0],cell[1],40,14],-fold*px*.45,-29*px,40*px,(14-fold)*px)
		image_cell(ACTORS[k],[cell[0],cell[1]+14,40,30],0,px,40*px,30*px)
	else:
		image_cell(ACTORS[k],cell,0,px,40*px,44*px-shift)
	if trick and not k:
		var lift=sin((rest-5.)*PI/1.6)
		var palm=Vector2(9,-11-10*lift)*px
		box(palm.x-3*px,palm.y-3*px,6*px,6*px,"ffcc62",1)
		if lift>.8:
			box(4*px,-26*px,px,7*px,W)
			box(px,-23*px,7*px,px,W)
	if not back and not eat and rest>8 and rest<9.6:
		oval((11 if side else 1)*px,-17*px,2*px,3*px,K)
		txt(14*px,-32*px,"z",13,W)
	if not back and (cold or eat):
		for n in 3:
			var breath=fposmod(t*1.25+n*.23,1.)
			if breath<.74:
				var at=Vector2((13 if side else 5)+breath*14,-18-9*breath)*px
				draw_rect(Rect2(at,Vector2.ONE*px*(2+4*breath)),Color(1,.98,.92,.8-breath))
	if eat and not back:
		var bite=Vector2(10 if side else 1,-15+int(t*5)%2)*px
		draw_set_transform(offset+(pivot+Vector2(bite.x*flip,bite.y))*ratio,0,Vector2(flip,1)*ratio*px*.56)
		fish(0,0)
	draw_set_transform(offset,0,Vector2.ONE*ratio)