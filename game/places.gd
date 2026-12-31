extends RefCounted

# 배경 판의 좌표는 칸 아래 가운데. 월드 충돌과 출구 위치는 그대로 둔다.
const SHEET=preload("res://toon/places.png")
const HOMES=[15,17,19,28,29,30]
static func paint(o,col,row,x,y,width,tint=Color.WHITE):
	var h=width*.5625
	o.draw_texture_rect_region(SHEET,Rect2(x-width*.5,y-h,width,h),Rect2(col*512+1,row*288+1,510,286),tint)

static func skyline(o):
	for i in range(-6,7):
		paint(o,4,3,i*416+o.view_shift*.2,-117,462,Color("d8d8ed"))

static func rooftops(o,j,a,h):
	var u=int(absf(o.position.x)/210.)
	var home=j in HOMES
	var index=posmod(j+u+o.place*3,6)
	if j in [4,5,6]: index=[0,1,2][j-4]
	if j==18: index=3
	if j in [7,12,16,26,31] or (home and u%3==1): return
	var dx=o.view_shift*.021+8
	var w=a*(2.2 if home else [2.24,2.35,2.05][index%3])
	if o.position.y==443: w*=.82
	paint(o,index,0,dx,-h+12,w)
	if o.powder>.1 or o.season==3:
		var y=-h+12-w*(144.-[32.,26.,72.,62.,13.,45.][index])/256.
		var mid=dx+w*[-.06,-.03,-.10,.01,-.02,-.08][index]
		var r=w*[.39,.36,.34,.34,.38,.27][index]
		for i in 16:
			o.oval(mid-r+2*r*i/15.,y,r*.089,2.+o.powder*4.,"faf7ee")

static func facade(o,j,w,h):
	if o.kind!="shop" or j not in [15,17,19,29,30]: return false
	var slot=posmod(roundi((o.position.x+o.position.y*.41)/261.)+o.place,7)
	if slot==6: return false
	o.draw_texture_rect_region(SHEET,Rect2(-w*.5,-h,w,h),Rect2(slot*512+36,1152,440,576))
	return true

static func frontage(o,j,a,h):
	if j in HOMES:
		var side=1 if j%2 else -1
		paint(o,5,1,a*.61*side,-2,89)
		paint(o,3,1,-a*.58*side,2,102)
	elif j==18:
		paint(o,4,1,0,-h*.34,190)
		paint(o,3,1,a*.62,0,86)
	elif o.place==1 and j in [21,22,24,25,34]:
		paint(o,3 if j in [21,24] else 2,3,a*.6,0,93)
	if o.season!=3 and j in [0,4,5,8,13,15,19,23,28,30,34]:
		var drift=sin(o.t*1.85+o.position.x*.01)*2.4
		paint(o,4,2,-a+22+drift,-h+103,170,Color("ffe098") if o.season==2 else Color.WHITE)
	if o.rain<.06: return
	# 차양 끝의 물방울마다 떨어지기 직전 부피와 낙차가 다르다.
	var wet=clampf(o.rain,0.,1.)
	var p=preload("res://cells.gd").PANES.get(j)
	var edge=p[1] if p else -h*.49
	o.draw_rect(Rect2(-a,-23,a*2,23),Color(.16,.17,.34,.13*wet))
	if p and not o.lite:
		for i in 11:
			var q=fposmod(o.t*(.20+.07*(i%4))+i*.372,1.)
			var at=Vector2(p[0]+5+(p[2]-12)*fposmod(.618*i,.99),p[1]+5+(p[3]-18)*q*q)
			o.draw_line(at,at+Vector2(1,2+q*8),Color(.86,.95,1.,wet*.56),1.5,true)
	for i in range(5 if o.lite else 10):
		var x=-a+14+fposmod(i*.382+j*.163,1.)*(a*2-28)
		var u=fposmod(o.t*(1.08+(i%3)*.24)+i*.782+j*.72,1.)
		var f=maxf(0.,(u-.36)/.64)
		var drop=Vector2(x,edge*(1.-f*f))
		o.draw_circle(drop,1.+minf(u*3.,1.),Color(.79,.92,1.,wet*.86))
		o.draw_line(drop,drop-Vector2(0,11*f),Color(.82,.92,1.,wet*.66),1.6,true)
		if f>.84: o.oval(x,0,8*(f-.84)*6.,1.4,"dcf6ffc0")

static func crown(o,x,y,h,k,tint):
	var wind=o.t*1.65-(o.position.x+x)*.005+o.position.y*.003
	var sway=sin(wind)+.38*sin(wind*2.2)
	var color=Color(tint)
	var size=h*.005
	var pieces=[[-39,72,135],[32,74,138],[-13,104,142],[10,62,130]]
	if k==0: pieces=[[-32,70,128],[28,86,135],[4,118,110],[-7,62,124]]
	var lean=1. if posmod(int(o.position.x),7)<3 else -1.
	for i in 4:
		var a=pieces[i]
		var d=sin(wind-i*.57)
		var u=x+(a[0]*lean+sway*(2.+i)+d*3.)*size
		var v=y+(-a[1]+cos(wind*.9+i)*2.4)*size
		paint(o,(i+k)%3,2,u,v,a[2]*size,color.lightened(.12 if i==2 else 0.))
	if o.kind!="tree" or o.lite: return
	# 앞의 작은 잎 무리가 가지 사이 경계를 덮어 준다.
	for i in 5:
		var n=wind*.83+i*2.36
		var at=Vector2(x+size*(lean*sin(i*4.27)*53+sway*3),y+size*(-103-17*cos(i*2.9)+sin(n)*1.6))
		if i%2: paint(o,(i+k)%3,2,at.x,at.y+16,63+i%3*6,color.lightened(.08))
		if o.season==0 and k==0:
			for j in 4:
				var q=at+Vector2(16*cos(j+i*3),8*sin(j*4+i))
				for b in 5:
					o.draw_circle(q+Vector2.from_angle(b*TAU/5.)*2.2,1.95,Color("fff5ed"))
				o.draw_circle(q,1.25,Color("fcba6e"))
	for i in 6:
		var glint=sin(o.t*2.8+i*5.+wind)
		if glint>.55 and (o.rain>.1 or o.evening>.25 or o.glow_time>0.):
			var p=Vector2(x+sin(i*3.9)*64+sway*4,y-(93+i*14)*size)
			var a=Vector2.UP*5*(glint-.55)
			var b=Vector2.RIGHT*3*(glint-.55)
			o.draw_line(p-a,p+a,Color("fff9bf"),1.8,true)
			o.draw_line(p-b,p+b,Color.WHITE,1.8,true)
	if o.season in [0,2]:
		for i in 3:
			var u=fposmod(o.t*.27+i*.33+wind*.014,1.)
			o.piece("b_leaf",x-63+u*134,y+11-absf(sin(4.*PI*u))*14,6+absf(cos(u*15))*7,color,cos(u*14.))
	elif o.season==1: paint(o,3,2,x-31+sway*2,y+7,94)

static func greenway(o):
	for d in [-1,1]:
		for i in 9:
			var x=d*(288+i*241)
			if i%3!=1: paint(o,5,3,x,716,257)
			for j in 2:
				var y=747 if j==0 else 981
				paint(o,3,2,x+23*sin(i*4+j*5),y+13*cos(i*7),149+i%3*29)
		paint(o,0,3,d*407,765,183)
		paint(o,0,3,d*1635,762,158)
