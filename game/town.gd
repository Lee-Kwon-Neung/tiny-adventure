extends "res://ink.gd"
const Places=preload("res://places.gd")
var glow_time=0.
const StreetArt=preload("res://street_art.gd")
const Climb=preload("res://climb.gd")

const ROAD=preload("res://toon/road.png")
const PAVING=preload("res://toon/paving.png")
const SKY=preload("res://toon/title.png")
const FACADES=[
 [1,0,254,265],[1,4,251,254],[0,3,262,252],[1,5,249,267],[0,0,262,277],[0,1,249,291],
 [0,2,253,269],[1,3,255,313],[1,2,249,253],[0,4,257,248],[2,0,260,274],[0,5,249,260],
 [2,2,251,309],[1,1,251,244],[2,3,260,260],[2,1,256,331],[2,4,271,276],[2,5,254,357],[0,0,262,236],[0,0,256,338],[0,0,262,330],
 [0,0,262,272],[0,0,258,286],[0,0,252,280],[0,0,256,278],[0,0,252,262],[0,0,264,452],[0,0,258,284],[0,0,262,356],[0,0,250,338],[0,0,256,296],[0,0,262,372],[0,0,268,322],[0,0,262,264],[0,0,262,270]]
# 지금 마을. street.gd가 바꾼다.
static var place=0
static var hall=false
static var lite=false       # 느린 기기: 유리 반사와 옆벽 창을 뺀다
var step=0
var kind=""
var data=[]
var rain=0.
var powder=0.
var season=2
var local_hour=16.5
var flying=false
var dark=0.0
var sun=-.4
var view_shift=0.
var passing=[]
var setback=38.
var opposite=-1
var evening=0.0
var late=0.0
# 만졌을 때 잠깐 바뀌는 모습과 인사
var act=""
var act_until=0.0
var bow=-9.0

func c(value):
	if value==K: return Color("382838")
	var col=super.c(value)
	# 바닥 색도 가게처럼 맑은 파스텔로
	return col.lerp(Color(1,.99,.96,col.a),.3) if kind in ["street","base"] and col.a>.9 else col

func detail(id,x,y,h):
	sized("det%d"%id,x,y,h)

func prop(id,x,y,h):
	sized("prop%d"%id,x,y,h)

const CASTERS=["tree","npc","walker","actor","ladies","keeper","worker","thing","lamp","cart","detail","car","hero","toby","stairs","cat","post","sign"]
# 주인공 그림자는 animal()이 따로 그린다
func kind_casts(): return kind!="hero"
func _draw():
	casts=kind in CASTERS and not hall
	match kind:
		"sky":
			heaven(Rect2(-2150,-805,4300,808),local_hour,rain,15,1.)
			if rain<.65:
				for i in 8:
					var x=fposmod(t*(6+i%3)+i*643,4500)-2250
					Places.paint(self,5,2,x,-370+sin(i*31+t*.09)*84,320+sin(i*45+t*.16)*71,Color(1.,.92,.91,.5))
		"boundary":
			for j in 3:
				draw_set_transform(Vector2(view_shift*(.49-.127*j),0))
				var ridge=PackedVector2Array([Vector2(-2470,0)])
				for i in range(-82,83):
					var y=-350.+40.*j+45.*sin(i*.18+j)+14.*sin(i*.45+j*.75)+5.*sin(i*2.13)
					ridge.append(Vector2(i*30.,y))
				ridge.append(Vector2(2470,0))
				draw_colored_polygon(ridge,Color(["d9c5c8","b2afbe","8799a6"][j]))
			draw_set_transform(Vector2.ZERO)
			Places.skyline(self)
			draw_set_transform(Vector2(view_shift*.115,0))
			for i in range(-19,20): cell("tower%d"%posmod(i*5+int(i/3),3),i*127+sin(i*7)*9,-58)
			draw_set_transform(Vector2.ZERO)
			box(-2450,-72,4900,74,"8c8072")
			box(-2450,-67,4900,63,"cfc6b6",1)
			for i in range(-25,26):
				if abs(i)>1 and i%3!=0: sized("pine",i*96,-27,150)
			for i in range(-21,22): cell("fence",i*114,2)
			box(-54,-59,108,27,"43749a",2,4)
			txt(0,-40,["대흥로","장미길"][place],20,W)
		"base":
			if hall: station_hall()
			else: base()
		"street":
			if hall: pass
			elif place==0: ground()
			else: ground2()
		"gate": gate()
		"water": draw_rect(Rect2(-2400,872,4800,136),Color(1,1,1,.8))
		"metro": metro()
		"metrodoor": metro_doors()
		"flight": flight(data[0])
		"flightrail":
			var line_=Climb.HALL if data[0]=="hall" else Climb.OUT
			rail(line_[0]-position+Vector2(0,20),line_[1]-position+Vector2(0,20),Climb.STEPS[data[0]],"6f9fc0")
		"bigbus": big_bus()
		"busleaf": bus_leaf()
		"psd": psd()
		"hang":
			cell("hang7" if place else "hang6",0,0)
		"worker":
			oval(8,0,30,6,"493b533d")
			image_cell(CAST2,[CW*(int(t*8)%8),CH*(8+data[0]),CW,CH],8,3/GRID,CW/GRID,CH/GRID)
		"grove":
			for i in range(-20,21):
				var fx=i*114
				if absf(fx)>190 and (absf(absf(fx)-1040)>125 if place==0 else (absf(fx-1040)>125 and absf(fx+676)>150)): cell("fence",fx,-441)
			for i in range(-12,13):
				var x=i*152
				if abs(x)>170 and (abs(abs(x)-1040)>80 if place==0 else (abs(x-1040)>80 and abs(x+682)>150)):
					oval(x,-450,84,11,"57654b32")
					if i%3==0: sized("pine",x,-450,190)
					else: street_tree(x,-450,211 if i%2 else 122,absi(i)%2)
		"bank":
			if place==1:
				for i in range(-22,23): cell("canola",i*102,-8+sin(i*3)*5)
				for i in range(-16,17):
					if absf(i*140)>170: street_tree(i*140+sin(i*5)*20,104,122,absi(i)%2)
				for i in range(-22,23): cell("rosebed",i*106,52)
				return
			# 경의선숲길 남쪽 가장자리: 소나무와 낮은 담, 그 너머 독막로 쪽 집들
			for i in range(-14,15):
				var x=i*150+sin(i*5)*26
				if absf(x)>190: sized("pine",x,sin(i*3)*8,150)
			for i in range(-21,22):
				if absf(i*98)>170: cell("hedge",i*98,12)
		"lamp":
			oval(0,0,14,4,"3f4a3a40")
			cell("lamp",0,0)
			if powder>.1 or season==3: oval(0,-118,10,2+powder*3,"fdf9f5")
		"stairs":
			cell("stairs",0,0)
		"myhome":
			oval(0,-2,128,9,"493b533d")
			shop("",17)
			# 다른 빌라와 헷갈리지 않게: 주황 문, 문패, 현관등
			box(-20,-34,40,33,"f08a58",2,1)
			box(-13,-29,26,14,"ffe7ae" if dark>.3 else "cfe6ec",1.6,1)
			line(0,-29,0,-15,K,1.2)
			oval(14,-10,1.8,1.8,"ffe08a",1)
			box(-23,-1,46,4,"c0705c",1.2,1)
			line(47,0,47,-30,"8a6f52",3)
			box(27,-46,40,19,"fff6dc",1.8,3)
			txt(47,-32,"우리집",11,"b34f4a")
			box(-46,-27,15,12,"d9573f",1.6,2)
			line(-44,-21,-33,-21,K,1.2)
			line(-38,-15,-38,0,K,2)
			oval(0,-39,4,3,"ffe7ae",1.4)
		"npc":
			oval(0,0,20,5,"493b533d")
			image_cell(CAST,[CW*step,CH*(12+data[0]),CW,CH],0,3/GRID,CW/GRID,CH/GRID)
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
			strip(int(t*1.4)%2*2,13,120)
		"keeper":
			oval(0,0,24,6,"493b533d")
			if act_until>t: strip(6 if act=="wake" else 7,14,72)
			else:
				strip(8+int(t*.8)%2,10,72)
				if season!=3 and fposmod(t+2.7,8.)<5.6: StreetArt.hand_fan(self)
		"cat":
			oval(0,0,18,4,"493b533d")
			drape(CAST,Rect2(-24/GRID,-38/GRID,48/GRID,40/GRID),Rect2(4*CW*HD,13*CH*HD,48*HD,40*HD))
			if act_until<=t and StreetArt.nap(self): return
			var nap=fposmod(t,5.)
			draw_texture_rect_region(CAST,Rect2(-24/GRID,-38/GRID,48/GRID,40/GRID),Rect2((4+({"belly":3,"startle":4}.get(act,5) if act_until>t else (2 if nap>4.7 else int(t*2)%2)))*CW*HD,13*CH*HD,48*HD,40*HD))
		"actor":
			var step=int(t*12)%8 if data[1] else 0
			var how=data[2] if data.size()>2 else "folk"
			if how=="bus":
				oval(0,0,88,9,"4d385738")
				cell("car3",0,1)
			elif how=="cat":
				oval(0,0,18,4,"493b533d")
				draw_texture_rect_region(CAST,Rect2(-24/GRID,-38/GRID,48/GRID,40/GRID),Rect2((4+(int(t*7)%2 if data[1] else 2))*CW*HD,13*CH*HD,48*HD,40*HD))
			else:
				oval(0,0,20,5,"493b533d")
				if data[0]==19: step=int(t*14)%4+(4 if how=="fish" else 0) if data[1] else (4 if how=="fish" else 0)
				image_cell(CAST,[CW*step,CH*data[0],CW,CH],0,3/GRID,CW/GRID,CH/GRID)
		"bloom":
			# 행복이 번지면 길가에 꽃이 핀다.
			for i in int(powder)*6:
				var x=sin(i*37.3)*1540
				var y=[-128,-210,136,505,742,770,896,545][i%8]+sin(i*7.1)*6
				if absf(x)<172 or (absf(absf(x)-1040)<80 and y<700): continue
				var col=["f6a9bd","ffd257","fffaf0","c6a0dc","f59a5c"][i%5] if season!=3 else ["ffffff","d8e8f6"][i%2]
				line(x,y,x,y-9,"7f9f62",2)
				for a in [[-4,-10],[4,-10],[0,-14],[0,-6]]: oval(x+a[0],y+a[1],3.4,3.2,col)
				oval(x,y-10,2.4,2.2,"e8925a" if i%5!=4 else "fff0b0")
		"thing":
			match data[0]:
				"pass": turnstile()
				"gymsign": cell("gymsign",0,-104)
				_: cell(data[0],0,0)
		"post":
			box(-5,-228,10,230,"a8a29a",2,0,"60464a")
			cell("trafo",0,-196)
			for i in 4: line(-4,-17-i*12,4,-29-i*12,"e3b04f",5)
		"walker":
			walker(data[0])
		"bird": bird()
		"tracks": data[0].draw_tracks(self)
		"puddles": data[0].draw_puddles(self)
		"wetroad": draw_rect(Rect2(-2205,-112-position.y,4410,224),Color(1,1,1,.8))
		"snowfield": draw_rect(Rect2(-2205,-24,4410,2730),Color.WHITE)
		"litter": data[0].draw_litter(self)
		"laundry": laundry(data[0])
		"swing": swing(data[0])
		"toby": data[0].draw_street(self)
		"hero": animal(0,-lift,data[0],tiny/GRID,data[1],data[2],data[3],data[4])

