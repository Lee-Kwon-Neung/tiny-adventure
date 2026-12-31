extends "res://nest.gd"
# 골목식당(3.1). 방 0은 홀, 방 1은 주방. 주방에서는 상어가 코끝에 접시를 세우고 설거지를 한다.
# 걷기, 말풍선, 화면 배치는 집(nest.gd)의 것을 그대로 쓴다. 저장하는 것은 없다. 그림은 tools/scene.py diner가 만들고, 들어올 때 불러와 나갈 때 놓는다.
const Dish=preload("res://dinercells.gd")
const TABLE=Vector2(206,74)
const SHARK=Vector2(224,97)          # 꼬리 끝이 닿는 자리
const SINK=Vector2(136,92)
const CART=Vector2(312,96)
const MODES={"wash":[0,16,11.],"laugh":[16,6,12.],"panic":[22,4,13.],"hello":[26,4,8.],"rest":[30,1,1.]}
const LINES={
 "hi":["어서 와요~!","손님이다, 손님!","앉아요, 금방 닦아 줄게!"],
 "wash":["뽀득뽀득~","쓱쓱 싹싹~","거품이 제일 좋아","물 만난 상어라네~","기름때, 덤벼라!"],
 "clean":["반짝!","뽀드득!","새것 같지?"],
 "tap":["간지러워~!","그릇은 안 먹어요. 진짜예요.","이빨도 매일 닦아요!","지느러미에 습진 생겼어…","나 무서운 상어 아니야~"],
 "more":["더 줘, 더!","하나 더? 좋지!","아직 거뜬해!"],
 "panic":["어, 어, 어어?!","안 돼, 안 돼!"],
 "saved":["휴… 살았다","봤지? 이게 실력이야!"],
 "finish":["다 했다~! 퇴근!","오늘 설거지 끝!"],
 "again":["…또 있어?!","퇴근은… 어디에…"],
 "serve":["백반 두 개 나가요~!","받아요, 슝~!"],
 "take":["맡겨 줘!","설거지는 상어지!"]}
const ORDER=["사장님, 백반 두 개요!","배고파요~ 백반이요!","늘 먹던 걸로요!"]
const EATING=["잘 먹겠습니다!","집밥 맛이다…","계란말이는 내 거!","국물이 끝내줘","한 공기 더 될까?","설거지 소리 들으니 더 맛있어"]
const LOOKING=["상어가… 설거지를 하네?","접시를 코로 세웠어!","우리 집에도 와 주면 좋겠다","이빨이 저렇게 많은데 착해"]
var sheet
var props
var act="wash"
var act_at=0.
var act_until=0.
var say_at=0.
var dirty=7
var clean=2
var nose=2              # 코끝에 얹은 접시 수
var swing=0.            # 접시가 기우뚱하는 정도
var plate_at=0.
var gleam=-9.
var pats=0
var food=-1             # 식탁: -1 없음, 0 갓 나온 것, 1 먹는 중, 2 빈 그릇
var fly=[]              # 날아가는 접시와 쟁반
var dog=false

func setup(host):
	game=host
	rng.randomize()
	show_behind_parent=true
	visible=false
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	for k in 2: two.append({"k":k,"r":0,"x":200.,"y":FD-8.,"up":0.,"pose":-1,"run":0,"face":1,"side":false,"back":false,"stride":0.,"pop":-9.,"bk":"","bt":-9.,"dim":0.,"last":-1,"until":0.,"held":false,"fall":0.,"trip":0,"fast":false})

func save_home(): pass
func load_home(): pass

# ------------------------------------------------ 들어가고 나가기
func enter():
	game.iris(func():
		sheet=load("res://toon/shark.png")
		props=load("res://toon/diner.png")
		on=true
		visible=true
		dog=game.toby.out
		game.mode="diner"
		game.life.skit=-1
		game.life.dance=minf(game.life.dance,.01)
		visible_street(false)
		token+=1
		busy=true
		bits.clear()
		words.clear()
		later.clear()
		fly.clear()
		idle_for=0.
		food=-1
		dirty=7
		clean=2
		nose=2
		pats=0
		do_("wash",0.)
		plate_at=clock+4.
		say_at=clock+5.
		for g in two:
			calm(g)
			g.r=0
			g.x=196.+g.k*30.
			g.y=FD-6.
		arrive(token))

