extends "res://ink.gd"

const ROAD=preload("res://art/road.png")
const CARS=preload("res://art/cars.png")
const LOCALS=preload("res://art/locals.png")
const SHOPS=preload("res://art/shops.png")
const HOMES=preload("res://art/homes.png")
const BLOCKS=preload("res://art/blocks.png")
const PROPS=preload("res://art/props.png")
const DETAILS=preload("res://art/details.png")
const PAVING=preload("res://art/paving.png")
const SKY=preload("res://art/sky.png")
const DETAILS_RECT=[
[79,13,149,243],[331,39,146,217],[587,6,122,251],[816,42,163,212],[1071,14,160,245],[1310,13,202,251],
[12,290,252,212],[278,325,225,160],[521,303,244,189],[792,287,217,218],[1064,280,169,224],[1288,307,242,187],
[30,526,200,239],[280,537,205,219],[571,517,134,252],[783,530,197,237],[1013,515,263,251],[1311,551,185,208],
[18,790,223,215],[268,806,243,200],[522,782,216,234],[749,782,244,228],[1016,811,261,194],[1320,776,200,237]]
const FACADES=[
 [1,0,254,265],[1,4,251,254],[0,3,262,252],[1,5,249,267],[0,0,262,277],[0,1,249,291],
 [0,2,253,269],[1,3,255,313],[1,2,249,253],[0,4,257,248],[2,0,260,274],[0,5,249,260],
 [2,2,251,309],[1,1,251,244],[2,3,260,260],[2,1,256,331],[2,4,271,276],[2,5,254,357]]
const CROPS=[
 [[21,7,461,501],[528,8,461,499],[1042,6,462,501],[36,517,460,496],[526,522,466,493],[1030,521,484,492]],
 [[29,5,452,486],[528,5,476,503],[1042,4,459,486],[20,518,471,483],[525,518,484,485],[1041,516,473,490]],
 [[31,3,447,506],[545,3,443,506],[1036,3,488,506],[19,550,473,457],[514,524,508,480],[1053,532,470,480]]]
const OBJECTS=[[48,24,429,463],[532,25,459,483],[1036,7,482,496],[12,518,490,487],[512,543,493,421],[1024,576,496,373]]
var kind=""
var data=[]
var dark=0.0
var sun=-.4
var evening=0.0
var late=0.0

func c(value):
	if value==K and kind!="hero": return Color("665b54")
	return super.c(value)

func detail(id,x,y,h):
	var src=DETAILS_RECT[id]
	image_cell(DETAILS,src,x,y,h*src[2]/float(src[3]),h)

func prop(id,x,y,h):
	var src=OBJECTS[id]
	image_cell(PROPS,src,x,y,h*src[2]/float(src[3]),h)

func _draw():
	match kind:
		"sky":
			for i in range(-2,3):
				draw_texture_rect(SKY,Rect2(i*2100-1050,-700,-2100 if i%2 else 2100,700),false)
		"boundary":
			box(-2450,-72,4900,74,"8c8072")
			box(-2450,-67,4900,63,"f5e5c8",1)
			for i in range(-25,26):
				if abs(i)>1 and i%3!=0: prop(3 if i%2 else 2,i*96,-27,120+sin(i)*29)
				detail(22,i*96,0,68)
				if i%3==0: detail(21,i*96-40,4,36)
			oval(0,-1,119,5,"73534734")
			box(-54,-59,108,27,"43749a",2,4)
			txt(0,-40,"대흥로",20,W)
		"street": ground()
		"sign":
			box(-3,-88,6,88,"949291",1.3)
			box(-53,-98,106,26,"43749a",1,5)
			box(-51,-96,102,22,"00000000",1,4,W)
			txt(0,-80,data[0],15,W)
		"station": station(data[0])
		"shop": shop(data[0],data[1])
		"tree": tree()
		"cart": cart()
		"pole": pole()
		"detail":
			oval(0,0,data[1]*.35,5,"59485b35")
			detail(data[0],0,0,data[1])
		"car": car(data[0])
		"walker":
			draw_set_transform(Vector2.ZERO,0,Vector2(.78,.78))
			walker(data[0])
		"bird": bird()
		"hero": animal(0,0,data[0],.57,data[1],data[2],data[3],data[4])