# 옆 마을 가는 길을 알려 주는 큰 안내판
func gate():
	oval(0,0,92,7,"493b533d")
	for x in [-70,70]: box(x-4,-128,8,130,"a8a29a",2)
	box(-96,-158,192,66,"3f8a6a",3,9)
	box(-91,-153,182,56,"00000000",2,6,W)
	var d=data[1]
	var push=sin(t*4)*4*d
	txt(-d*16,-119,data[0]+"역",31,W)
	txt(-d*16,-101,"버스 · 지하철로",14,"ffe9a8")
	draw_texture_rect_region(RIDE,Rect2(d*62-27,-142+absf(push)*.4,54,25),Rect2(0,960,600,280))

func tiles(tex,r):
	# 무늬는 두 배로 촘촘하게 그려 두었다.
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*.5)
	draw_texture_rect(tex,Rect2(r.position*2,r.size*2),true)
	draw_set_transform(Vector2.ZERO)

# 곧은 선은 사각형으로 그려 한 번에 묶이게 한다. 그리기 호출이 크게 준다.
func bar(x,y,u,v,col,w=3.0):
	if absf(x-u)<.01: draw_rect(Rect2(x-w*.5,minf(y,v),w,absf(v-y)),c(col))
	else: draw_rect(Rect2(minf(x,u),y-w*.5,absf(u-x),w),c(col))

func slab(x,y,w,h):
	draw_rect(Rect2(x,y,w,h),c("887467"))
	draw_rect(Rect2(x+.6,y+.6,w-1.2,h-1.2),c("c6ab98"))

# 매 화면 또렷하게 그리는 바닥: 보도블록, 도로, 횡단보도, 차선
func base():
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	tiles(PAVING,Rect2(-2880,-1920,5760,3840))
	for y in [-526,626]:
		tiles(ROAD,Rect2(-2400,y-65,4800,130))
		for a in [-1,1]: bar(-2350,y+a*65,2350,y+a*65,W,3)
	for x in [-1040,1040]:
		if place==1 and x<0: continue
		box(x-68,-1024,136,1715,"b98d78")
		box(x-60,-1024,120,1715,"aaa3a1")
		for i in 15:
			var py=-1010+i*202
			if py>560: continue
			box(x-60,py,120,74,"8fb39f" if i%2 else "cb8f82")
		for e in [-55,55]: bar(x+e,-1024,x+e,691,"f0d083",2)
	for y in [-526,626]:
		for q in [-1500,-640,520,1420]:
			box(q-96,y-52,192,104,"c98476")
			oval(q-54,y,34,30,"f4ecd8")
			oval(q-54,y,27,23,"c98476")
			txt(q-54,y+10,"30",26,"f4ecd8")
			txt(q+40,y-6,"어린이",22,"f4ecd8")
			txt(q+40,y+24,"보호구역",22,"f4ecd8")
		for e in [-58,-52,52,58]: bar(-2350,y+e,2350,y+e,"f0c95e",2)
	for a in [-1,1]:
		slab(-2400,122*a-8,4800,16)
		slab(142*a-9,-1024,18,3100)
		for i in range(-33,34):
			bar(i*70,122*a-8,i*70,122*a+8,"968b80",1.3)
			bar(133*a,i*70,151*a,i*70,"968b80",1.3)
	tiles(ROAD,Rect2(-2592,-114,5184,228))
	tiles(ROAD,Rect2(-133,-1152,266,3072))
	if place==1:
		fork()
		# 동일로의 파란 버스 전용 차로
		for a in [-1,1]:
			for i in 40:
				var x=-1980+i*100
				if absf(x+25)>185: box(x,a*86-2.5,52,5,"6fb4e0")
	for a in [-1,1]:
		for b in [-1,1]:
			bar(a*198,b*4,2000*a,b*4,"ffd376",3)
			bar(b*5,a*185,b*5,1024*a,"ffd376",3)
			for i in 24:
				bar((240+i*76)*a,56*b,(270+i*76)*a,56*b,"ddd5c5",3)
				if i<11: bar(68*b,(222+i*76)*a,68*b,(254+i*76)*a,"ddd5c5",3)
		for i in 11:
			box(a*167-22,-103+i*19,44,11,"fff2d8")
			box(-116+i*22,a*145-18,13,36,"fff2d8")
		for j in range(-19,20):
			if abs(j*78+37)>155:
				box(j*78,-142*a-5,76,10,"edb94d")
				for k in 2: bar(j*78+3,-142*a-2+4*k,j*78+73,-142*a-2+4*k,"ffdf85",1.3)
		for x in [-385,400]:
			for k in 6:
				box(x-11,152*a+k*a*12,22,11,"efbc52")