func leave():
	if game.t-game.iris_at<1.: return
	token+=1
	busy=true
	game.iris(func():
		on=false
		visible=false
		game.mode="walk"
		bits.clear()
		words.clear()
		fly.clear()
		sheet=null
		props=null
		visible_street(true)
		game.back=false
		game.life.follow_here()
		game.notice(any(["잘 먹었습니다~!","상어 손이 참 곱다","배부르니까 걷자!"])))

func arrive(my):
	var a=two[game.state.hero]
	var b=two[1-game.state.hero]
	if not await hold(.5,my): return
	game.audio.hit("bell",-8)
	do_("hello",1.7)
	speak("hi")
	walk_to(b,0,TABLE.x+(66. if b.k else -66.),TABLE.y-2.,my)
	if not await walk_to(a,0,TABLE.x+(66. if a.k else -66.),TABLE.y-2.,my): return
	if not await hold(.5,my): return
	await eat(a,b,my)

# 시키고, 받고, 먹고, 빈 그릇을 상어에게 던진다.
func eat(a,b,my):
	for g in two: g.face=-1 if g.k else 1
	pose(a,100+WAVE)
	pose(b,any([101,102,106]))
	tell(a,any(ORDER))
	if not await hold(1.7,my): return
	speak("serve")
	do_("laugh",1.1)
	send("meal0",SHARK+Vector2(-10,-150),1,TABLE+Vector2(0,-30),0,.95,func():
		food=0
		game.audio.hit("thud",-10)
		throw("steam",spot(0,TABLE.x,TABLE.y)+Vector2(0,-40),7)
		throw("star",spot(0,TABLE.x,TABLE.y)+Vector2(0,-40),5))
	for g in two: pose(g,102)
	if not await hold(1.5,my): return
	for g in two:
		g.up=13.
		pose(g,2 if g.k==0 else 14)
	tell(b,EATING[0])
	for i in 3:
		if not await hold(rng.randf_range(1.8,2.6),my): return
		food=1
		game.audio.hit(any(["slurp","crunch"]),-7)
		var g=two[rng.randi()%2]
		tell(g,any(EATING.slice(1)))
		throw("steam",spot(0,TABLE.x,TABLE.y)+Vector2(0,-38),3)
	if not await hold(2.,my): return
	food=2
	for g in two:
		g.up=0.
		pose(g,101)
	tell(a,any(["잘 먹었습니다!","아, 배불러~"]))
	if not await hold(1.3,my): return
	pose(a,111)
	tell(a,any(["상어야, 받아~!","설거지 부탁해요!"]))
	food=-1
	send("dish_",TABLE+Vector2(-14,-40),0,CART+Vector2(0,-90),1,.8,func(): land_plates(2))
	send("dish_",TABLE+Vector2(14,-40),0,CART+Vector2(0,-96),1,.95,func(): land_plates(1))
	if not await hold(1.5,my): return
	speak("take")
	done(my)

func land_plates(n):
	dirty=mini(11,dirty+n)
	poked["cart"]=t
	game.audio.hit("tap",-4)

# 밥을 먹고 나면 구경하거나 수다를 떨다가 또 배가 고파진다.
func live():
	token+=1
	busy=true
	chat(token)

