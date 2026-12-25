extends RefCounted
# 버스와 지하철 타기. 오고, 문이 열리고, 타고, 차 안에서 5초 넘게 가고, 내린다.
const Towns=preload("res://towns.gd")
const Town=preload("res://town.gd")
# 닫힘 .35초, 열림 .35초를 빼고도 차 안이 5초 넘게 보인다.
const SHUT=.35
const RIDE=6.4
const LINES={"rail":["대흥","공덕","이태원","신당","고려대","태릉입구","먹골"],"bus":["대흥","공덕","서울역","종로","청량리","태릉","먹골"]}
const CHAT=[["창밖 좀 봐!","우와, 빠르다!"],["손잡이 꽉 잡아!","흔들흔들~"],["도착하면 뭐 먹을까?","당연히 만두지!"],["졸지 마, 곧 내려!","안 졸았… 쿨."],["나 여기 앉아도 돼?","내 자리는?!"]]
const SHOPS=[[31,2,20,8,32,9,11],[30,21,26,22,28,24,29]]
var game
var stage=""
var at=0.0
var by="bus"
var to=0
var way=1.0
var stop=Vector2.ZERO
var bus
var leaf
var leaving=false
var gone=0.0
var far=0.0
var lean=0.0
var chat=0

func busy(): return stage!=""
func covered(): return stage=="ride" and at>SHUT and at<RIDE

func set_stage(n):
	stage=n
	at=0.

func nearest():
	for o in game.life.things:
		if o.data[0]=="shelter" and absf(o.position.x-game.state.pos.x)<112 and absf(o.position.y-game.state.pos.y)<92: return o
	return null

func begin(kind):
	by=kind
	to=1-game.town
	chat=(chat+1)%CHAT.size()
	far=0.
	game.mode="trip"
	game.pace=1.
	game.climb.kind=""
	for o in [game.hero,game.life.buddy]:
		o.lift=0.
		o.tiny=1.
		o.crop=999.
		o.dim=0.
	game.reset_stick()

# ------------------------------------------------ 버스
func call_bus():
	var o=nearest()
	if o==null or busy(): return
	begin("bus")
	way=1. if o.position.y>0 else -1.
	# 아래쪽 정류장은 지붕이 사람을 가리므로 옆에 선다.
	stop=Vector2(o.position.x-104.,122.) if way>0 else Vector2(o.position.x,-120.)
	bring()
	set_stage("bus_in")
	game.audio.hit("bus",-4)

func bring():
	drop()
	bus=game.add_item("bigbus",0,66. if way>0 else -46.)
	leaf=game.add_item("busleaf",0,68. if way>0 else -45.)
	bus.scale.x=way
	leaf.scale.x=way
	leaf.powder=0.
	leaving=false

func drop():
	for o in [bus,leaf]:
		if is_instance_valid(o): o.queue_free()
	bus=null
	leaf=null
	leaving=false

# 문은 버스 가운데에서 앞쪽으로 76
func place(x):
	if not is_instance_valid(bus): return
	bus.position.x=stop.x-way*76.+x
	leaf.position.x=stop.x+x
	bus.position.y=(66. if way>0 else -46.)-absf(sin(game.t*17.))*(1.6 if absf(x)>4. else .7)

func gate(open):
	if is_instance_valid(leaf) and leaf.powder!=open:
		leaf.powder=open
		leaf.queue_redraw()

func ghost(o,a): o.self_modulate.a=a

func walk(o,goal,dt,lead):
	var d=goal-o.position if not lead else goal-game.state.pos
	var go=d.length()>3.
	if go:
		var m=d.limit_length(dt*190.)
		if lead: game.state.pos+=m
		else: o.position+=m
		o.stride+=dt*12.
		o.side=absf(d.x)>absf(d.y)
	if lead:
		game.moving=1 if go else 0
		if go and absf(d.x)>3.: game.face=int(signf(d.x))
		game.back=go and not o.side and d.y<0.
		if go: game.audio.walk(o.stride)
	else:
		o.data[1]=1 if go else 0
		if go and absf(d.x)>3.: o.data[2]=signf(d.x)
		o.data[3]=go and not o.side and d.y<0.
	if not go: o.side=false
	return not go

# p: 0 길, 1 차 안. 폴짝 뛰어오른다.
func hop(o,p,lead,from,sill,high):
	p=clampf(p,0.,1.)
	var q=from.lerp(sill,smoothstep(0.,1.,p))
	if lead: game.state.pos=q
	else: o.position=q
	o.lift=high*p+sin(PI*p)*15.
	o.tiny=1.-.08*p
	o.side=false
	if p>0. and p<1.: o.stride+=.25