# 역 안 단면: 위는 대합실, 아래는 승강장. 모두 사각형이라 가볍다.
func station_hall():
	var line_col=["b5722c","7d8a34"][place]
	var wall=[["efe6d6","e4d8c4"],["e9ecdc","dce1c8"]][place]
	# 땅 위 동네와 땅속까지 한 장의 단면으로
	box(-2400,-1500,4800,1100,"cfe9f2")
	for q in [[-700,-880,90,24],[-620,-900,70,30],[80,-960,100,26],[170,-940,70,34],[640,-860,90,26]]: oval(q[0],q[1],q[2],q[3],"ffffff")
	for i in 7: cell("shop%d"%([31,2,20,8,32,9,11] if place==0 else [30,21,26,22,28,24,29])[i],-840+i*280,-436)
	box(-2400,-436,4800,12,"c6ab98")
	box(-2400,-424,4800,26,"bdbab8")
	for i in 24: box(-900+i*76,-412,34,3,"fff8dc")
	box(-2400,-398,4800,2600,"a98a72")
	for i in 90:
		var x=fposmod(i*137.5,1920)-960
		var y=-380+fposmod(i*23.7,106) if i%3==0 else 474+fposmod(i*41.3,520)
		oval(x,y,9+i%4*5,6+i%3*3,["8f7260","c0a288","9a7c68"][i%3])
	# 땅속에 묻힌 것들: 뼈다귀, 항아리, 겨울잠 자는 개구리
	for q in [[-260,560],[420,640],[-600,700]]:
		box(q[0]-22,q[1]-4,44,8,"f4ecd8",2,4)
		for s in [-1,1]:
			for w in [-5,5]: oval(q[0]+s*23,q[1]+w,7,6.5,"f4ecd8")
	oval(90,600,34,24,"6f5848")
	oval(90,606,20,13,"9cc88a")
	for s in [-1,1]: oval(90+s*10,596,7,7,"9cc88a")
	for s in [-1,1]: path([90+s*10-4,597,90+s*10,599,90+s*10+4,597],K,1.6)
	txt(132,586,"쿨쿨",16,"fff0d8")
	for floor_y in [-262,96]:
		box(-900,floor_y,1800,250,wall[0])
		for i in 31: box(-900+i*60,floor_y,1.6,204,wall[1])
		for i in 5: box(-900,floor_y+26+i*40,1800,1.6,wall[1])
		box(-900,floor_y+18,1800,14,line_col)
		box(-900,floor_y,1800,10,"cfc8bc")
		for i in 9: box(-780+i*190,floor_y+3,110,7,"fff8dc")
	# 대합실 바닥
	box(-900,-60,1800,140,"ded6c8")
	for i in 30:
		for j in 3:
			if (i+j)%2==0: box(-900+i*60,-60+j*46,60,46,"d3cabb")
	box(-900,-60,1800,4,"b9ae9e")
	for i in 47: box(-600+i*22,-8,18,14,"edb94d")
	box(-900,78,1800,18,"8d8378")
	stairwells(wall)
	# 선로
	box(-900,196,1800,136,"57525d")
	for i in 31: box(-900+i*60,196,8,120,"4c4853")
	box(-900,306,1800,5,"b9b4b0")
	box(-900,318,1800,4,"b9b4b0")
	# 승강장 바닥
	box(-900,330,1800,150,"d9d2c6")
	for i in 30:
		for j in 3:
			if (i+j)%2: box(-900+i*60,330+j*46,60,46,"cdc5b6")
	box(-900,330,1800,5,"8d8378")
	for i in 82: box(-900+i*22,338,18,13,"edb94d")
	box(-900,440,1800,14,"8d8378")
	txt(-60,-190,["대흥역 대합실","먹골역 대합실"][place],26,"8a6a50")
	txt(-180,178,["대흥","먹골"][place],34,"6a5a50")
	for q in [-340,130,560]:
		box(q-34,-196,68,84,"fffaf0",2)
		box(q-28,-190,56,50,["f0b04c","f59ab0"][place])
		oval(q,-160,15,15,"fffaf0")
		txt(q,-120,["가을 산책","장미 축제"][place],13)

# 대합실에서 길 위로 올라가는 굴과, 승강장으로 내려가는 바닥 구멍
func stairwells(wall):
	var a=Climb.OUT[0]
	var b=Climb.OUT[1]
	var n=(b-a).normalized()
	var top=a-n*46
	draw_colored_polygon(PackedVector2Array([top+Vector2(-6,20),top+Vector2(-6,-6),Vector2(a.x+150,-424),Vector2(b.x+20,-150),Vector2(b.x+20,-20),b+Vector2(-10,20)]),c(wall[0]))
	draw_line(Vector2(a.x+150,-424),Vector2(-765,-262),c("cfc8bc"),9)
	draw_line(Vector2(a.x+150,-430),Vector2(-765,-268),c("8d8378"),4)
	for i in 4: draw_line(a.lerp(b,i*.13)+Vector2(56+i*2,-104),a.lerp(b,i*.13+.06)+Vector2(56+i*2,-104),c("fff8dc"),5)
	# 길 위 출구: 난간과 이름판
	box(a.x+146,-492,5,72,"5a5866")
	for i in 5: line(a.x+152+i*22,-424,a.x+152+i*22,-462,"5a5866",3)
	line(a.x+150,-462,a.x+246,-462,"5a5866",4)
	box(a.x+118,-516,96,28,["b5722c","6f7a2e"][place],2,5)
	txt(a.x+166,-495,["대흥역","먹골역"][place],19,"fffbe8")
	# 승강장으로 내려가는 구멍
	var h=Climb.HALL[0]
	box(h.x+2,4,168,92,"7a7068")
	box(h.x+2,4,168,14,"655c56")
	box(h.x+164,4,6,92,"8d8378")

