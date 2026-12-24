extends "res://ink.gd"

static var ROAD
const CARS=preload("res://pixel/cars.png")
const LOCALS=preload("res://pixel/locals.png")
const SHOPS=preload("res://pixel/shops.png")
const HOMES=preload("res://pixel/homes.png")
const BLOCKS=preload("res://pixel/blocks.png")
const PROPS=preload("res://pixel/props.png")
const DETAILS=preload("res://pixel/details.png")
static var PAVING
const SKY=preload("res://pixel/sky.png")
const DETAILS_RECT=[
[68,11,152,244],[317,45,142,209],[581,11,122,245],[813,57,168,186],[1072,23,155,233],[1312,23,185,232],
[18,308,235,190],[290,351,199,127],[509,317,256,173],[796,298,202,201],[1061,286,171,210],[1289,317,232,167],
[21,534,220,226],[292,546,192,199],[571,528,138,234],[797,535,173,221],[1027,528,236,235],[1323,572,168,185],
[35,786,204,231],[277,786,223,230],[540,782,192,234],[763,821,221,174],[1008,802,269,196],[1314,785,205,227]]
const FACADES=[
 [1,0,254,265],[1,4,251,254],[0,3,262,252],[1,5,249,267],[0,0,262,277],[0,1,249,291],
 [0,2,253,269],[1,3,255,313],[1,2,249,253],[0,4,257,248],[2,0,260,274],[0,5,249,260],
 [2,2,251,309],[1,1,251,244],[2,3,260,260],[2,1,256,331],[2,4,271,276],[2,5,254,357]]
const CROPS=[
 [[31,14,457,489],[534,10,458,493],[1045,12,461,489],[19,518,465,491],[528,519,473,488],[1037,521,468,488]],
 [[43,11,453,483],[528,11,474,487],[1039,8,473,492],[28,525,452,485],[513,521,490,489],[1041,521,462,489]],
 [[40,60,432,443],[562,11,418,490],[1041,5,468,496],[17,550,463,458],[512,536,512,469],[1054,514,453,501]]]
const OBJECTS=[[38,38,451,466],[526,32,498,476],[1025,13,496,494],[23,521,472,479],[512,573,482,402],[1025,598,487,376]]
var kind=""
var data=[]
var rain=0.
var powder=0.
var season=2
var local_hour=16.5
var flying=false
var dark=0.0
var sun=-.4
var evening=0.0
var late=0.0

func c(value):
	if value==K: return Color("402340")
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
				draw_texture_rect(SKY,Rect2(i*1212-606,-808,-1212 if i%2 else 1212,808),false)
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
		"grove":
			for i in range(-12,13):
				var x=i*152
				if abs(x)>170 and abs(abs(x)-1040)>80:
					oval(x,-450,84,11,"57654b32")
					prop(3 if i%4 else 2,x,-450,170+sin(i)*25)
					detail(22,x,-443,51)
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
		"hero": animal(0,0,data[0],.3965,data[1],data[2],data[3],data[4])