func faces(back):
	game.back=back
	game.hero.side=false
	game.life.buddy.data[3]=back

# ------------------------------------------------ 지하철
var door=0.0
func board_train(x):
	if busy() or not game.metro_open: return
	begin("rail")
	door=x
	game.metro_t=8.7
	set_stage("train_in")

func inside_train(o,on): o.z_index=-3 if on else 0

# ------------------------------------------------ 매 순간
func run(dt):
	if leaving and is_instance_valid(bus):
		gone+=dt
		place(way*340.*gone*gone)
		if gone>2.6: drop()
	if stage=="": return
	var was=at
	at+=dt
	var h=game.hero
	var b=game.life.buddy
	match stage:
		"bus_in":
			var p=minf(1.,at/2.1)
			place(-way*1500.*pow(1.-p,2.2))
			walk(h,stop,dt,true)
			walk(b,stop+Vector2(-way*50.,4),dt,false)
			if was<1.35 and at>=1.35: game.audio.hit("brake",-10)
			if at>2.35:
				set_stage("bus_on")
				game.audio.hit("door",-4)
		"bus_on":
			gate(smoothstep(0.,.35,at)*(1.-smoothstep(1.75,2.1,at)))
			place(0.)
			var sill=Vector2(stop.x,67. if way>0 else -98.)
			faces(way>0)
			var high=17. if way>0 else 0.
			hop(h,(at-.4)/.42,true,stop,sill,high)
			hop(b,(at-1.1)/.42,false,stop+Vector2(-way*50.,4),sill,high)
			ghost(h,1.-smoothstep(.95,1.15,at))
			ghost(b,1.-smoothstep(2.05,2.12,at) if way>0 else 1.-smoothstep(1.6,1.75,at))
			for q in [.4,1.1]:
				if was<q and at>=q: game.audio.hit("spring",-14)
			if was<1.75 and at>=1.75: game.audio.hit("door",-6)
			if at>2.25:
				game.audio.hit("bus",-3)
				set_stage("bus_go")
		"bus_go":
			place(way*420.*at*at)
			if at>.95: set_stage("ride")
		"train_in":
			var x=door+game.metro.position.x
			var y=game.state.pos.y
			if at<1.5:
				walk(h,Vector2(door-12.,322),dt,true)
				if at>.3: walk(b,Vector2(door+14.,321),dt,false)
			else:
				game.state.pos=Vector2(x-12.,322)
				b.position=Vector2(x+14.,321)
			inside_train(h,y<334)
			inside_train(b,b.position.y<334)
			h.lift=11.*smoothstep(338.,324.,y)
			b.lift=11.*smoothstep(338.,324.,b.position.y)
			if at>1.05:
				# 안에서 돌아서서 손을 흔든다.
				faces(false)
			if at>2.7: set_stage("ride")
		"ride":
			var v=speed()
			far+=v*dt
			lean=lerpf(lean,(v-speed_at(at-.25))*1.6,1.-exp(-dt*8.))
			if int(at/1.7)!=int(was/1.7) and at<RIDE-1.: game.audio.hit("rail" if by=="rail" else "car",-9 if by=="rail" else -13)
			if was<RIDE-1.7 and at>=RIDE-1.7: game.audio.hit("arrive",-5)
			if at>=RIDE: land()
		"bus_off":
			var p=minf(1.,at/1.5)
			place(-way*800.*pow(1.-p,2.))
			gate(smoothstep(1.6,1.95,at)*(1.-smoothstep(3.35,3.7,at)))
			var sill=Vector2(stop.x,67. if way>0 else -98.)
			var high=17. if way>0 else 0.
			faces(way<0)
			hop(h,1.-(at-2.)/.42,true,stop+Vector2(way*8,0),sill,high)
			hop(b,1.-(at-2.7)/.42,false,stop+Vector2(-way*50.,4),sill,high)
			ghost(h,smoothstep(1.95,2.02,at))
			ghost(b,smoothstep(2.62,2.7,at))
			if was<1. and at>=1.: game.audio.hit("brake",-10)
			for q in [2.,2.7]:
				if was<q and at>=q: game.audio.hit("spring",-14)
			for q in [1.6,3.35]:
				if was<q and at>=q: game.audio.hit("door",-6)
			if at>3.7:
				leaving=true
				gone=0.
				game.audio.hit("bus",-6)
				finish()
		"train_out":
			var x=game.metro.position.x
			faces(false)
			if game.metro_t<3.2:
				game.state.pos=Vector2(door-12.+x,322)
				b.position=Vector2(door+14.+x,321)
			else:
				walk(h,Vector2(door-20.,368),dt,true)
				if game.metro_t>3.6: walk(b,Vector2(door+36.,370),dt,false)
			inside_train(h,game.state.pos.y<334)
			inside_train(b,b.position.y<334)
			h.lift=11.*smoothstep(338.,324.,game.state.pos.y)
			b.lift=11.*smoothstep(338.,324.,b.position.y)
			if game.metro_t>4.4 and b.position.y>360: finish()