# 옆에서 본 계단. 칸마다 디딤판과 옆면을 그린다. 앞 난간은 따로 앞쪽에 그려 사람이 난간 뒤로 지나간다.
func flight(kind):
	var way=Climb.HALL if kind=="hall" else Climb.OUT
	var n=Climb.STEPS[kind]
	var a=way[0]-position
	var b=way[1]-position
	var w=(b.x-a.x)/n
	var h=(b.y-a.y)/n
	var cols=["ece4d4","e0d7c6"]
	# 옆판
	poly([a.x,a.y+20,a.x+w,a.y+20,b.x,b.y+20,b.x-w*1.4,b.y+20,a.x,a.y+20+h*2.4],"a59a8c")
	for i in n:
		var x=a.x+i*w
		var y=a.y+(i+1)*h
		box(x,y-24,w+1,44,cols[i%2])
		box(x,y+13,w+1,5,"f0c04f" if i%4==0 else "c9bfae")
		box(x,y+18,w+1,h+10,"b8ad9d")
		box(x-1,y-24-h,2,h,"8d8378")
		line(x,y+20,x+w,y+20,"6e6058",1.6)
		line(x,y+20-h,x,y+20,"6e6058",1.6)
	rail(a+Vector2(0,-24),b+Vector2(0,-24),n,"86afcb")

func rail(a,b,n,col):
	for i in range(0,n+1,4):
		var q=a.lerp(b,float(i)/n)
		line(q.x,q.y,q.x,q.y-36,col,3)
	line(a.x-16,a.y-36,a.x,a.y-36,K,7)
	line(a.x,a.y-36,b.x,b.y-36,K,7)
	line(b.x,b.y-36,b.x+16,b.y-36,K,7)
	line(a.x-15,a.y-36,a.x,a.y-36,col,4)
	line(a.x,a.y-36,b.x,b.y-36,col,4)
	line(b.x,b.y-36,b.x+15,b.y-36,col,4)

func big_bus():
	oval(0,-2,172,12,"4d385738")
	draw_texture_rect_region(RIDE,Rect2(-175,-157,350,163.3),Rect2(0,960,600,280))

# powder: 문이 열린 정도. 닫힌 문짝 두 장이 양쪽으로 접힌다.
func bus_leaf():
	for s in [0,1]:
		var w=18.7*(1.-.84*powder)
		draw_texture_rect_region(RIDE,Rect2(-18.7 if s==0 else 18.7-w,-129,w,105),Rect2(620,960,42,178))

func turnstile():
	var r=Cells.AT["gates"]
	oval(0,0,15,4,"493b533d")
	draw_texture_rect_region(ATLAS,Rect2(-13,-r[3]/FINE,30.*HD/FINE,r[3]/FINE),Rect2(r[0],r[1],30*HD,r[3]))

const PITCH=124./GRID
# 열차: 세 칸을 이어 그리고, powder만큼 문이 양쪽으로 열린다.
func metro():
	var r=Cells.AT["train"]
	for i in range(-2,3): draw_texture_rect_region(ATLAS,Rect2(i*3*PITCH-1.5*PITCH-36.3+PITCH*.0,-r[3]/FINE,r[2]/FINE,r[3]/FINE),Rect2(r[0],r[1],r[2],r[3]))
	for i in range(-7,8):
		var x=-36.3+(i)*PITCH-1.5*PITCH+62./GRID
		if absf(x+position.x)>900: continue
		box(x-24,-96,48,88,"fff0c8")
		for q in [-14,12]: box(x+q-1,-96,2,22,"c9bfa8")

# 문짝은 탄 사람 앞에서 닫혀야 하므로 열차와 따로 그린다.
func metro_doors():
	var d=Cells.AT["tdoor"]
	for i in range(-7,8):
		var x=-36.3+(i)*PITCH-1.5*PITCH+62./GRID
		if absf(x+position.x)>900: continue
		for s in [-1,1]: draw_texture_rect_region(ATLAS,Rect2(x+(-24 if s<0 else 0)+s*powder*21,-98,24,92),Rect2(d[0],d[1],d[2],d[3]))

func psd():
	cell("psd",0,0)
	if powder<.5: box(-20,-122,40,120,"dfeeee70")

# 북동쪽으로 갈라지는 공릉로
func fork():
	var out=PackedVector2Array([Vector2(-572,-114),Vector2(-346,-114),Vector2(-946,-1024),Vector2(-1172,-1024)])
	draw_colored_polygon(out,c("c6ab98"))
	var road=PackedVector2Array([Vector2(-556,-112),Vector2(-362,-112),Vector2(-962,-1024),Vector2(-1156,-1024)])
	var uv=PackedVector2Array()
	for q in road: uv.append(q/Vector2(576,384))
	draw_colored_polygon(road,Color.WHITE,uv,ROAD)
	for i in 14:
		var y=-190-i*62
		var x=-459+(y+112)*.658
		line(x,y,x-20,y-31,"ffd376",3)
	for i in 8: poly([-548+i*24,-126,-535+i*24,-126,-559+i*24,-162,-572+i*24,-162],"fff2d8")

func ground():
	marks()
	greenway()
	speed()

func marks():
	# 비스듬한 무늬와 점은 구워 두는 쪽에서 그린다. 매번 그리면 호출이 많다.
	for x in [-1040,1040]:
		if place==1 and x<0: continue
		for i in 15:
			var py=-1010+i*202
			if py>560: continue
			for q in 8: poly([x-60+q*15,py+112,x-52+q*15,py+112,x-44+q*15,py+92,x-52+q*15,py+92],"f0d083" if q%2 else "f4ecd8")
	for y in [-526,626]:
		for x in [-1335,1160]:
			for i in 8:
				poly([x,y-62+i*16,x+32,y-62+i*16,x+24,y-46+i*16,x-8,y-46+i*16],W if i%2 else "efbb56")
	for a in [-1,1]:
		for x in [-385,400]:
			for k in 6:
				for d in 3: oval(x-7+7*d,157*a+k*a*12,1.8,1.4,"ffe7a0")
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
	for x in [-1340,-748,740,1290]:
		for y in [119,-151]:
			box(x,y,69,32,"606067",2)
			for i in 6: line(x+6+i*11,y+4,x+6+i*11,y+27,"aba6a1",3)
	for x in [-1420,-1128,-831,-455,315,723,1228,1488]:
		for y in [-252,453,-693]:
			oval(x,y,53,6,"70855656")
			brush([x+14,y+13,x+34,y+10,x+81,y+14,x+57,y+21,x+21,y+20],"79a49450",0)
			line(x+34,y+16,x+55,y+15,"fff9e7b0",1.8)
	for i in 270:
		var x=sin(i*37.3)*1650
		var y=cos(i*19.73)*974
		if abs(x)>160 and abs(y)>140:
			poly([x,y,x-6,y-2,x-4,y-5,x,y-4,x+3,y-6,x+6,y-3],["c88069","e5aa4f","f5ca47"][i%3])
			line(x,y,x+2,y+3,"ad8456",1)

func speed():
	# 차도 제한속도 글씨
	for x in [-900,640]:
		oval(x,58,34,17,"f4efe2")
		oval(x,58,28,13,"8d8b92")
		txt(x,66,"30",20,"f4efe2")