func ground():
	box(-3100,-2100,6200,4200,"ddd5c6")
	for x in range(-4,4):
		for y in range(-2,5):
			draw_texture_rect(PAVING,Rect2(x*768,y*512,768,512),false)
	for y in [-526,626]:
		for r in range(-6,6):
			draw_texture_rect(ROAD,Rect2(r*465,y-65,465,130),false)
		box(-2400,y-65,4800,130,"b8ada399")
		for a in [-1,1]: line(-2350,y+a*65,2350,y+a*65,W,3)
		for x in [-1335,1160]:
			for i in 8:
				poly([x,y-62+i*16,x+32,y-62+i*16,x+24,y-46+i*16,x-8,y-46+i*16],W if i%2 else "efbb56")
	for i in range(-12,13):
		var x=i*152
		if abs(x)>170 and abs(abs(x)-1040)>80:
			oval(x,-450,84,11,"57654b32")
			prop(3 if i%4 else 2,x,-450,139+sin(i)*25)
			detail(22,x,-443,51)
	for x in [-1040,1040]:
		for r in range(-4,7): draw_texture_rect(ROAD,Rect2(x-60,r*328,120,328),false)
		box(x-60,-1024,120,3000,"bdaea699")
		for y in range(-920,-400,100):
			for i in 3: line(x-49,y+i*8,x+49,y+i*8,"efdfce",1.5)
	for a in [-1,1]:
		box(-2400,122*a-8,4800,16,"ddd5c6",1,0,"887467")
		box(142*a-9,-1024,18,3100,"ddd5c6",1,0,"887467")
		for i in range(-33,34):
			line(i*70,122*a-8,i*70,122*a+8,"968b80",1.3)
			line(133*a,i*70,151*a,i*70,"968b80",1.3)
	for i in range(-6,6):
		draw_texture_rect(ROAD,Rect2(i*465,-114,465,228),false)
	for i in range(-4,7):
		draw_texture_rect(ROAD,Rect2(-133,i*328,266,328),false)
	var rng=RandomNumberGenerator.new()
	rng.seed=76
	for i in 420:
		var x=rng.randf_range(-1800,1800)
		var y=rng.randf_range(-980,1100)
		if i%2: y*=.10
		else: x*=.067
		oval(x,y,rng.randf_range(1,6),.83,"fff6d721" if i%3 else "665b5429")
	for x in [-1185,-686,-219,549,1162]:
		path([x,101,x+12,86,x+9,81,x+17,77,x+12,62,x+39,48],"635a677b",1.1)
		path([x+17,77,x+36,79,x+47,71],"635a6766",.9)
		oval(x+187,-49,18,10,"605b61",1)
		oval(x+187,-49,15,8,"8b8181",1)
		for n in 4: line(x+179,-53+n*3,x+195,-53+n*3,"5c585b",1.3)
	for a in [-1,1]:
		for b in [-1,1]:
			line(a*198,b*4,2000*a,b*4,"ffd376",3)
			line(b*5,a*185,b*5,1024*a,"ffd376",3)
			for i in 24:
				line((240+i*76)*a,56*b,(270+i*76)*a,56*b,"ddd5c5",3)
				if i<11: line(68*b,(222+i*76)*a,68*b,(254+i*76)*a,"ddd5c5",3)
		for i in 11:
			box(a*167-22,-103+i*19,44,11,"fff2d8")
			box(-116+i*22,a*145-18,13,36,"fff2d8")
		for j in range(-19,20):
			if abs(j*78+37)>155:
				box(j*78,-142*a-5,76,10,"edb94d")
				for k in 2: line(j*78+3,-142*a-2+4*k,j*78+73,-142*a-2+4*k,"ffe595",1.3)
		for x in [-385,400]:
			for k in 6:
				box(x-11,152*a+k*a*12,22,11,"efbc52")
				for d in 3: oval(x-7+7*d,157*a+k*a*12,1.8,1.4,"ffe7a0")
	for x in [-1340,-748,740,1290]:
		for y in [119,-151]:
			box(x,y,69,32,"606067",2)
			for i in 6: line(x+6+i*11,y+4,x+6+i*11,y+27,"aba6a1",3)
	for x in [-212,212]:
		for y in [-158,179]:
			oval(x+9,y,20,6,"48323b33")
			box(x-4,y-84,8,84,"565562",2)
			box(x-18,y-114,36,46,"3e4046",2,6)
			oval(x,y-101,8,8,"ff7353")
			oval(x,y-81,8,8,"598e73")

	for x in [-1420,-1128,-831,-455,315,723,1228,1488]:
		for y in [-252,453,-693,870]:
			oval(x,y,53,6,"70855656")
			detail(21,x-20,y+8,27)
			brush([x+14,y+13,x+34,y+10,x+81,y+14,x+57,y+21,x+21,y+20],"79a49450",0)
			line(x+34,y+16,x+55,y+15,"fff9e7b0",1.8)
	for i in 270:
		var x=sin(i*37.3)*1650
		var y=cos(i*19.73)*974
		if abs(x)>160 and abs(y)>140:
			poly([x,y,x-6,y-2,x-4,y-5,x,y-4,x+3,y-6,x+6,y-3],["c88069","e5aa4f","f5ca47"][i%3])
			line(x,y,x+2,y+3,"ad8456",1)
	# Retaining wall and planted edge along the western greenway.
	for a in [-1,1]:
		box(a*1710-105,-1024,210,2300,"8ca782")
		for i in 21:
			prop(3 if i%3 else 2,a*(1687+i%2*42),i*111-810,174)
			detail(22,a*1612,i*111-782,66)
	for i in 20: prop(3,-1620+i*174,1145,178)

