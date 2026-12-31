# 3.2. 거리의 그림만 담당한다. 게임 시간과 배치를 읽고, 진행 상태는 바꾸지 않는다.
const SHEET=preload("res://toon/streetlife.png")
const CELL=Vector2(192,144)
enum {COOK, SALON, GROCER, CAT, IRON, BEDDING, FAN, STALL, OBJECT}

static func paint(o,row,frame,x,base,w,tint=Color.WHITE):
	o.draw_texture_rect_region(SHEET,Rect2(x-w*.5,base-w*.75,w,w*.75),Rect2(Vector2(frame,row)*CELL,CELL),tint)

static func frame_at(o,seconds):
	return int(fposmod(o.t/seconds+o.position.x*.007+o.position.y*.0027,1.)*16.)

# 골목의 상점마다 다른 일을 한다. 손님이 유리창 인물과 겹치지 않게 자리를 미리 비운다.
static func working(o,j,p):
	var role={2:COOK,4:GROCER,6:SALON,9:GROCER,21:GROCER,22:COOK,27:COOK}.get(j,-1)
	if role<0: return false
	if j in [4,6]: return true
	var period=[2.67,2.1,3.9][role]
	var width=minf(p[3]*1.34,p[2]*.65)
	var x=p[0]+p[2]*(.29 if j in [6,21,22] else .69)
	paint(o,role,frame_at(o,period),x,p[1]+p[3]+1,width)
	if role==COOK:
		for i in 3:
			var f=fposmod(o.t*.57+i*.33,1.)
			o.oval(x+width*.27+7*i+3*sin(f*6.),p[1]+p[3]*(.56-.5*f),4+f*4,3+f*6,Color(1.,.98,.91,sin(f*PI)*.42).to_html())
	return true

# 역 입구와 수레 뒤에 가려진 두 가게는 이층에 넓은 작업 창을 둔다.
static func bay(o,j,h):
	var x=-65. if j==4 else 65.
	var y=-h+32.
	var teal="6d9f7d" if j==4 else "6a92a9"
	var trim="795447"
	var light=Color("ffe1a1").lerp(Color("ffb564"),o.dark)
	o.box(x-51,y+3,105,68,"70453547",0,3)
	o.box(x-52,y,104,66,"f7e5bf",1,2,trim)
	o.box(x-48,y+3,96,59,light.to_html(),1,0,trim)
	if o.late<.6:
		# 밤에도 일하는 두 창만 따뜻하게. 마지막 손님이 떠나면 셔터를 내린다.
		var warm=Color.WHITE.lerp(Color(2.26,1.76,1.05),o.dark)
		if o.dark>.05:
			o.draw_rect(Rect2(x-47,y+4,94,57),Color(3.22,1.84,.85,.81*o.dark))
		o.box(x-46,y+44,92,16,"bf8560")
		o.line(x-45,y+40,x+45,y+40,"cc956d",2)
		for i in 4:
			var u=x+(-39+i*6 if j==6 else 23+i*5)
			o.box(u,y+29+(i%2)*3,4,10-i%2*3,["ee9564","86ac7b","f8eabc","bb7675"][i])
		paint(o,GROCER if j==4 else SALON,frame_at(o,3.9 if j==4 else 2.1),x,y+65,83,warm)
	else:
		o.box(x-48,y+3,96,59,"896952")
		for i in 8: o.line(x-46,y+8+i*7,x+46,y+8+i*7,"5c4e4a",1.3)
	for d in [-1.,1.]:
		var u=x+48*d
		o.poly([u,y+4,u+d*7,y+10,u+d*7,y+66,u,y+60],teal,1.4,trim)
		o.line(u,y+3,u,y+60,"fce8cb",2)
	o.box(x-54,y+60,108,6,"ecc598",1,2,trim)
	o.poly([x-53,y-3,x+53,y-3,x+56,y+4,x-56,y+4],teal,1.5,trim)
	for i in 11:
		o.oval(x-50+i*10,y+4,5,3.6,teal if i%2==0 else "fff0cf")

