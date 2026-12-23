extends Node2D
const FONT=preload("res://fonts/Gaegu.ttf")
const SIGN=preload("res://fonts/Jua.ttf")
const K="352c29"
const W="fff9e8"
const M="437d79"
var t=0.0
func c(s):
	return Color.from_string(s,Color.WHITE)
func line(x,y,u,v,col=K,w=3.0):
	var a=Vector2(x,y)
	var b=Vector2(u,v)
	var normal=(b-a).normalized().orthogonal()
	var mid=(a+b)*.5+normal*sin(x*3+y)*min(.72,a.distance_to(b)*.018)
	draw_line(a,mid,c(col),max(.8,w*.86),true)
	draw_line(mid,b,c(col),max(.75,w*.69),true)
	if w>2.5: draw_line(a+normal,mid+normal,Color(c(col),.14),w,true)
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
		draw_polyline(p,c(ink),w,true)
func txt(x,y,s,size,col=K):
	var font=SIGN if size<17 else FONT
	draw_string(font,Vector2(x-round(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c(col))
func fish(x,y):
	poly([x+8,y,x+19,y-9,x+19,y+8], "eb9636",2)
	oval(x-2,y,14,9,"ffc357",2)
	oval(x-9,y-2,1.6,1.6,K)
	for i in 3: line(x-3+i*4,y-4,x+i*4,y+4,"bb6d31",1.6)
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

const FRAMES=[[[39,11,299,348],[401,11,299,344],[763,11,299,348],[1125,11,299,344],[66,372,244,339],[428,372,241,340],[790,372,241,338],[1152,372,241,339],[40,734,284,346],[402,734,284,346],[764,734,284,347],[1126,734,284,346]],[[83,5,219,351],[441,5,217,350],[798,5,217,351],[1157,6,218,350],[86,366,205,354],[448,366,201,352],[807,368,199,348],[1167,367,200,351],[77,728,226,353],[436,730,221,347],[794,728,222,349],[1155,729,219,349]]]
const ACTORS=[preload("res://art/lion.png"),preload("res://art/bun.png")]
var stride=0.0
var coast=0.0
var side=false

func image_cell(tex,area,x,y,w,h,shade=Color.WHITE):
	draw_texture_rect_region(tex,Rect2(x-w/2,y-h,w,h),Rect2(area[0],area[1],area[2],area[3]),shade)

# Feet stay on the same baseline. Sample four cels on a 12 fps exposure sheet.
func animal(x,y,k,scale1=1.0,run=0.0,face=1,back=false,eat=false,offset=Vector2.ZERO,ratio=1.0):
	var clock=floor(t*12)/12.0
	var row=2 if back else (1 if side else 0)
	var step=int(stride)%4 if run else 1
	var rect=FRAMES[k][row*4+step]
	var h=(136 if k else 119)*scale1
	var w=h*rect[2]/rect[3]
	var bob=sin(clock*3.0+k)*.009+coast*.033*cos(stride*PI)
	if eat and not run: bob+=.022*sin(clock*9)
	var flip=face if side else (-1 if step==2 and not back else 1)
	var anchor=Vector2(x,y)
	oval(x,y-1,39*scale1,7*scale1,"59405038")
	draw_set_transform(offset+anchor*ratio,coast*face*.045+sin(clock*2)*.009,Vector2(flip,1)*ratio)
	# Overlapping bands share their seam. Only ear tips and the shirt trail the step.
	var cuts=[0.0,.27,.63,.85,1.0]
	var lag=sin(clock*3+1)*.6+coast*sin(stride*PI*.5)*2.2
	var offsets=[lag if k else 0.0,0.0,0.0,lag*.35,0.0]
	for n in 4:
		var a=cuts[n]
		var b=cuts[n+1]
		var src=Rect2(rect[0],rect[1]+a*rect[3],rect[2],(b-a)*rect[3])
		var rise=h*(1+bob)
		var shift=offsets[n]*scale1
		var drop=offsets[n+1]*scale1
		draw_texture_rect_region(ACTORS[k],Rect2(-w*.5,-rise*(1-a)+shift,w,rise*(b-a)+drop-shift+.33),src)
	if not back and not side:
		if k and fposmod(clock,3.83)<.16:
			for dx in [-.16,.16]:
				oval(w*dx,-h*.56,w*.048,h*.046,"fff9ee")
				line(w*dx-2,-h*.56,w*dx+2,-h*.56,K,1.9)
		if not k and fposmod(clock,5.1)<.25:
			line(-w*.19,-h*.65,-w*.10,-h*.71,"fff9e891",2)
	if eat and not back:
		var mouth=Vector2(w*.37 if side else w*.08,-h*(.38 if k else .41)+sin(clock*9)*1.8)
		draw_set_transform(offset+(anchor+Vector2(mouth.x*flip,mouth.y))*ratio,flip*.18,Vector2(flip,1)*ratio*.54)
		fish(0,0)
	draw_set_transform(offset,0,Vector2.ONE*ratio)