func glow(x,y,r,power):
	if power<=.01: return
	for i in range(1,6):
		draw_circle(Vector2(x,y),r*i*.2,Color(1,.78,.36,power*.092))

func shop(_title,j):
	var f=FACADES[j]
	var w=f[2]
	var h=f[3]
	var a=w*.46
	var dx=sun*78
	poly([-a,0,a,0,a+dx,26,-a+dx,26],"64576b32")
	oval(0,0,a,8,"59465435")
	image_cell([SHOPS,HOMES,BLOCKS][f[0]],CROPS[f[0]][f[1]],0,0,w,h)
	if j==16:
		box(-40,-h*.343,80,14,"efdfc7")
		txt(0,-h*.343+11,"서강 교정",12)
	if j==7:
		for n in 8: line(-91+n*7,-82,-91+n*7,-49,"845c49",1.3)
		line(-95,-54,-37,-54,"825443",2)
	if j in [0,7,15]: detail(6,-72,7,48)
	if j in [7,15,17]: prop(4,78,7,53)
	if j==2:
		detail(12,69,13,53)
		box(-35,-80,39,69,"fff5e326")
	if j==9: detail(16,-84,17,102)
	if j==4: detail(13,98,7,38)
	if j==5: detail(20,99,7,47)
	if j==6:
		prop(5,73,9,53)
		box(76,-87,26,35,"fff2d8",1)
		oval(89,-73,9,10,"60483f")
		oval(89,-70,6,7,"fbd9b5")
		for x in [86,91]: oval(x,-71,1,1,K)
		line(81,-58,97,-58,"c88069",2)
	if j==8: detail(9,82,7,43)
	if j==1:
		detail(22,-46,3,48)
		box(62,-52,26,18,"bab2a2",1,3)
		box(68,-44,14,8,"534843")
		oval(72,-39,3,2,W)
		box(81,-71,21,30,"4c594b",2,1,"b9946b")
		for r in 4: line(84,-65+r*5,98-r%2*4,-65+r*5,W,1)
	if j==3: detail(11,91,4,34)
	if j==13: detail(17,-89,8,29)
	if j==10: detail(4,-93,9,54)
	if j==12: detail(7,82,7,33)
	if j==17: detail(18,66,-h+22,46)
	if j==15: detail(19,-62,-h+33,53)
	if j==0:
		detail(8,78,8,43)
		for x in [-72,-37]:
			poly([x,-86,x-14,-77,x-12,-31,x+13,-32,x+14,-75],"fffcf751",1,"ecddd6")
			line(x-6,-72,x-9,-40,"ffffff85",2)
	if j==14: detail(10,97,6,48)
	if evening>.01:
		draw_rect(Rect2(-a,-h*.77,a*2,h*.74),Color(1,.48,.25,.15*evening))
	if j in [0,1,2,3,4,5,6,8,9,10,11,13,15]:
		var xx=53 if j%2 else -53
		var yy=-h*(.69 if j in [4,5,6] else .67)
		var flicker=.5+.5*sin(floor(t*5)+position.x)
		draw_rect(Rect2(xx-22,yy-15,44,31),Color(.62,.83,1,.1+dark*flicker*.29))
		var cloud=xx+fposmod(t*1.4+j*8,28)-13
		oval(cloud,yy-8,7,2,"fffaf432")
		oval(cloud-2,yy-10,3,2,"fffaf432")
		poly([xx+2,yy-15,xx+20,yy-15,xx,yy+16,xx-13,yy+16],"fffbea32")
		if j%3!=0:
			var nx=xx+sin(t*.7+j)*13
			oval(nx,yy-2,5,6,"45374889")
			oval(nx,yy+10,8,6,"45374889")
		var lit=dark*(1.0-late*.96) if j!=9 else dark
		draw_rect(Rect2(-xx-20,yy-16,42,32),Color(1,.82,.39,lit*.55))
		line(-xx,yy-16,-xx,yy+16,"67534778",1.4)
		glow(-xx,yy,48,lit)
		if j!=15:
			glow(0,-h*.46,94,lit*.78)
			draw_rect(Rect2(-54,-h*.3,91,2),Color(1,.94,.68,lit*.72))
			poly([5,-h*.32,40,-h*.32,-6,-17,-24,-17],"fffbdf20")
			if j==9: glow(3,-44,114,dark)

