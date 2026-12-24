extends "res://ink.gd"

static var ROAD
static var PAVING
const SKY=preload("res://pixel/sky.png")
const FACADES=[
 [1,0,254,265],[1,4,251,254],[0,3,262,252],[1,5,249,267],[0,0,262,277],[0,1,249,291],
 [0,2,253,269],[1,3,255,313],[1,2,249,253],[0,4,257,248],[2,0,260,274],[0,5,249,260],
 [2,2,251,309],[1,1,251,244],[2,3,260,260],[2,1,256,331],[2,4,271,276],[2,5,254,357],[0,0,262,236],[0,0,256,338]]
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
	sized("det%d"%id,x,y,h)

func prop(id,x,y,h):
	sized("prop%d"%id,x,y,h)

func _draw():
	match kind:
		"sky":
			for i in range(-2,3):
				draw_texture_rect(SKY,Rect2(i*1212-606,-808,-1212 if i%2 else 1212,808),false)
		"boundary":
			for i in range(-19,20): cell("tower%d"%posmod(i*5+int(i/3),3),i*127+sin(i*7)*9,-58)
			box(-2450,-72,4900,74,"8c8072")
			box(-2450,-67,4900,63,"f5e5c8",1)
			for i in range(-25,26):
				if abs(i)>1 and i%3!=0: sized("pine",i*96,-27,150)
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
					if i%3==0: sized("pine",x,-450,190)
					else: prop(3 if i%4 else 2,x,-450,170+sin(i)*25)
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
		"ladies": 
			oval(0,0,56,7,"493b533d")
			strip(4+int(t*1.4)%2*2,7,120)
		"keeper":
			oval(0,0,24,6,"493b533d")
			strip(8+int(t*.8)%2,6,72)
		"cat":
			oval(0,0,18,4,"493b533d")
			var nap=fposmod(t,5.)
			draw_texture_rect_region(CAST,Rect2(-24/GRID,-38/GRID,48/GRID,40/GRID),Rect2((6+(2 if nap>4.7 else int(t*2)%2))*CW,8*CH,48,40))
		"post":
			box(-5,-228,10,230,"a8a29a",2,0,"60464a")
			cell("trafo",0,-196)
			for i in 4: line(-4,-17-i*12,4,-29-i*12,"e3b04f",5)
		"walker":
			walker(data[0])
		"bird": bird()
		"hero": animal(0,0,data[0],1.0/GRID,data[1],data[2],data[3],data[4])

func ground():
	if not ROAD:
		ROAD=Pixel.terrain(true)
		PAVING=Pixel.terrain(false)
	box(-3100,-2100,6200,4200,"c6ab98")
	for x in range(-15,15):
		for y in range(-10,15):
			draw_texture_rect(PAVING,Rect2(x*168,y*112,168,112),false)
	for y in [-526,626]:
		draw_texture_rect(ROAD,Rect2(-2400,y-65,4800,130),true)
		for a in [-1,1]: line(-2350,y+a*65,2350,y+a*65,W,3)
		for x in [-1335,1160]:
			for i in 8:
				poly([x,y-62+i*16,x+32,y-62+i*16,x+24,y-46+i*16,x-8,y-46+i*16],W if i%2 else "efbb56")
	for x in [-1040,1040]:
		box(x-68,-1024,136,3000,"b98d78")
		box(x-60,-1024,120,3000,"d8c3b4")
		for i in 38:
			line(x-60,-1000+i*76,x+60,-1000+i*76,"c4aa9c",2)
		line(x,-1024,x,1976,"c4aa9c",2)
		for y in range(-920,-400,100):
			for i in 3: line(x-49,y+i*8,x+49,y+i*8,"efdfce",1.5)
	for a in [-1,1]:
		box(-2400,122*a-8,4800,16,"c6ab98",1,0,"887467")
		box(142*a-9,-1024,18,3100,"c6ab98",1,0,"887467")
		for i in range(-33,34):
			line(i*70,122*a-8,i*70,122*a+8,"968b80",1.3)
			line(133*a,i*70,151*a,i*70,"968b80",1.3)
	for i in range(-15,15):
		for j in 3:
			var tall=112 if j<2 else 4
			draw_texture_rect_region(ROAD,Rect2(i*168,-114+j*112,168,tall),Rect2(0,0,144,tall*GRID))
	for i in range(-10,18):
		for j in 2: draw_texture_rect_region(ROAD,Rect2(-133+j*168,i*112,168 if j==0 else 98,112),Rect2(0,0,144 if j==0 else 84,96))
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
		box(a*1710-115,-1024,210,2300,"a7ad8a")
	# 경의선숲길 산책로와 남쪽 방음벽
	for a in [-1,1]:
		box(a*1700-34,-1024,68,2300,"a9a7a4")
		for i in 34: line(a*1700-34,i*68-1010,a*1700+34,i*68-1010,"9a9896",2)
		for y in [-683,-250,443,863]: cell("shop19",a*1962,y)
		for i in 20:
			var px=a*1700+[-74,74][i%2]+sin(i*3)*10
			var py=i*112-760
			if absf(py)<150: continue
			oval(px,py,30,5,"59485b35")
			sized("pine",px,py,[236,190][int(i/2)%2])
			sized("det21",px+22,py+6,31)
	for i in 24: sized("pine",-1960+i*170+sin(i*5)*30,1122,[236,190][i%2])
	for i in 45: cell("barrier",-2150+i*98,1136)
	# 차도 제한속도 글씨
	for x in [-900,640]:
		oval(x,58,34,17,"f4efe2")
		oval(x,58,28,13,"8d8b92")
		txt(x,66,"30",20,"f4efe2")