func ground():
	if not ROAD:
		ROAD=Pixel.terrain(true)
		PAVING=Pixel.terrain(false)
	box(-3100,-2100,6200,4200,"e3a486")
	for x in range(-8,8):
		for y in range(-4,9):
			draw_texture_rect(PAVING,Rect2(x*384,y*256,384,256),false)
	for y in [-526,626]:
		for r in range(-6,6):
			draw_texture_rect(ROAD,Rect2(r*465,y-65,465,130),false)
		box(-2400,y-65,4800,130,"aa718344")
		for a in [-1,1]: line(-2350,y+a*65,2350,y+a*65,W,3)
		for x in [-1335,1160]:
			for i in 8:
				poly([x,y-62+i*16,x+32,y-62+i*16,x+24,y-46+i*16,x-8,y-46+i*16],W if i%2 else "efbb56")
	for x in [-1040,1040]:
		for r in range(-4,7): draw_texture_rect(ROAD,Rect2(x-60,r*328,120,328),false)
		box(x-60,-1024,120,3000,"aa718344")
		for y in range(-920,-400,100):
			for i in 3: line(x-49,y+i*8,x+49,y+i*8,"efdfce",1.5)
	for a in [-1,1]:
		box(-2400,122*a-8,4800,16,"e3a486",1,0,"887467")
		box(142*a-9,-1024,18,3100,"e3a486",1,0,"887467")
		for i in range(-33,34):
			line(i*70,122*a-8,i*70,122*a+8,"968b80",1.3)
			line(133*a,i*70,151*a,i*70,"968b80",1.3)
	for i in range(-6,6):
		draw_texture_rect(ROAD,Rect2(i*465,-114,465,228),false)
	for i in range(-4,7):
		draw_texture_rect(ROAD,Rect2(-133,i*328,266,328),false)
	var rng=RandomNumberGenerator.new()
	rng.seed=76
	for i in 110:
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
				for k in 2: line(j*78+3,-142*a-2+4*k,j*78+73,-142*a-2+4*k,"ffdf85",1.3)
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
	if j==7:
		for n in 8: line(-91+n*7,-82,-91+n*7,-49,"845c49",1.3)
		line(-95,-54,-37,-54,"825443",2)
	if j in [0,7,15]:
		draw_set_transform(Vector2(-72,7),sin(t*2)*.052)
		detail(6,0,0,48)
		draw_set_transform(Vector2.ZERO)
	if j==7:
		box(-30,-83,46,83,"285354",3)
		for n in 6: line(-25+7*n,-77,-25+7*n,-6,"54806b",2)
		box(4,-41,7,3,"ffdc91")
		box(-88,-15,41,14,"322441",2)
		for n in 5: line(-85+8*n,-14,-85+8*n,-2,"977973",2)
		box(41,-24,57,16,"a15348",2)
		for n in 6: line(46+n*9,-22,46+n*9,-10,"db835f",2)
		for x in [45,89]: box(x,-8,5,8,"5d3440")
		detail(7,-69,-h+28,23)
		prop(4,41,-h+26,33)
	if j==4:
		box(-97,-45,69,44,"bae7e9",2)
		box(-94,-42,63,10,"6593ac",1)
		txt(-62,-11,"아이스크림",12,K)
	if rain>.1:
		for i in 4:
			var fall=fposmod(t*130+i*77+position.x,105)
			box(i*64-104,-112+fall,2,7,"a2d5e5b6")
	if season==0 and j in [0,1,4,5,6,7,9]:
		for n in 15:
			var fx=-96+n*7
			var fy=-h*.565+sin(n*13)*5
			oval(fx,fy,6,4,"e9739e")
			box(fx-2,fy-4,5,5,"ffdae5")
	if season==1:
		for n in 13:
			var fx=-108+n*5
			var fy=-h*.83+sin(n*13)*5
			oval(fx,fy,9,6,"247860")
			oval(fx,fy-4,6,4,"76bc62")
	if season==3 or powder>.1:
		var roof=-h*.872
		for n in 12:
			box(-110+n*18,roof+sin(n*4)*2,20,4+floor(4*powder),"e4f2ff")
			if season==3:
				line(-102+n*18,roof,-102+n*18,roof+11,"493245",1)
				oval(-102+n*18,roof+11,3,4,["ff5a61","ffde66","62f5dd"][n%3])
	if j in [15,17]: prop(4,78,7,53)
	if j==2:
		detail(12,69,13,53)
		box(-35,-80,39,69,"fff5e326")
	if j==9:
		draw_set_transform(Vector2(-84,17),sin(t*2.1)*.031)
		detail(16,0,0,102)
		draw_set_transform(Vector2.ZERO)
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
	if j in [7,15,17] and dark>.15:
		for row in 2:
			for col in 3:
				var x=-74+col*73
				var y=-h*(.51+.205*row)
				if sin(position.x+col*4+row*37+floor(local_hour))>.16:
					draw_rect(Rect2(x-14,y-13,28,26),Color(1,.68,.22,dark*.65))
					line(x,y-13,x,y+13,K,1)
					glow(x,y,36,dark)
	if evening>.01:
		draw_rect(Rect2(-a,-h*.77,a*2,h*.74),Color(1,.48,.25,.055*evening))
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
		if j==13 and local_hour>=5 and local_hour<10: lit=.95
		if j==4 and fposmod(t,8.)<.22: lit*=.12
		if j!=9 and late>.2: draw_rect(Rect2(-a,-h*.39,2*a,h*.38),Color(.09,.09,.2,late*.63))
		if evening>.1:
			draw_colored_polygon(PackedVector2Array([Vector2(-86,-82),Vector2(-50,-82),Vector2(32,-7),Vector2(-11,-7)]),Color(1,.62,.28,.21*evening))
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
	box(44,-120,26,25,"ffda66",2)
	txt(57,-100,str(n),20)
	glow(0,-72,68,dark)