# 중랑천 둑길: 장미터널 산책로, 자전거길, 유채꽃 비탈, 징검다리가 놓인 물길
func ground2():
	marks()
	speed()
	for a in [-1,1]:
		var x0=151 if a==1 else -2400
		box(x0,694,2249,176,"b9d69a")
		box(x0,694,2249,5,"8d7a66")
		box(x0,868,2249,146,"9fcfdd")
		box(x0,866,2249,7,"8f9f86")
		box(x0,1010,2249,700,"b4d294")
		box(x0,1008,2249,5,"8f9f86")
	for i in 120:
		var x=sin(i*41.7)*2200
		if absf(x)>210: oval(x,706+fposmod(i*61.3,150),26+i%5*9,7+i%3*3,"c9dfa6" if i%2 else "a5c688")
	for a in [-1,1]:
		box(158 if a==1 else -2400,718,2242,58,"8d7a66",0,8)
		box(158 if a==1 else -2400,721,2242,52,"ecdcbb",0,7)
		box(158 if a==1 else -2400,794,2242,44,"8d6a60",0,6)
		box(158 if a==1 else -2400,797,2242,38,"d98f7e",0,5)
		for i in 40: box(a*(190+i*54)-13,814,26,4,"fff2d8")
	for x in [-1210,-360,260,1180]:
		for q in [-13,13]: brush([x+q+9,816,x+q+6,810,x+q,807,x+q-6,810,x+q-9,816,x+q-6,822,x+q,825,x+q+6,822],"",2,"fff2d8")
		path([x-13,816,x-5,803,x+7,803,x+13,816,x+1,816,x-5,803],"fff2d8",2)
	for i in 190:
		var x=sin(i*23.1)*2100
		if absf(x)>170: oval(x,726+i%23*2.1,4,2.4,["f59ab0","e8566c","fbe3e2"][i%3])
	# 물결
	for i in 150:
		var x=sin(i*17.9)*2150
		var y=884+fposmod(i*37.1,116)
		if absf(x)>200: line(x,y,x+18+i%4*8,y,"d6eef3" if i%3 else "86bccd",2.4)
	for y in [868,906,944,982]:
		oval(430,y+11,48,14,"7fb3c4")
		oval(430,y+4,45,16,"6f6a70")
		oval(430,y+2,42,14,"b9b4ac")
		oval(424,y-2,30,7,"d9d4cb")
	# 큰길 다리 난간
	for a in [-1,1]:
		box(a*143-9,860,18,156,"cfc6b6",2,3,"887467")
		for i in 6: box(a*143-6,866+i*25,12,14,"a9a196",0,2)
	# 분홍과 회색이 섞인 모자이크 보도
	for i in 420:
		var x=-1980+fposmod(i*223.7,3960)
		var y=(-232+fposmod(i*17.,72)) if i%2 else (142+fposmod(i*17.,72))
		if absf(x)>170 and not (y<0 and absf(x+470)<150): box(snappedf(x,36),snappedf(y,18),34,16,["e8b8ae70","c9c4be80","e3cfae70","d9a59c60"][i%4])
	for i in 11: box(-116+i*22,724,13,46,"fff2d8")
	# 장미 거리 바닥 그림과 꽃잎
	for q in [300,500]:
		for k in 5: oval(cos(k*TAU/5-1.57)*20,q+sin(k*TAU/5-1.57)*16,17,14,"f3a3b4")
		oval(0,q,12,10,"ffe08a")
	for i in 90: oval(sin(i*31.7)*118,190+fposmod(i*53.9,480),4,2.4,["f59ab0","e8566c","fbe3e2"][i%3])

	for x in [-1520,-822,-282,1380]:
		Places.paint(self,1,3,x,718,226)
	for i in 8: Places.paint(self,2,3,640+i*180,712,183)

# 경의선숲길. 구글 지도로 확인한 대로 백범로 남쪽 골목 아래에서 백범로와 나란히 흐르고 대흥로가 가로지른다.
func greenway():
	for a in [-1,1]:
		var x0=151 if a==1 else -2400
		box(x0,700,2249,330,"bcd498")
		box(x0,700,2249,5,"8d7a66")
		box(x0,1026,2249,700,"b9ab98")
	for i in 130:
		var x=sin(i*41.7)*2200
		var y=724+fposmod(i*61.3,292)
		if absf(x)>200: oval(x,y,24+i%5*9,7+i%3*3,"c9dfa6" if i%2 else "aec88c")
	for a in [-1,1]:
		var walk=[]
		for i in 104:
			walk.append(a*(151+i*23))
			walk.append(838+sin(i*.225)*24)
		path(walk,"8d7a66",70)
		path(walk,"d8bd94",62)
		var paved=[]
		for i in range(0,walk.size(),2): paved+=[walk[i],walk[i+1]+17]
		path(paved,"c9c6c4",28)
		for i in 150:
			var run=fposmod(i*16.,2260)
			var mid_y=838+sin((run)/92.*.9)*24+1
			oval(a*(156+run),mid_y,7,4.4,"8f8a86")
			oval(a*(156+run),mid_y-1,5.6,3.2,"d6d0c8")
		for i in 120: oval(a*(170+fposmod(i*37.7,2200)),822+fposmod(i*17.3,34)+sin((fposmod(i*37.7,2200)+19)/92.*.9)*24,3,1.6,"cdb98f")
		# 옛 철길 자국
		for i in 86: box(a*(190+i*26)-5,914,10,34,"94745a")
		for y in [919,938]:
			line(a*180,y,a*2400,y,"5f5a60",5)
			line(a*180,y-1,a*2400,y-1,"b9bdc0",2)
	for i in 11: box(-116+i*22,808,13,62,"fff2d8")
	for i in 90:
		var x=sin(i*23.1)*2100
		if absf(x)>175: poly([x,730+i%29*10,x-6,728+i%29*10,x-3,724+i%29*10,x+4,725+i%29*10],["e5aa4f","f5ca47","d98a5a"][i%3])

	Places.greenway(self)

# 거리 쪽 외벽과 뒤로 물러난 옥상은 시차가 다르다. 이웃 건물까지의 여백만 옆벽에 쓴다.
func architecture(j,a,h):
	var top=-h+16.
	var sx=minf(setback,34.+view_shift*.026)
	var rise=30.+(j%3)*4.
	var wall=["a68e7c","9c9184","a87f6e","8f9486"][j%4]
	poly([a-3,top,a+sx,top-rise,a+sx,-rise,a-3,-1],wall,1.5,"5a4640")
	if sx>11. and not lite:
		for n in 3:
			var u=top+36.+(h-65.)*n/3.
			var m=sx*.22
			poly([a+m,u-6,a+sx-m,u-22,a+sx-m,u+5,a+m,u+21],"7a6a62",1.2,"cbb39c")
			line(a+m,u-4,a+sx-m,u-20,"d49875" if dark>.4 and (j+n)%2 else "b5bcb8",4)
			line(a+sx*.5,u-14,a+sx*.5,u+14,wall,2)
		line(a+sx-3,top-rise+3,a+sx-3,-rise,"bda49b",2)
		line(a+sx-7,top-rise+4,a+sx-7,-rise+6,"7d685c",2)
	poly([-a,top,-a+sx,top-rise,a+sx,top-rise,a,top],["8aa9a8","bf9a8b","a8a294"][j%3],1.8,"6e564c")
	line(-a,top,-a+sx,top-rise,"ffe6ab",3)
	if j not in [7,12,16,26]:
		var roof=Cells.AT["roof%d"%((j+int(absf(position.x)/100))%6)]
		var back=sx*.6+view_shift*.012
		draw_texture_rect_region(ATLAS,Rect2(-a+back+4,top-rise-36,2*a-9,40+rise),Rect2(roof[0],roof[1],roof[2],roof[3]))
	else:
		for n in range(1,16):
			var q=-a+2.*a*n/16.
			line(q,top,q+sx,top-rise,"ebcab29b",1.5)
	if Cells.PANES.has(j):
		var e=Cells.PANES[j][1]-9.
		poly([a-2,e,a+8,e-9,a+8,e-48,a-2,e-40],"754f5d",1.4,"5a414c")
		line(a-2,e-40,a+8,e-48,"ffdf96",2)
		line(a+3,e-2,a+11,e-12,"5a414c",2)