func shop(_title,j):
	var f=FACADES[j]
	var w=f[2]
	var h=f[3]
	var a=w*.46
	var dx=sun*78
	poly([-a,0,a,0,a+dx,26,-a+dx,26],"64576b32")
	oval(0,0,a,8,"59465435")
	cell("shop%d"%j,0,0)
	if j==7:
		for n in 8: line(-91+n*7,-82,-91+n*7,-49,"845c49",1.3)
		line(-95,-54,-37,-54,"825443",2)
	if j in [0,7,15]:
		draw_set_transform(Vector2(-72,7),sin(t*2)*.052)
		detail(6,0,0,48)
		draw_set_transform(Vector2.ZERO)
	if j==7:
		box(-88,-15,41,14,"322441",2)
		for n in 5: line(-85+8*n,-14,-85+8*n,-2,"977973",2)
		box(41,-24,57,16,"a15348",2)
		for n in 6: line(46+n*9,-22,46+n*9,-10,"db835f",2)
		for x in [45,89]: box(x,-8,5,8,"5d3440")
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
		if j!=15:
			draw_rect(Rect2(-54,-h*.3,91,2),Color(1,.94,.68,lit*.72))
			poly([5,-h*.32,40,-h*.32,-6,-17,-24,-17],"fffbdf20")

func station(n):
	oval(0,-1,105,8,"56465243")
	prop(0,0,0,150)
	box(42,-108,26,25,"ffda66",2)
	txt(55,-88,str(n),20)

func tree():
	oval(sun*51,0,84,16,"50465a33")
	for i in 15: oval(sun*53+sin(i*32)*79,cos(i*53)*17,17,7,"57475813")
	var sway=snapped(sin(t*1.8+position.x),.33)
	draw_set_transform(Vector2.ZERO,sway*.014)
	if season==3: cell("plane",0,0)
	else: prop(2 if int(position.y+position.x)%3 else 3,0,0,211)
	draw_set_transform(Vector2.ZERO,0)
	detail(21,15,6,31)

func cart():
	oval(0,0,106,11,"47394a3d")
	prop(1,0,0,158)
	detail(14,-82,4,56)
	detail(15,66,-48,27)
	for x in [-49,49]:
		if dark>.25: oval(x*.84,-92,4,5,"fff8ab")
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
func car(index):
	oval(0,0,64,9,"4d385738")
	cell("car%d"%index,0,1)
	if rain>.1:
		for x in [-41,41]:
			for i in 7:
				var p=fposmod(t*2.8+i*.14,1.)
				box(x-p*35,2-52*p*(1.-p),4,3,"b5ddea95")
	if dark>.1:
		draw_colored_polygon(PackedVector2Array([Vector2(62,-28),Vector2(168,-24),Vector2(172,7),Vector2(62,-18)]),Color(1,.88,.6,.15*dark))

# 서 있는 주민: 인물 그림판에서 칸 하나를 바닥 중앙에 맞춰 그린다.
func strip(col,row,w):
	image_cell(CAST,[col*CW,row*CH,w,CH],0,3/GRID,w/GRID,CH/GRID)

func walker(index):
	var i=(int(t*7)+index)%4
	oval(0,0,20,5,"493b533d")
	image_cell(CAST,[CW*(i+(4 if index==1 else 0)),CH*(7 if index==2 else 6),CW,CH],0,3/GRID,CW/GRID,CH/GRID)

	if rain>.1:
		draw_texture_rect_region(CAST,Rect2(-26/GRID,-100/GRID,84/GRID,78/GRID),Rect2(((index+2)%3)*144,CH*8,84,78))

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