static func upper_floor(o,j,h):
	# 창틀 두께를 남기고, 안쪽에서만 커튼을 접는다.
	var p=o.Cells.PANES[j]
	var x=p[0]+12.
	var y=-h+(53. if j in [1,8,10,13,22,23,24,25] else 41.)
	var amount=.5+.5*sin(o.t*.46+j*3.3+o.position.x)
	var fold=4.+13.*smoothstep(.28,.9,amount)
	var day=["ffd5b9","a2ced0","ffe3a3","efb4a5"][j%4]
	if o.dark>.38: day="daa28d"
	for d in [-1.,1.]:
		var a=x+(0. if d>0 else 43.)
		o.poly([a,y,a+fold*d,y,a+fold*d*.53,y+21,a+fold*d*.8,y+34,a,y+34],day+"dc",.9,"aa765b")
		o.line(a+fold*d*.36,y+2,a+fold*d*.25,y+19,"fff1d1a0",1.1)
		o.line(a,y+20,a+fold*d*.56,y+21,"a16e53",2)

static func storefront(o,j,p,h):
	var a=p[0]
	var w=p[2]
	var door=a+w+34
	var y=p[1]
	var shade=clampf(o.SHADE*1.1,0.,.27)
	if shade>.02:
		o.poly([a-4,y-4,a+w+4,y-4,a+w+3,y+9,a+5,y+5],"843f22%02x"%int(shade*210))
	# 손잡이, 영업 표지, 문턱. 각 업종마다 다른 모양을 쓴다.
	if j%3==0:
		o.box(door-16,-52,4,21,"b87d43",1,2,"764b38")
		o.line(door-14,-50,door-14,-37,"ffdfa4",1)
	else:
		o.oval(door-13,-46,3.8,3.5,"9a6242")
		o.oval(door-14,-47,1.55,1.3,"ffe0a2")
	if j in [1,3,5,8,9,11,13,21,23,24,25,33,34] and o.late<.6:
		paint(o,OBJECT,5 if j%2 else 6,door,y+38,46.)
	if not o.lite and j!=4: upper_floor(o,j,h)
	if j in [4,6]: bay(o,j,h)
	if j in [2,4,5,9,11,13,21,22,24,27,33]:
		# 차양 없는 간판은 장식을 창 위로 내려 글자 영역을 비운다.
		var trim_base=y+(15. if j in [5,9] else 4.)
		paint(o,STALL,4+o.season,a+29,trim_base,63.)
		paint(o,STALL,4+o.season,a+w+17,trim_base,61.)
	if o.season==3 or o.powder>.3:
		for q in [a+5.,a+w-59.]:
			o.poly([q,y+4,q+15,y+8,q+27,y+5,q+53,y+7,q+53,y+15,q+32,y+20,q+12,y+15,q,y+22],"fff7e35b")
			for i in 3:
				var u=q+7+i*17
				o.oval(u,y+10+fposmod(o.t*2+i*8+u,13),1.15,2.6,"fffbe49c")
	if j in [4,9,21,24]:
		var left=j!=21
		var mid=a+w*(.28 if left else .73)
		paint(o,STALL,o.season,mid,-2,83.)
		if j in [4,9]:
			paint(o,OBJECT,0,a+w*.78,4,84.)
			if o.season==1: paint(o,FAN,frame_at(o,1.67),a+w*.88,-32,61.)
		elif j==24: paint(o,OBJECT,1,a+w*.77,1,72.)
	if j in [2,6,8,22,27,34]:
		paint(o,OBJECT,3 if j==6 else (2 if j in [2,27] else 4),a+w-19,9,61.)
	if j in [1,3,5,10,11,13,23,25,33]:
		paint(o,OBJECT,1,a+16,6,52.+j%4*6.)
	if o.season==0 and j in [1,5,9,13,21,24]:
		paint(o,STALL,0,a+w-34,5,68.)
	if o.season==1 and j in [1,5,8,10,25]:
		paint(o,FAN,frame_at(o,2.2),a+w-32,-16,65.)
	if o.season==2 and j in [1,2,8,22,27]:
		paint(o,STALL,2,a+29,4,65.)
	if o.season==3 and j in [2,5,13,22,27]:
		paint(o,STALL,3,a+29,2,68.)
	if o.late>.6 or o.lite: return
	if j==5:
		# 사진관 쇼윈도. 상단에 집게로 걸어 둔 작은 증명사진들.
		o.line(a+3,y+4,a+w*.45,y+13,"79534e",1)
		for i in 3:
			var u=a+13+i*18
			var v=y+6+i*2.3
			o.box(u,v,14,17,"fff3dd",1,0,"936652")
			o.box(u+2,v+2,10,10,["a5c3bf","ebbba5","a1bbcd"][i])
			o.oval(u+7,v+8,3.7,4,"815344")
			o.oval(u+7,v+9,2.8,2.8,"ffdab5")
			o.line(u+7,v-3,u+7,v+2,"b4784c",2)