func chat(my):
	var a=two[rng.randi()%2]
	var b=two[1-a.k]
	match rng.randi()%5:
		0,1:
			# 주방을 구경한다.
			walk_to(b,1,70.,FD-10.,my)
			if not await walk_to(a,1,372.,FD-10.,my): return
			a.face=-1
			b.face=1
			pose(a,106)
			tell(a,any(LOOKING))
			if not await hold(1.8,my): return
			pose(b,any([101,122]))
			tell(b,any(["멋지다!","나도 해 볼래","접시 떨어진다, 떨어진다…"]))
			pile()
			if not await hold(3.2,my): return
			walk_to(b,0,TABLE.x+(66. if b.k else -66.),TABLE.y-2.,my)
			if not await walk_to(a,0,TABLE.x+(66. if a.k else -66.),TABLE.y-2.,my): return
		2:
			pose(a,101)
			tell(a,any(["배 통통! 만져 봐","한 그릇 더 먹을까?"]))
			if not await hold(1.6,my): return
			pose(b,any([125,116]))
			tell(b,any(["아까 먹었잖아","배에서 또 소리 나"]))
			if not await hold(1.8,my): return
		_:
			await eat(a,b,my)
			return
	done(my)

# ------------------------------------------------ 상어
func do_(what,secs):
	act=what
	act_at=clock
	act_until=clock+secs if secs>0. else 1e9

func speak(key_,size=17):
	say(any(LINES[key_]),spot(1,SHARK.x+26.,SHARK.y)+Vector2(46,-176),size,"fff6dc",1.7,true)
	game.audio.hit("voice_boss",-6,1.25)
	say_at=clock+rng.randf_range(4.5,8.)

# 접시를 하나 더 얹는다. 많아지면 기우뚱하다가 모두 선반으로 날린다.
func pile():
	if act=="panic": return
	nose+=1
	game.audio.hit("tap",-3,1.+nose*.06)
	swing=.5+nose*.12
	if nose<6:
		speak("more")
		return
	do_("panic",1.7)
	speak("panic")
	swing=1.6
	after(1.6,func():
		var n=nose-2
		nose=2
		for i in n: send("dish",SHARK+Vector2(-42,-190-i*7),1,shelf(clean+i),1,.45+i*.1,func():
			clean+=1
			gleam=t
			game.audio.hit("bell",-9,1.+clean*.05))
		after(1.1,func():
			speak("saved")
			do_("hello",1.5)))

func shelf(i): return Vector2(304+(i%5)*22.,(46. if i<5 else 92.)-WH)

func send(what,a,ra,b,rb,secs,then): fly.append({"id":what,"a":a,"ra":ra,"b":b,"rb":rb,"at":clock,"s":secs,"then":then})

func scrub():
	if act!="wash" or clock<plate_at: return
	plate_at=clock+rng.randf_range(2.6,3.6)
	if dirty<=0:
		speak("finish")
		do_("hello",2.2)
		plate_at=clock+6.
		after(2.9,func():
			# 퇴근은 없다.
			clean=2
			dirty=8
			poked["cart"]=t
			game.audio.hit("thud",0)
			throw("dust",spot(1,CART.x,CART.y),8,.4)
			do_("panic",1.6)
			speak("again"))
		return
	dirty-=1
	throw("bubble",spot(1,SINK.x,SINK.y)+Vector2(6,-78),4)
	game.audio.hit("splash",-16,1.3)
	if clean<10: send("dish",Vector2(SINK.x+20,SINK.y-84),1,shelf(clean),1,.7,func():
		clean+=1
		gleam=t
		throw("star",org[1]/hs+shelf(clean-1)+Vector2(0,WH),2,.3)
		game.audio.hit("bell",-12,1.2))
	if rng.randf()<.35: speak("clean")

func shark_box(): return Rect2(org[1]+Vector2(SHARK.x-82,WH+SHARK.y-186)*hs,Vector2(164,190)*hs)