func land():
	game.town=to
	if by=="rail":
		game.metro_t=.9
		game.came_from=Vector2.ZERO
		game.state.pos=Vector2(door,340)
		game.settle(1)
		game.metro_t=.9
		set_stage("train_out")
	else:
		game.state.pos=stop
		game.settle(int(way))
		bring()
		place(-way*800.)
		ghost(game.hero,0.)
		ghost(game.life.buddy,0.)
		set_stage("bus_off")

func finish():
	stage=""
	for o in [game.hero,game.life.buddy]:
		ghost(o,1.)
		o.z_index=0
		o.lift=0.
		o.tiny=1.
	game.back=false
	game.mode="walk"
	game.life.trail.clear()
	game.notice("%s역 도착! 출구는 왼쪽 계단이에요."%game.here.name if game.indoor else "어서 와요, 여기는 %s!"%game.here.name)
	game.feel(6,1.6)

func speed_at(a): return smoothstep(SHUT+.2,SHUT+1.7,a)*(1.-smoothstep(RIDE-2.,RIDE-.5,a))
func speed(): return speed_at(at)

# ------------------------------------------------ 차 안 그림. g는 화면을 그리는 street.gd
func draw(g,u,v):
	if stage=="ride":
		if at>SHUT: inside(g,u,v)
		curtain(g,u,v,smoothstep(0.,SHUT,at)*(1.-smoothstep(SHUT+.05,SHUT*2.+.05,at)) if at<2. else smoothstep(RIDE-SHUT,RIDE-.02,at))
	elif stage in ["bus_off","train_out"]: curtain(g,u,v,1.-smoothstep(.05,SHUT+.05,at))

func curtain(g,u,v,cover):
	if cover<=0.: return
	for side_ in 2:
		var h=v*.5*cover+1
		var y=0. if side_==0 else v-h
		g.draw_rect(Rect2(0,y,u,h),Color("ffe3a8" if to else "ffd3c2"))
		for i in int(u/34)+2:
			for j in int(h/30)+1: g.oval(i*34+17*(j%2),(h-12-j*30) if side_==0 else y+12+j*30,5,5,"fff4d6")
		g.box(0,(h-3 if side_==0 else y-3),u,6,g.K)