static func doorway(o,j,a,h):
	# 해 지기 전 벽의 밝은 조각과 처마 그림자. 간판 글자 위에 색을 덧칠하지 않는다.
	if o.evening>.01 and o.rain<.65:
		var light=o.evening*(1.-o.rain)*(1.-o.dark)
		var left=-a+6
		o.poly([left,-h+31,left+105,-h+31,left+43,-h+84,left,-h+84],"ffae49%02x"%int(59*light))
		o.line(left,-h+31,left,-h+84,"ffe6a488",2)
	if o.dark>.04 and o.late<.65:
		var power=o.dark*(1.-o.late)
		var x=0. if j==18 else a-43.
		o.poly([x-18,-4,x+16,-4,x+35,24,x-30,24],"ffbb53%02x"%int(power*67))
		o.poly([x-14,-3,x+14,-3,x+28,17,x-22,17],"ffdf8c%02x"%int(power*66))
		o.line(x-17,0,x+17,0,"ffe593%02x"%int(power*192),2)
	if j==18:
		paint(o,OBJECT,2,-71,8,76.)
		paint(o,OBJECT,1,85,10,62.)
	if j in [15,17,19,28,29,30] and not o.lite:
		paint(o,BEDDING,frame_at(o,4.6),48,-h+99.,108.)
		paint(o,OBJECT,1,-53,3,70.)

static func nap(o):
	var t=fposmod(o.t+o.position.x*.019,12.)
	if t<4.8: return false
	var frame=clampi(int((t-4.8)*4.45),0,15)
	if t>6.64: frame=8
	if t>10.35: frame=clampi(8+int((t-10.35)*4.85),8,15)
	paint(o,CAT,frame,0,6.,74.+sin(o.t*3)*.8)
	return true

static func fish_press(o):
	var q=fposmod(o.t,3.9)
	var frame=int(16*smoothstep(.72,2.95,q))%16
	paint(o,IRON,frame,21.,-17.,108.)
	paint(o,STALL,4+o.season,-63,-93,52)
	paint(o,STALL,4+o.season,63,-93,52)
	if o.season==3:
		for i in 6:
			var f=fposmod(o.t*.47+i/6.,1.)
			var x=26+i*6+sin(f*8)*6.
			o.oval(x,-75-f*46.,5.+7*f,7.+9*f,Color(1.,.97,.9,.41*sin(f*PI)).to_html())

static func hand_fan(o):
	var f=sin(o.t*4.2)
	var x=23+8*f
	var y=-44+4*cos(o.t*4.2)
	o.line(11,-26,x,y,"764c39",3)
	o.oval(x,y,11,12,"754f44")
	o.oval(x,y,9.6,10.5,"ffe6b4")
	for i in [-1,0,1]: o.line(x-2,y+8,x+i*6,y-5,"e6a470",1)
	o.oval(x,y-1,5,4,"d65d4b")
	o.oval(11,-26,3.5,3.5,"f7c89b")