# ------------------------------------------------ 매 순간
func update(dt):
	t=game.t
	step_dt=dt
	if not on: return
	game.quiet=0.
	clock+=dt
	idle_for+=dt
	visible_street(false)
	layout()
	eve=game.night
	for q in later.duplicate():
		if t>=q[0]:
			later.erase(q)
			q[1].call()
	for f in fly.duplicate():
		if clock-f.at>=f.s:
			fly.erase(f)
			f.then.call()
	for b in bits:
		b.age+=dt
		b.v.y+=b.g*dt
		b.p+=b.v*dt
		if b.g>0 and b.p.y>b.floor:
			b.p.y=b.floor
			b.v=Vector2(b.v.x*.55,-b.v.y*.42 if b.v.y>50 else 0.)
	bits=bits.filter(func(b): return b.age<b.life)
	for w in words: w.age+=dt
	words=words.filter(func(w): return w.age<w.life)
	if clock>act_until: do_("wash",0.)
	swing=lerpf(swing,.16,1.-exp(-dt*1.1))
	if act=="wash" and int(clock*2.6)!=int((clock-dt)*2.6): throw("bubble",spot(1,SINK.x,SINK.y)+Vector2(4,-82),1)
	if clock>say_at: speak("wash")
	scrub()
	ticked.emit()
	if not busy and clock>next_at: live()
	queue_redraw()

# ------------------------------------------------ 손가락
func down(p):
	var hidden=idle_for>6.
	idle_for=0.
	if not hidden:
		for k in keys:
			if keys[k].has_point(p):
				game.audio.hit("tap")
				if k=="out": leave()
				if k=="rec": game.recorder.toggle()
				return
	if shark_box().has_point(p):
		if p.y<org[1].y+(WH+SHARK.y-150)*hs: pile()
		elif act!="panic":
			pats+=1
			do_("laugh" if pats%3 else "hello",1.5)
			swing=.8
			speak("tap")
			throw("heart" if pats%3==0 else "bubble",spot(1,SHARK.x,SHARK.y)+Vector2(0,-120),5)
		return
	if Rect2(org[1]+Vector2(CART.x-44,WH+CART.y-150)*hs,Vector2(88,154)*hs).has_point(p) or (room_at(p)==1 and p.y<org[1].y+92*hs):
		pile()
		return
	var g=who_at(p)
	if g!=null:
		bounce_(g,"jelly")
		tell(g,any(["헤헤","배불러~","여기 단골 할래!"]))
		return
	if food<0 and room_at(p)>=0: come(p)

func move(_p): pass
func up(_p): pass

# ------------------------------------------------ 그리기
func put_(id,x,y,s=1.,rot=0.,squash_=Vector2.ONE,mid=false,shade=Color.WHITE):
	var r=Dish.AT[id]
	var w=r[2]/HD
	var h=r[3]/HD
	draw_set_transform(Vector2(x,y)*game.factor,rot,Vector2.ONE*game.factor*hs*s*squash_)
	draw_texture_rect_region(props,Rect2(-w*.5,-h*.5 if mid else -h,w,h),Rect2(r[0],r[1],r[2],r[3]),shade)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)

func at_(r,q): return org[r]+Vector2(q.x,WH+q.y)*hs