func station(n):
	oval(0,-1,105,8,"56465243")
	prop(0,0,0,168)
	box(34,-121,28,25,"ffda66",1,4)
	txt(48,-101,str(n),22)
	glow(0,-72,68,dark)

func tree():
	oval(sun*51,0,84,16,"50465a33")
	for i in 15: oval(sun*53+sin(i*32)*79,cos(i*53)*17,17,7,"57475813")
	var sway=sin(t*1.8+position.x)
	draw_set_transform(Vector2.ZERO,sway*.014)
	prop(2 if int(position.y+position.x)%3 else 3,0,0,211)
	draw_set_transform(Vector2.ZERO,0)
	detail(21,15,6,31)

func cart():
	oval(0,0,106,11,"47394a3d")
	prop(1,0,0,190)
	detail(14,-90,4,56)
	detail(15,75,-59,27)
	for x in [-49,49]: glow(x,-111,43,.34+dark)
func pole():
	box(-6,-213,12,215,"92877a",3)
	for i in 4: line(-5,-17-i*12,5,-29-i*12,"ffbc48",5)
	box(-32,-201,67,6,"755852",2)
	for i in 2:
		var pts=[]
		for k in 25:
			pts.append(k*24)
			pts.append(-201+sin(PI*k/24)*(42+i*11)+i*8)
		path(pts,"443c43",2)
	line(0,-178,45,-178,K,6)
	box(28,-179,34,13,"fff0ac",3,6)

	box(-6,-89,12,24,"f9eddb",1)
	for i in 4: line(-4,-86+i*5,4,-86+i*5,"a94e35" if i==0 else "918270",1)
	glow(44,-168,91,dark)
func car(index):
	var cells=[[27,159,472,250],[570,178,394,231],[1042,151,463,257],[32,653,453,277],[548,668,427,261],[1037,633,484,298]]
	var r=cells[index]
	var h=[80,72,83,86,77,89][index]
	oval(0,0,70,10,"4d385738")
	image_cell(CARS,r,0,1,h*r[2]/float(r[3]),h)
	if dark>.1:
		glow(62,-26,24,dark)
		draw_colored_polygon(PackedVector2Array([Vector2(62,-28),Vector2(168,-24),Vector2(172,7),Vector2(62,-18)]),Color(1,.88,.6,.15*dark))

func walker(index):
	var i=(int(t*7)+index)%4
	oval(0,0,25,6,"493b533d")
	image_cell(LOCALS,[362*i,362*index,362,362],0,0,97,97)

func bird():
	oval(0,-2,13,4,"50374348")
	oval(0,-10,13,9,"89869d",2)
	oval(10,-18,7,8,"737188",2)
	oval(11,-20,2,2,K)
	poly([16,-19,23,-16,16,-14],"ffc442",1)