func inside(g,u,v):
	var bus_=by=="bus"
	var k=minf(v*.8/240.,u/232.)
	var shake=Vector2(lean*5.,sin(at*31.)*.7*speed()+absf(sin(at*7.3))*1.2*speed())*k
	var y0=roundf((v-240.*k)*.46)+shake.y
	var x0=u*.5-(82. if not bus_ else 118.)*k+shake.x
	var top=y0+50.*k
	var tall=74.*k
	if bus_: city(g,u,top,tall,k)
	else: tunnel(g,u,top,tall,k)
	g.box(0,0,u,y0+2,"f7f3ea")
	g.box(0,y0+238.*k,u,v,"b9b2ac" if bus_ else "c9c0b4")
	for i in range(int(floorf(-x0/(480.*k))),int(ceilf((u-x0)/(480.*k)))):
		g.draw_texture_rect_region(g.RIDE,Rect2(x0+i*480.*k,y0,480.*k+.5,240.*k),Rect2(0,480 if bus_ else 0,960,480))
	# 앉은 손님
	var who=[[214,7,1],[292,8,0],[334,6,0],[-130,9,0],[-80,10,0],[-190,7,1]] if not bus_ else [[211,8,0],[331,6,0],[-29,10,0],[-89,7,0],[-149,9,0],[391,10,0]]
	for q in who:
		var x=x0+q[0]*k
		if x<-60*k or x>u+60*k: continue
		var bob=sin(at*5.+q[0])*.8*k*speed()
		if q[2]: g.image_cell(g.CAST2,[0,g.CH*(q[1]-6),g.CW,g.CH],x+lean*3*k,y0+192*k,g.CW*k*1.1,g.CH*k*1.1)
		else:
			var z=y0+(161. if not bus_ else 160.)*k
			for d in [-7,7]: g.box(x+(d-3.5)*k,z-3*k,7*k,20*k,"5a5866",0,int(2*k))
			for d in [-7,7]: g.box(x+(d-5)*k,z+15*k,10*k,5*k,"4a4048",0,int(2*k))
			g.image_cell(g.CAST2,[0,g.CH*(q[1]-6),g.CW,60.],x+lean*2*k,z+bob,g.CW*k,60.*k)
	# 손잡이
	g.box(0,y0+48*k,u,3*k,"a9a29a")
	for i in range(int(-x0/(36*k))-1,int((u-x0)/(36*k))+1):
		var p=Vector2(x0+(i*36+14)*k,y0+50*k)
		var a=lean*.5+sin(at*4.+i*.4)*.1*(.3+speed())
		var e=p+Vector2(sin(-a),cos(a))*15*k
		g.draw_line(p,e,Color("f7f1e2"),2.6*k,true)
		g.draw_arc(e+Vector2(0,5*k),4.6*k,0,TAU,18,Color("e8a04a"),2.4*k,true)
	# 주인공 둘
	var s=1.24*k
	for i in 2:
		var hero=i if g.state.hero==0 else 1-i
		var talking=at>1.2+i*1.9 and at<2.9+i*1.9
		var m=[6,16][i] if talking else ([1,16][i] if at>RIDE-1.4 else -1)
		g.mood=m
		g.last_mood=m
		g.side=false
		g.idle=0.
		var look=g.gaze
		g.gaze=-1
		var foot=Vector2(u*.5+(i*2-1)*43*k+lean*(9+i*4)*k,y0+(226+i*3)*k+shake.y)*g.factor
		g.draw_set_transform(foot,0,Vector2.ONE*g.factor)
		g.animal(0,0,hero,s,0,1,false,false,foot,g.factor)
		g.gaze=look
		g.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*g.factor)
		if talking:
			var word=CHAT[chat][i]
			var w=g.FONT.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+28
			var bx=clampf(u*.5+(i*2-1)*50*k,w*.5+8,u-w*.5-8)
			var by_=y0+112*k
			g.paper(bx-w*.5,by_-18,w,36,"fffaf0")
			g.poly([bx-7,by_+15,bx+7,by_+15,bx,by_+28],"fffaf0")
			g.txt(bx,by_+7,word,20)
	g.mood=-1
	g.last_mood=-1
	board(g,u,v,y0,k)

# 위에는 안내 전광판, 아래에는 노선도
func board(g,u,v,y0,k):
	var next=Towns.LIST[to].name
	var said="%s 방면, 출발합니다"%next
	if at>2.4: said=("태릉입구에서 갈아타면 금방!" if by=="rail" else "창밖으로 서울 구경 중")
	if at>RIDE-2.4: said=("이번 역은 %s, %s역입니다"%[next,next] if by=="rail" else "이번 정류장은 %s역입니다"%next)
	var w=minf(u-24,380.)
	var y=maxf(8.,minf(y0-52.,y0*.5))
	g.paper(u*.5-w*.5,y,w,42,"3a3540")
	g.txt(u*.5,y+29,said,22 if w>340 else 19,"ffcf6a")
	var stops=LINES[by].duplicate()
	if to==0: stops.reverse()
	var line_y=minf(v-34.,y0+240.*k+(v-y0-240.*k)*.5+4.)
	w=minf(u-28,560.)
	g.paper(u*.5-w*.5,line_y-30,w,56,"fffaf0")
	var a=u*.5-w*.5+30.
	var b=u*.5+w*.5-30.
	var p=clampf((at-SHUT*2.)/(RIDE-SHUT*3.-.3),0.,1.)
	p=smoothstep(0.,1.,p)*.5+p*.5
	for i in 6:
		var col="6faed0" if by=="bus" else ("b5722c" if (i<5)==(to==1) and not (to==0 and i==0) else "7d8a34")
		g.box(lerpf(a,b,i/6.)-1,line_y-11,(b-a)/6.+2,6,col)
	for i in 7:
		var x=lerpf(a,b,i/6.)
		g.oval(x,line_y-8,6.5,6.5,g.K)
		g.oval(x,line_y-8,4.4,4.4,"ffd257" if p>=i/6.-.01 else "ffffff")
		g.txt(x,line_y+17,stops[i],13 if w>420 else 11)
	var x=lerpf(a,b,p)
	if by=="bus": g.draw_texture_rect_region(g.RIDE,Rect2(x-(24. if to==1 else 24.),line_y-36-absf(sin(at*9.))*2.,48,22.4),Rect2(0,960,600,280))
	else:
		g.box(x-19,line_y-34-absf(sin(at*9.))*1.5,38,20,"f4f0e6",2,6)
		for i in 3: g.box(x-14+i*10,line_y-30-absf(sin(at*9.))*1.5,7,7,"8fc3dc",0,2)
		g.box(x-17,line_y-20-absf(sin(at*9.))*1.5,34,3,"e8a04a")