func glass(j):
	var p=Cells.PANES[j]
	var v=Rect2(p[0]+1,p[1]+1,p[2]-2,p[3]-2)
	var light=(1.-.75*dark)*(1.-late*.55)
	if opposite>=0:
		var wall=Cells.AT["shop%d"%opposite]
		var w=wall[2]*.74
		var u=wall[0]+(wall[2]-w)*(.5+view_shift*.0009)
		draw_texture_rect_region(ATLAS,v,Rect2(u,wall[1]+wall[3]*.28,w,wall[3]*.62),Color(.61,.8,1.,.23*light))
	for car in passing:
		var uv=Cells.AT["car%d"%car[0]]
		var size=Vector2(uv[2],uv[3])*.32
		var at=Vector2(v.get_center().x+car[1]*.61,v.end.y-3.)
		var whole=Rect2(at-size*Vector2(.5,1),size)
		var visible_part=whole.intersection(v)
		if not visible_part.has_area(): continue
		var src=Rect2(Vector2(uv[0],uv[1])+(visible_part.position-whole.position)/.32,visible_part.size/.32)
		draw_texture_rect_region(ATLAS,visible_part,src,Color(.76,.86,1.,.34*light))
	var warm=Color(1.,.65,.23,.07+.21*dark*(1.-late))
	draw_polygon(PackedVector2Array([v.position,Vector2(v.end.x,v.position.y),v.end,Vector2(v.position.x,v.end.y)]),PackedColorArray([warm,warm,Color(warm,0.),Color(warm,0.)]))
	if v.size.x>118: line(v.get_center().x,v.position.y,v.get_center().x,v.end.y,"674d5977",2)
	line(v.position.x,v.position.y,v.end.x,v.position.y,"59384956",4)
	line(v.position.x,v.end.y,v.end.x,v.end.y,"ffe7bebe",1.5)

func shop(_title,j):
	var f=FACADES[j]
	var w=f[2]
	var h=f[3]
	var a=w*.46
	var dx=sun*78
	var low=18.+46.*SUN.y
	poly([-a,0,a,0,a+dx,low,-a+dx,low],Color(.17,.11,.27,.06+SHADE*.8).to_html())
	oval(0,0,a,8,"59465435")
	oval(0,0,a*.97,4,"34243a54")
	Places.rooftops(self,j,a,h)
	architecture(j,a,h)
	if not Places.facade(self,j,w,h): cell("shop%d"%j,0,0)
	if Cells.PANES.has(j):
		inside(j)
		if not lite: glass(j)
		StreetArt.storefront(self,j,Cells.PANES[j],h)
	if Cells.PANES.has(j) or j in [15,17,18,19,28,29,30]:
		StreetArt.doorway(self,j,a,h)
	if season==3 or powder>.3: icicles(j,a,h)
	# 담쟁이는 계절을 따라 색이 바뀌고 겨울에는 진다.
	if season!=3 and j in [2,5,7,8,11,12,16,19,23,29]:
		var tint=["c6e6a4","a0cc92","c9da92"][season]
		var r=Cells.AT["ivy%d"%(j%2*2)]
		draw_texture_rect_region(ATLAS,Rect2(-a,-h*.86,r[2]/FINE,r[3]/FINE),Rect2(r[0],r[1],r[2],r[3]),c(tint))
		r=Cells.AT["ivy1"]
		draw_texture_rect_region(ATLAS,Rect2(a-r[2]/FINE,-h*.87,r[2]/FINE,r[3]/FINE),Rect2(r[0],r[1],r[2],r[3]),c(tint))
	if season==0 and (j<15 or j in [21,22,23,24,25,27,33,34]):
		for n in 13: oval(-a+18+n*(2*a-30)/12.,-h*.625+sin(n*13)*3,5,4,"f3b3c4" if n%2 else "fbe3e6")
	if season==3 or powder>.1:
		for n in 12: oval(-a+10+n*(2*a-20)/11.,-h*(.985 if j in [15,17,19,26,28,29,30,31] else .93),13,4+3*powder,"f6f4ee")
		if season==3 and j<15:
			for n in 12: oval(-a+16+n*(2*a-30)/11.,-h*.63+absf(sin(n*1.3))*4,3,4,["e0584c","f3d27c","86b09a"][n%3])
	Places.frontage(self,j,a,h)
	# 이층 창 안에서 움직이는 사람 그림자
	if (j<14 or j in [21,22,23,24,25,27,33,34]) and j not in [4,6,7,12] and dark>.2 and j%3!=1:
		var nx=-a+48+sin(t*.7+j)*10
		oval(nx,-h*.79,5,6,"6a4a4a70")
		oval(nx,-h*.74,8,6,"6a4a4a70")
	# 밤에는 창문마다 다른 저녁: 밥 먹는 가족, 춤추는 아이
	if (j<14 or j in [21,22,23,24,25,27,33,34]) and j not in [4,6,7,12] and dark>.2 and j%3==1:
		var nx=a-54
		var b=absf(sin(t*5+j))*4 if j%2 else 0.
		for q in ([-9,0,9] if j%2==0 else [0]):
			oval(nx+q,-h*.785-b+absf(q)*.3,4,5,"6a4a4a78")
			oval(nx+q,-h*.745-b,6,6,"6a4a4a78")
		if j%2:
			line(nx-5,-h*.75-b,nx-12,-h*(.80 if int(t*3)%2 else .73)-b,"6a4a4a78",3)
			line(nx+5,-h*.75-b,nx+12,-h*(.73 if int(t*3)%2 else .80)-b,"6a4a4a78",3)
		else: box(nx-15,-h*.735,30,4,"6a4a4a90")
	if j==9: sized("det16",-84,17,102)
	if j==4: sized("det13",98,7,38)
	if j==8: sized("det9",88,7,43)
	if j==2: sized("det12",86,12,53)
	if j==3: sized("det11",96,4,34)
	if j==13: sized("det17",-98,8,29)
	if j==12: sized("det7",88,7,33)
	if j==0: sized("det8",92,8,43)
	if j==5: sized("det20",99,7,47)
	if j==10: sized("det4",-98,9,54)
	if j==14: sized("det10",106,6,48)
	if j in [15,17]: sized("prop4",92,7,53)
	if j in [2,10,13]: cell("flyer",-a+20,-40)
	if j==6: sized("prop5",78,9,53)