func tree():
	oval(sun*51,0,84,16,"50465a33")
	for i in 15: oval(sun*53+sin(i*32)*79,cos(i*53)*17,17,7,"57475813")
	var sway=snapped(sin(t*1.8+position.x),.33)
	draw_set_transform(Vector2.ZERO,sway*.014)
	prop(2 if int(position.y+position.x)%3 else 3,0,0,211)
	draw_set_transform(Vector2.ZERO,0)
	detail(21,15,6,31)

func cart():
	oval(0,0,106,11,"47394a3d")
	prop(1,0,0,190)
	detail(14,-90,4,56)
	detail(15,75,-59,27)
	for x in [-49,49]:
		glow(x,-111,43,.26+dark+.12*sin(t*3))
		if dark>.25: oval(x,-111,4,5,"fff8ab")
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
const CAR_CELLS=[[28,154,469,293],[551,157,432,290],[1037,154,472,293],[14,652,473,298],[540,664,444,286],[1036,623,483,327]]
const CAR_H=[88,81,91,93,82,95]
func car(index):
	var r=CAR_CELLS[index]
	var h=CAR_H[index]
	oval(0,0,70,10,"4d385738")
	image_cell(CARS,r,0,1,h*r[2]/float(r[3]),h)
	if rain>.1:
		for x in [-41,41]:
			for i in 7:
				var p=fposmod(t*2.8+i*.14,1.)
				box(x-p*35,2-52*p*(1.-p),4,3,"b5ddea95")
	if dark>.1:
		glow(62,-26,24,dark)
		draw_colored_polygon(PackedVector2Array([Vector2(62,-28),Vector2(168,-24),Vector2(172,7),Vector2(62,-18)]),Color(1,.88,.6,.15*dark))

func walker(index):
	var i=(int(t*7)+index)%4
	oval(0,0,25,6,"493b533d")
	image_cell(LOCALS,[384*i,341*index,384,341],0,0,110,97)

	if rain>.1:
		var color=["e55561","fad274","78c8cd"][index]
		line(21,-44,21,-98,K,4)
		poly([-25,-86,-18,-103,0,-115,21,-119,43,-113,58,-100,65,-86],color,3)
		path([-7,-86,0,-106,21,-119,38,-106,49,-86],"7b405876",2)
		box(19,-122,4,6,K)

func bird():
	var up=int(t*3)%6>1 or flying
	var dy=0 if up else 7
	oval(0,0,13,3,"38263748")
	box(-6,-6,2,6,"e67854")
	box(3,-6,2,6,"e67854")
	box(-13,-16,21,11,K)
	box(-17,-17,6,5,K)
	box(-11,-14,17,7,"a59bb5")
	box(-7,-12,10,4,"635578")
	box(2,-25+dy,13,13,K)
	box(4,-23+dy,9,9,"756486")
	box(9,-22+dy,3,3,"fff2bf")
	box(14,-18+dy,6,3,"ffa553")
	box(2,-15+dy,6,3,"4fb49a")
	if flying:
		var wing=-14+sin(t*17)*14
		poly([-8,-10,-21,wing-4,-8,wing,2,-10],"8f765e",1)