func tunnel(g,u,top,tall,k):
	g.box(0,top,u,tall,"4b4756")
	var d=far*900.*k
	for i in int(u/(70*k))+2:
		var x=fposmod(i*70.*k-d,u+140.*k)-70.*k
		g.box(x,top,9*k,tall,"413d4b")
	var blur=(6.+46.*speed())*k
	for i in int(u/(150*k))+2:
		var span=(int(u/(150*k))+2)*150.*k
		var x=fposmod(i*150.*k-d,span)-90.*k
		g.box(x,top+16*k,20*k+blur,5*k,"ffe9a8",0,int(2*k))
	for q in [40,47,56]: g.box(0,top+q*k,u,1.6*k,"615c70")
	# 떠나는 역과 다가오는 역이 창밖으로 지나간다.
	for n in 2:
		var span=480.*k*.62
		var room=4
		var x=-far*900.*k if n==0 else (rest()*900.*k)
		if n==0 and at>3. or n==1 and at<RIDE-3.: continue
		for i in room: 
			var left=u*.5-span*(room*.5-i)+x
			if left>u or left+span<0: continue
			g.draw_texture_rect_region(g.ROOM[to if n else 1-to],Rect2(left,top,span+.5,tall),Rect2(0,(7*124+4)*g.HD,480*g.HD,100*g.HD))

# 도착까지 남은 거리
func rest():
	var sum=0.
	var a=at
	while a<RIDE:
		sum+=speed_at(a)*.05
		a+=.05
	return sum

func city(g,u,top,tall,k):
	var dark=g.night
	var sky=Color("cfe9f2").lerp(Color("ffd2a8"),clampf(1.-absf(g.hour-18.)/2.5,0.,1.)).lerp(Color("4a5688"),dark)
	g.draw_rect(Rect2(0,top,u,tall),sky)
	var low=top+tall-2*k
	# 남산과 탑: 가운데쯤 천천히 지나간다.
	var hill=u*.5+(2.2-far)*150.*k*(1. if to==1 else -1.)
	g.oval(hill,low+8*k,190*k,62*k,"a9c7a0")
	g.oval(hill-120*k,low+10*k,130*k,40*k,"b8d2ac")
	g.box(hill-2*k,low-84*k,4*k,34*k,"8d879a")
	g.box(hill-7*k,low-72*k,14*k,8*k,"a59fb0",0,int(3*k))
	var turn=1. if to==1 else -1.
	for i in 14:
		var span=14*46.*k
		var x=fposmod(i*46.*k-far*110.*k*turn,span)-60.*k
		var r=g.Cells.AT["tower%d"%(i%3)]
		var h=(44+i*7%16)*k
		g.draw_texture_rect_region(g.ATLAS,Rect2(x,low-h,h*r[2]/r[3],h),Rect2(r[0],r[1],r[2],r[3]),Color(.9,.95,1.,.85))
	# 가까운 가게와 나무. 떠난 동네 가게가 지나가고 차츰 새 동네 가게가 나온다.
	var d=far*430.*k*turn
	for i in range(-22,23):
		var x=u*.5+i*104.*k-d
		if x<-90*k or x>u+90*k: continue
		var there=i*turn>7
		var r=g.Cells.AT["shop%d"%SHOPS[to if there else 1-to][posmod(i*3,7)]]
		var h=minf(r[3]*.17,86.)*k
		g.draw_texture_rect_region(g.ATLAS,Rect2(x-h*r[2]/r[3]*.5,low-h+9*k,h*r[2]/r[3],h),Rect2(r[0],r[1],r[2],r[3]))
		if g.weather.season==3: continue
		var name_=["gink","zelk"][absi(i)%2]
		var z=60.*k
		for part in ["_122","leaf_122"]:
			var q=g.Cells.AT[name_+part]
			var tint=Color.WHITE if part=="_122" else Color(Town.LEAF[g.weather.season][absi(i)%2])
			g.draw_texture_rect_region(g.ATLAS,Rect2(x+30*k,low-z+12*k,z*q[2]/q[3],z),Rect2(q[0],q[1],q[2],q[3]),tint)
	if dark>.05: g.draw_rect(Rect2(0,top,u,tall),Color(.13,.16,.4,.42*dark))
	if g.weather.moisture>.2:
		for i in 30:
			var x=fposmod(i*47.7-at*160.,u)
			var y=top+fposmod(i*31.+at*210.,tall)
			g.line(x,y,x-5*k,y+7*k,"e4f4fa",1.4*k)