# 옥상 빨랫줄: 줄이 원점이고 빨래는 아래로 매달린다(hang_mats가 차례로 흔든다).
func laundry(j):
	var w=[96,120,82][j%3]
	for x in [-w/2,w/2]: line(x,-5,x,24,"8a7a70",3)
	line(-w/2,0,w/2,0,"6a5a58",1.6)
	if j in [4,8,10,22,24]:
		StreetArt.paint(self,StreetArt.BEDDING,StreetArt.frame_at(self,4.1),0,36,w+10)
		return
	var n=[4,5,3][j%3]
	for i in n:
		var x=-w/2+w*(i+.7)/(n+.4)
		var col=["fdf6ea","e8877a","8fb0cc","ffd76e","9fcf9a","f6b6c4"][(i*2+j)%6]
		var ink_="5a4450"
		match (i+j)%4:
			0: poly([x-10,0,x+10,0,x+15,7,x+10,11,x+8,8,x+8,25,x-8,25,x-8,8,x-10,11,x-15,7],col,1.8,ink_)
			1: poly([x-8,0,x+8,0,x+9,26,x+2,26,x,11,x-2,26,x-9,26],col,1.8,ink_)
			2:
				poly([x-9,0,x+9,0,x+9,22,x-9,22],col,1.8,ink_)
				line(x-8,16,x+8,16,"ffffffb0",2.4)
			3: for q in [-5,5]: poly([x+q-3,0,x+q+3,0,x+q+3,11,x+q+8,14,x+q+6,18,x+q-3,16],col,1.6,ink_)
		for q in [-6,6]: line(x+q,-3,x+q,3,"d99a4a",2.4)

# 가게 옆에 매달린 작은 나무 간판
func swing(j):
	line(-15,-2,15,-2,"5a4450",3.4)
	for x in [-9,9]: line(x,0,x,7,"6a5a58",1.6)
	box(-15,7,30,24,["f6dfae","ffe9c4","e8c998"][j%3],2,6,"5a4450")
	piece(["b_heart","b_star","b_fish","b_bread","b_note","b_leaf"][j%6],0,19,15,Color.WHITE)

# 유리창 너머 손님: 천천히 거닐다가 멈춰 고르고, 계산대로 간다. 밤 늦게는 아무도 없다.
func inside(j):
	if late>.6: return
	var p=Cells.PANES[j]
	var tall=minf(p[3]*.62,46.)
	var working=StreetArt.working(self,j,p)
	for i in (0 if working else (2 if p[2]>150. else 1)):
		var q=t*.085*(1.+.3*fposmod(j*.37+i*.61,1.))+j*1.7+i*3.1
		var k=sin(q)*.5+sin(q*2.3)*.5
		var going=absf(cos(q)*.5+cos(q*2.3)*1.15)
		var x=p[0]+p[2]*(.5+.36*k)
		var y=p[1]+p[3]-1.
		var bob=absf(sin(t*6.+i))*1.6*minf(1.,going)
		var s=tall/46.
		var coat=["d98a7a","7fa3bf","8fb58a","c9a0c4","e0b060"][(j+i*2)%5]
		var hair=["5a4038","3f3840","8a5540","b9b0b4"][(j*3+i)%4]
		box(x-9*s,y-26*s-bob,18*s,26*s+bob,coat+"c8",0,int(7*s))
		oval(x,y-33*s-bob,8.4*s,8.6*s,"f0cba4d8")
		var way=signf(cos(q)*.5+cos(q*2.3)*1.15)
		oval(x-way*1.6*s,y-37*s-bob,8.8*s,6*s,hair+"d8")
		if going>.5: oval(x+way*4*s,y-32*s-bob,1.1*s,1.4*s,"4a3a40c8")
		else:
			for d in [-2.6,2.6]: oval(x+d*s,y-32*s,1*s,1.4*s,"4a3a40c8")
		# 산 물건을 든 손
		if (j+i)%2==0: box(x+way*9*s-4*s,y-16*s-bob,9*s,10*s,"f3e2bcd8",0,2)

	# 유리 안쪽 손님 위로 길과 맞은편 차양의 반사가 비친다.
	var x0=p[0]+p[2]*(.27+.09*sin(t*.25+j))
	var y0=p[1]
	var h=p[3]
	var span=minf(h*.32,p[2]*.18)
	var tint=Color("c9eafa").lerp(Color("ffd99d"),evening)
	for i in 2:
		var b=x0+i*span*1.34
		var w=span*(.72 if i==0 else .21)
		var start=Vector2(b+span,y0)
		var bottom=Vector2(b,y0+h)
		draw_polygon(PackedVector2Array([start,start+Vector2(w,0),bottom+Vector2(w,0),bottom]),PackedColorArray([Color(tint,.32),Color(tint,.25),Color(tint,.025),Color(tint,.05)]))

# 처마 고드름: 해가 들면 물방울이 똑똑 떨어진다
func icicles(j,a,h):
	var roof=-h*(.985 if j in [15,17,19,26,28,29,30,31] else .92)
	for i in 15:
		var x=-a+12+i*(2.*a-24.)/14.
		var long=5.+9.*fposmod(sin(i*12.7+j*3.1)*43.7,1.)
		draw_colored_polygon(PackedVector2Array([Vector2(x-2.6,roof),Vector2(x+2.6,roof),Vector2(x+.3,roof+long)]),Color(.86,.94,1.,.92))
		draw_line(Vector2(x-.8,roof+1),Vector2(x-.1,roof+long*.7),Color(1,1,1,.9),1.1)
		if dark<.3 and i%4==1:
			var q=fposmod(t*.7+i*.31,1.)
			if q<.6: oval(x,roof+long+q*q*120.,1.3,2.,"d8ecffe0")

func station(n):
	oval(0,-1,98,8,"56465243")
	Places.paint(self,place,1,0,-55,194)
	cell("exit7" if place==1 else "exit6",0,0)
	cell("pillar7" if place==1 else "pillar",104,8)
	txt(104,-82,str(n),26,"ffe08a" if place==0 else "eaf09a")

# 잎은 회색 그림에 계절 색을 곱한다. 은행나무와 느티나무가 번갈아 선다.
const LEAF=[["ffc9d6","cdeb9f"],["a5d68c","92c99a"],["ffe07a","ffb978"],["ffffff","ffffff"]]
func leafy(id,x,y,h,tint):
	var r=Cells.AT["%s_%d"%[id,h]]
	var to=Rect2(x-floor(r[2]*.5)/FINE,y-(r[3]-2)/FINE,r[2]/FINE,r[3]/FINE)
	if casts: drape(ATLAS,to,Rect2(r[0],r[1],r[2],r[3]),0.,1.,.8)
	draw_texture_rect_region(ATLAS,to,Rect2(r[0],r[1],r[2],r[3]),c(tint))

func street_tree(x,y,h,k):
	if season==3 or powder>.6:
		if h>200: cell("plane",x,y)
		else: leafy(["gink","zelk"][k],x,y,h,"ffffff")
		return
	leafy(["gink","zelk"][k],x,y,h,"ffffff")
	if kind=="tree":
		leafy(["ginkleaf","zelkleaf"][k],x,y,h,LEAF[season][k])
		Places.crown(self,x,y,h,k,LEAF[season][k])
	else: leafy(["ginkleaf","zelkleaf"][k],x,y,h,LEAF[season][k])