func _draw():
	if not game or not on: return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	keys.clear()
	house()
	for b in bits: bit(b,b.p*hs,hs)
	for w in words:
		var q=w.p*hs
		var size=int(w.size*(1.+.55*maxf(0.,1.-w.age*7.)))
		var half=SIGN.get_string_size(w.s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
		var x=clampf(q.x,half+14,maxf(half+14,game.screen.x-half-14))
		if w.talk: balloon(x,maxf(q.y,46),w.s,size,q.x)
		else: bold(x,maxf(size+8.,q.y-w.age*16),w.s,size,w.col,maxi(6,int(size*.27)))
	if idle_for<6. and not game.recorder.on: menu()

func house():
	var u=game.screen.x
	var v=game.screen.y
	# 가게 앞벽과 차양. 방은 앞벽을 떼어 낸 것처럼 들여다보인다.
	draw_rect(Rect2(0,0,u,v),Color("c9a27a").lerp(Color("6a5674"),eve*.8))
	for i in int(v/34.)+1:
		draw_line(Vector2(0,i*34.),Vector2(u,i*34.),Color("b88f68").lerp(Color("5c4a68"),eve*.8),2.)
	var x0=minf(org[0].x,org[1].x)
	var y0=minf(org[0].y,org[1].y)
	var w=(RW if tall else RW*2+10)*hs
	var e=9*hs
	var n=int(ceil((w+e*4)/(30.*hs)))
	var step_=(w+e*4)/n
	box(x0+w*.5-92*hs,y0-58*hs,184*hs,34*hs,"fbe3a6",3,int(8*hs))
	txt(x0+w*.5,y0-35*hs,"골목식당",int(23*hs),"b8392f")
	for r in 2: box(org[r].x-e,org[r].y-e,RW*hs+e*2,(WH+FD)*hs+e*2,"8a6248",3,int(5*hs))
	for i in n:
		var q=x0-e*2+i*step_
		box(q,y0-24*hs,step_,20*hs,"d9584e" if i%2 else "f7f1e2",2,int(6*hs))
	room(1)
	room(0)
	for f in fly:
		var k=clampf((clock-f.at)/f.s,0.,1.)
		var a=at_(f.ra,f.a)
		var b=at_(f.rb,f.b)
		var p=a.lerp(b,k)+Vector2(0,-sin(PI*k)*54*hs)
		put_(f.id,p.x,p.y,1. if f.id=="meal0" else .62,(sin(k*PI*2.)*.14 if f.id=="meal0" else k*TAU),Vector2.ONE,true)

func ground(r,q,rx): oval(at_(r,q).x,at_(r,q).y-1,rx*hs,rx*.2*hs,"40294346")

func room(r):
	var o=org[r]
	var a=Dish.AT["hall" if r==0 else "kitchen"]
	draw_texture_rect_region(props,Rect2(o,Vector2(RW,WH+FD)*hs),Rect2(a[0],a[1],a[2],a[3]))
	if r==0:
		view_out(0)
		var lamps=o+Vector2(RW*.5,34)*hs
		preload("res://places.gd").paint(self,4,1,lamps.x,lamps.y,241*hs)
		for i in 7:
			var point=lamps+Vector2((i-3)*34,-13-2*(i-3)*(i-3))*hs
			draw_texture_rect(DISC,Rect2(point-Vector2(14,14)*hs,Vector2(28,28)*hs),false,Color(1.,.73,.29,.12+.04*sin(t*2+i)))
	else:
		for i in clean:
			var q=o+Vector2(304+(i%5)*22.,46. if i<5 else 92.)*hs
			put_("dish",q.x,q.y,.36,0.,Vector2(1,1.6))
		if t-gleam<.5 and clean>0:
			var q=o+(shelf(clean-1)+Vector2(8,WH-9))*hs
			piece("b_spark",q.x,q.y,13*hs*sin(PI*(t-gleam)/.5),c("fff6ba"))
		steamy(self,o.x+22*hs,o.y+56*hs,34*hs,30*hs,1.)
	var list=[]
	if r==0:
		list=[[TABLE.y-8.,"stools"],[TABLE.y+2.,"table"]]
		if dog: list.append([TABLE.y+36.,"toby"])
	else: list=[[SINK.y,"sink"],[SHARK.y,"shark"],[CART.y,"cart"]]
	for g in two:
		if g.r==r: list.append([g.y+.1,g])
	list.sort_custom(func(p,q): return p[0]<q[0])
	for q in list:
		if q[1] is Dictionary: person(q[1])
		else:
			match q[1]:
				"stools":
					for d in [-1,1]:
						ground(0,TABLE+Vector2(d*66,-5),18.)
						var p=at_(0,TABLE+Vector2(d*66,-4))
						put_("stool",p.x,p.y)
				"table":
					ground(0,TABLE+Vector2(0,3),84.)
					var p=at_(0,TABLE+Vector2(0,4))
					put_("table",p.x,p.y,.62)
					if food>=0:
						put_("meal%d"%food,p.x,p.y-27*hs,.72)
						if food<2: steamy(self,p.x-34*hs,p.y-66*hs,68*hs,24*hs,.8)
				"toby":
					var p=at_(0,TABLE+Vector2(-104,40))
					oval(p.x,p.y-1,18*hs,3.6*hs,"40294350")
					game.toby.paint(self,p*game.factor,hs*game.factor,"sit_beg" if food in [0,1] else "sit_smile",1)
					draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
				"sink":
					ground(1,SINK,58.)
					var p=at_(1,SINK)
					put_("sink",p.x,p.y,.9)
					put_("faucet",p.x-34*hs,p.y-83*hs)
					draw_line(p+Vector2(-43,-109)*hs,p+Vector2(-43+sin(t*9.),-85)*hs,Color("bfe6f6"),4.*hs)
				"shark":
					ground(1,SHARK,30.)
					shark()
				"cart":
					ground(1,CART,40.)
					var p=at_(1,CART)
					var sq_=wiggle("cart")
					put_("dolly",p.x,p.y,1.)
					for i in dirty: put_("dish_",p.x+sin(i*2.3)*2.6*hs+sin(t*3.)*i*.14*hs,p.y-(65+i*7.)*hs*sq_.y,.8,sin(i*1.7)*.03)
	# 밤에는 전등 아래만 환하다.
	if eve>.35:
		var k=smoothstep(.35,.95,eve)
		var full=Rect2(o,Vector2(RW,WH+FD)*hs)
		draw_rect(full,Color(.24,.12,.28,.10*k))
		glow_in(full,o+Vector2(210,96)*hs,190*hs,Color(1,.82,.46,.34*k))

func shark():
	var m=MODES[act]
	var n=m[0]+int((clock-act_at)*m[2])%int(m[1])
	if act=="rest" and fposmod(t,3.)>2.85: n+=1
	var foot=at_(1,SHARK)
	var size=Vector2(Dish.SIZE[0],Dish.SIZE[1])
	var s=hs*game.factor
	draw_set_transform(foot*game.factor,0,Vector2.ONE*s)
	draw_texture_rect_region(sheet,Rect2(-Dish.FOOT,size),Rect2((n%Dish.COLS)*size.x*HD,int(n/Dish.COLS)*size.y*HD,size.x*HD,size.y*HD))
	# 코끝에서 접시, 막대, 접시. 그 위로 더 얹은 접시가 쌓인다.
	var tip=Vector2(Dish.NOSE[n][0],Dish.NOSE[n][1])-Dish.FOOT
	var lean=sin(t*2.3)*.05*(1.+swing*2.)+sin(t*7.1)*.05*swing
	var turn=Transform2D(lean,Vector2.ONE*s,0.,foot*game.factor+tip*s)
	bit_(turn,"dish",Vector2(0,1),1.)
	var arm=turn*Transform2D(sin(t*2.9+1.)*.06*(1.+swing*2.),Vector2(-1,-11))
	bit_(arm,"stem",Vector2(0,1),1.)
	var top=arm*Transform2D(sin(t*3.7)*.05*(1.+swing*2.5),Vector2(0,-37))
	for i in nose-1: bit_(top,"dish",Vector2(sin(t*4.+i)*swing*3.,-i*6.5+1),1.)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	# 싱크대 속의 손은 거품에 덮인다.
	var p=at_(1,SINK)
	put_("foam%d"%(int(t*2.4)%2),p.x,p.y-72*hs,1.,0.,Vector2(1.,1.+.05*sin(t*5.)))

func bit_(turn,id,q,s):
	var r=Dish.AT[id]
	var w=r[2]/HD*s
	var h=r[3]/HD*s
	draw_set_transform_matrix(turn)
	draw_texture_rect_region(props,Rect2(q.x-w*.5,q.y-h,w,h),Rect2(r[0],r[1],r[2],r[3]))

func menu():
	var u=game.screen.x
	var v=game.screen.y
	key("out",u/2,v-46,150,54,"나가기","6fa9c4")
	txt(u/2,v-90,"상어와 접시를 눌러 봐요",15,"fff6db")
	if game.recorder.js!=null: key("rec",u-62,34,96,42,"녹화","b34f4a")