func tree():
	oval(0,0,26,7,"50465a33")
	var turn=data[0] if data.size() else int(absf(position.x+position.y))%2
	if season==1 and rain<.2 and SHADE>.05:
		# 한여름 나무 그늘: 짙은 그늘 사이로 햇빛이 동그랗게 샌다
		var mid=Vector2(SUN.x*120.,20+SUN.y*90.)
		for i in 5: oval(mid.x+[-46,0,46,-22,26][i],mid.y+[0,-8,2,12,11][i],44,15,"2a2350%02x"%int(SHADE*120.))
		for i in 13:
			var w=.6+.4*sin(t*.9+i*1.9)
			oval(mid.x+sin(i*2.4)*66,mid.y+cos(i*3.7)*17,(3.+i%3*1.6)*w,(1.7+i%3*.8)*w,"fff3c0b0")
	if powder<.4 and rain<.9:
		if season==2 or season==0:
			# 나무 밑에 쌓인 낙엽 더미와 꽃잎
			for i in 34:
				var r=sqrt(fposmod(i*.618,1.))
				var g=i*2.4
				var p=Vector2(cos(g)*r*62.,5+sin(g)*r*12.-(1.-r)*9.*float(season==2))
				var col=(["ffd257","f0a83c","ffe08a","e8925a"] if turn==0 else ["f08a4a","d9684a","ffb978","c9573f"])[i%4] if season==2 else ["ffc9d6","ffdfe6","f9b0c4","fff0f3"][i%4]
				if season==2: piece("b_leaf",p.x,p.y,9+i%3*2,c(col).lerp(Color.WHITE,.1),[.9,-.8,.6,-1.][i%4])
				else: oval(p.x,p.y,3.2,1.9,col)
	if SHADE>.05 and season!=3 and not lite:
		var mid=Vector2(SUN.x*102.,9.+SUN.y*68.)
		for i in 3: oval(mid.x+(i-1)*33,mid.y+cos(i*5.)*6,39,11,"7d482e%02x"%int(SHADE*79.))
		for i in 12:
			var d=Vector2(sin(i*2.47)*56.+sin(t*1.4+i)*4,cos(i*8.)*10.)
			var q=.5+.5*sin(t+i*3.)
			oval(mid.x+d.x,mid.y+d.y,2.+5.*q,1.5+1.7*q,"fff1ad%02x"%int(SHADE*(152.+270.*q)))
	street_tree(0,0,211,data[0] if data.size() else int(absf(position.x+position.y))%2)
	if season!=3: cell("bed",14,8)
	# 전경 나무 옆 가판. 출입구와 상호작용 지점은 그대로 둔다.
	if (place==0 and position==Vector2(980,-163)) or (place==1 and position==Vector2(520,-163)):
		oval(37,12,56,8,"5b352938")
		StreetArt.paint(self,StreetArt.STALL,season+8,75,12,105)
		StreetArt.paint(self,StreetArt.STALL,season,26,15,85)
		if season==1: StreetArt.paint(self,StreetArt.FAN,StreetArt.frame_at(self,1.6),-13,9,72)

func cart():
	oval(0,0,106,11,"47394a3d")
	oval(0,0,70,5,"3f294443")
	Places.paint(self,2,1,-102+sin(t*1.8)*1.7,-10,256)
	prop(1,0,0,158)
	StreetArt.fish_press(self)
	# 틀 위의 김과 처마 끝 전구. 손님 얼굴 위로 올라가지 않도록 수레 안쪽에서만 피운다.
	for i in 3:
		var u=fposmod(t*.55+i*.3333,1.)
		var p=Vector2(31+i*9+sin(u*5.+i)*4,-83-u*22.)
		var r=Vector2(1.+u*5.,4.+u*4.)
		draw_texture_rect(DISC,Rect2(p-r,r*2.),false,Color(1.,.98,.88,.35*sin(PI*u)))
	if dark>.04:
		halo(-76,-81,36,Color(1,.51,.22,.65*dark))
		for i in 7: halo(-64+i*20.,-104,16,Color(1,.87,.5,dark*(.43+.065*sin(t*2.+i))))
	sized("det14",-100,4,56)

func pole():
	if dark>.04 and not lite:
		var glow=Color(1.,.86,.54,.13*dark)
		draw_polygon(PackedVector2Array([Vector2(31,-167),Vector2(57,-167),Vector2(98,9),Vector2(-10,9)]),PackedColorArray([glow,glow,Color(glow,.012),Color(glow,.012)]))
		oval(44,9,55,14,"ffe4a0%02x"%int(dark*63))
		oval(44,9,40,10,"ffdd81%02x"%int(dark*41))
	box(-6,-213,12,215,"92877a",3)
	for i in 4: line(-5,-17-i*12,5,-29-i*12,"ffbc48",5)
	box(-32,-201,67,6,"755852",2)
	for i in 2:
		var pts=[]
		for k in 25:
			pts.append(k*24)
			pts.append(-201+sin(PI*k/24)*(42+i*11+sin(t*1.65+i)*1.65)+i*8)
		path(pts,"443c43",2)
	line(0,-178,45,-178,K,6)
	box(28,-179,34,13,"fff0ac",3,6)

	StreetArt.paint(self,StreetArt.OBJECT,7,0,-89,39)
	box(-6,-89,12,24,"f9eddb",1)
	for i in 4: line(-4,-86+i*5,4,-86+i*5,"a94e35" if i==0 else "918270",1)
func car(index):
	oval(0,0,64,9,"4d385738")
	cell("car%d"%index,0,1)
	var bus=index in [3,6]
	if powder>.06 or season==3:
		var cap=[[0,-67,25],[0,-67,25],[40,-74,22],[-34,-85,59],[0,-67,25],[-2,-74,57],[-34,-85,59]][index]
		for d in range(-4,5):
			oval(cap[0]+d*cap[2]*.223,cap[1]+sin(d*2.),cap[2]*.175,2.+powder*3.2,"faf9f2")
	if rain>.1:
		for x in ([-61,57] if bus else [-39,36]):
			oval(x-4,1,18,3,"bde0f482")
			for i in 9:
				var p=fposmod(t*2.8+i*.114,1.)
				var top=Vector2(x-5-p*(25.+i*2),3.-(33.+i*6.)*p*(1.-p))
				draw_line(top,top+Vector2(3.,(1.-p*2.)*4.),Color(.85,.94,1.,rain*(1.-p)),2.5,true)
	if dark>.1:
		draw_colored_polygon(PackedVector2Array([Vector2(62,-28),Vector2(168,-24),Vector2(172,7),Vector2(62,-18)]),Color(1,.88,.6,.15*dark))

# 서 있는 주민: 인물 그림판에서 칸 하나를 바닥 중앙에 맞춰 그린다.
func strip(col,row,w):
	image_cell(CAST,[col*CW,row*CH,w,CH],0,3/GRID,w/GRID,CH/GRID)

# 이웃도 머리와 옷자락이 걸음보다 늦게 흔들린다
func walker(index):
	oval(0,0,20 if index<8 else 25,5,"493b533d")
	var area=[CW*int(step),CH*(10+index if index<3 else 12+index),CW,CH] if index<6 else [CW*int(step),CH*(index-6),CW,CH]
	var sheet=CAST if index<6 else CAST2
	drape(sheet,Rect2(-CW/GRID*.5,(3-CH)/GRID,CW/GRID,CH/GRID),Rect2(area[0]*HD,area[1]*HD,CW*HD,CH*HD))
	casts=false
	supple(sheet,area,0,3/GRID,CW/GRID,CH/GRID,2.1*sin(step*PI*.5-1.1))
	casts=true

	if rain>.1:
		draw_texture_rect_region(CAST,Rect2(-26/GRID,-100/GRID,84/GRID,78/GRID),Rect2(((index+2)%3)*144*HD,CH*14*HD,84*HD,78*HD))

func bird():
	oval(0,0,13,3,"38263730")
	if flying: cell("bird2" if int(t*9)%2 else "bird0",0,2)
	else: cell("bird1" if int(t*3)%6>3 else "bird0",0,2)
