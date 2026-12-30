extends "res://life.gd"
# 둘이 사는 집(2.3). 방 두 칸에 동네에서 얻은 물건을 놓으면, 둘이 그 물건으로 저절로 논다.
# 물건을 늘리려면 ITEMS와 USE에 한 줄씩, 얻는 곳은 GIFT나 FIND에, 그림은 tools/scene.py things()에 넣는다.
# 노는 장면은 정해진 순서가 없다. 물건, 누가 먼저인지, 어떻게 엮이는지(style_*)를 매번 새로 섞는다.
const Nest=preload("res://nestcells.gd")
const PIC=preload("res://toon/home.png")
const LOUNGE=preload("res://toon/lounge.png")
const Land=preload("res://town.gd")
# 방 한 칸: 폭, 벽 높이, 바닥 깊이. tools/scene.py와 같다. 바닥 물건은 (x, 벽에서 앞으로 나온 거리), 벽 물건은 (x, 천장에서 내려온 거리)
const RW=420.0
const WH=176.0
const FD=134.0
const DOOR=[380.0,40.0]
const GLASS_AT=[112.0,300.0]
const ITEMS={
 "futon":["포근한 이불","floor",""],"table":["둥근 밥상","floor",""],"cushion":["초록 방석","floor",""],
 "train":["장난감 전철","floor","대흥역 2번 출구에 들러 봐"],"fishpillow":["붕어빵 쿠션","floor","골목 붕어빵에 들러 봐"],"burner":["떡볶이 냄비","floor","대흥분식에 들러 봐"],"fridge":["작은 냉장고","floor","별빛 편의점에 들러 봐"],"drawing":["우리 둘 그림","wall","종이꽃 문구에 들러 봐"],"plant":["단풍 화분","floor","경의선숲길에 들러 봐"],"telescope":["망원경","floor","언덕 계단에 들러 봐"],
 "clock":["7호선 시계","wall","먹골역 7번 출구에 들러 봐"],"pear":["내 얼굴만 한 배","floor","배나무집 과일에 들러 봐"],"steamer":["만두 찜통","floor","뽀얀 손만두에 들러 봐"],"scroll":["붓글씨 족자","wall","먹향 붓글씨방에 들러 봐"],"rose":["장미 꽃병","floor","장미꽃빛거리에 들러 봐"],"tub":["빨간 대야와 오리","floor","중랑천 징검다리에 들러 봐"],"garland":["장미 전구","wall","장미터널에 들러 봐"],
 "tv":["고물 텔레비전","floor","길가의 쓰레기봉투를 뒤져 봐"],"sofa":["푹신한 소파","floor","길가 벤치를 눌러 봐"],"catbed":["고양이 방석","floor","길고양이를 쓰다듬어 봐"],"box":["커다란 상자","floor","택배 아저씨를 눌러 봐"],"fan":["선풍기","floor","수다 떠는 아주머니들을 눌러 봐"],"rocker":["흔들의자","floor","의자에서 조는 아저씨를 눌러 봐"],"piano":["장난감 피아노","floor","노란 유치원 버스를 눌러 봐"],"stand":["키다리 전등","floor","길가 가로등을 눌러 봐"],"books":["만화책 책장","floor","대흥의 책방을 눌러 봐"],"disco":["반짝이 공","wall","행복을 가득 채워 온 동네를 춤추게 해 봐"]}
const GIFT=[["train","fishpillow","burner","fridge","drawing","plant","telescope"],["clock","pear","steamer","scroll","rose","tub","garland"]]
const FIND={"trash":"tv","bench":"sofa","cat":"catbed","walker0":"box","ladies":"fan","keeper":"rocker","car5":"piano","lamp":"stand","shop8":"books"}
const START={"futon":[1,212.,64.],"table":[0,190.,84.],"cushion":[0,82.,50.]}
# 자리 [[가로, 앞뒤, 높이], 짝꿍], 자세, 짝꿍 자세, 하는 말, 짝꿍 말, 소리, 조각
# 자세: 0~14 lounge.png, 100부터는 거리에서 쓰는 표정(ink.gd pose_cell), 200은 뒤돌아 보기
const USE={
 "futon":[[[-31,.2,11],[31,.2,11]],[3],[3],["딱 5분만…","이불 밖은 위험해"],["10분만 더…","나도 끼워 줘"],"slip","zed"],
 "table":[[[-66,-2,0],[66,-2,0]],[2,14,1],[2,14,0],["잘 먹겠습니다!","밥은 같이 먹어야지"],["그거 내 거야","한 입만!"],"slurp","steam"],
 "cushion":[[[0,1,11],[54,1,0]],[0,3,1],[6,0],["엉덩이가 행복해","여기가 명당"],["나는 바닥이야…?","바꿔 앉자"],"slip","dust"],
 "train":[[[-88,0,0],[88,0,0]],[1,0,7],[1,5],["출발합니다~","다음 역은 이불, 이불역"],["칙칙폭폭!","빨라, 빨라!"],"rail","star"],
 "fishpillow":[[[-54,0,0],[54,0,0]],[7,3,1],[5,1],["베고 싶은데 먹고 싶어","냄새 맡아 봐. 안 나지?"],["물지 마!","진짜 물었어?!"],"pop","heart"],
 "burner":[[[-62,-2,0],[62,-2,0]],[2,14],[2,14],["보글보글 소리 좋다","국물이 끝내줘"],["떡 세 개 남았다","마지막은 가위바위보!"],"sizzle","steam"],
 "fridge":[[[0,10,0],[52,12,0]],[200],[100,125],["뭐 먹지…","문 여니까 시원하다"],["전기세 나가!","또 먹어?"],"open","milk"],
 "drawing":[[[-22,14,0],[28,14,0]],[200],[200],["우리 좀 닮았다","내가 더 크게 나왔네"],["내 귀 두 개 맞지?","볼수록 웃겨"],"page","heart"],
 "plant":[[[-48,3,0],[48,3,0]],[106,122],[124,101],["쑥쑥 자라라~","잎이 하나 더 났어!"],["어제랑 똑같은데","말 걸면 잘 자란대"],"page","leaf"],
 "telescope":[[[-48,3,0],[58,3,0]],[106,102],[104,125],["보인다, 보여!","저기 붕어빵 별이다"],["나도, 나도 볼래","그거 가로등이야"],"sparkle","star"],
 "clock":[[[-24,14,0],[28,14,0]],[200],[200],["벌써 이런 시간?!","째깍째깍…"],["아직 놀 시간이야","배꼽시계가 더 정확해"],"tap","star"],
 "pear":[[[-58,0,0],[58,0,0]],[2,7],[5,2],["아삭! 달다!","먹어도 먹어도 배"],["배가 배만 해졌어","반대쪽은 내 거"],"crunch","drop"],
 "steamer":[[[-60,0,0],[60,0,0]],[2,14],[2,7],["앗 뜨뜨, 맛있다","후후 불어서 한입"],["열세 개째야…","내 만두 어디 갔어?"],"slurp","steam"],
 "scroll":[[[-24,14,0],[28,14,0]],[200],[200],["'먹고 자'… 명언이다","오늘도 가르침대로"],["벌써 지키고 있네","자는 건 내가 1등"],"page","paper"],
 "rose":[[[-42,3,0],[42,3,0]],[122,106],[122,117],["흐음~ 장미 향기","오늘은 우아하게"],["에… 에취!","나보다 예뻐…?"],"sparkle","petal"],
 "tub":[[[-24,.2,22],[22,.2,22]],[1,7,0],[1,0,5],["어푸어푸~","오리 대장님, 출발!"],["물 튀잖아!","등 밀어 줄까?"],"splash","drop"],
 "garland":[[[-30,16,0],[30,16,0]],[200],[200],["반짝반짝해","매일 축제 같다"],["소원 빌어도 돼?","전구가 열한 개야"],"sparkle","petal"],
 "tv":[[[-74,22,0],[74,22,0]],[8],[8],["저기서 넘어질걸?","아하하하!"],["쉿, 중요한 장면이야","채널 돌리지 마~"],"tap","note"],
 "sofa":[[[-34,1,16],[34,1,16]],[0,1,3],[0,4,7],["소파랑 한 몸이 됐어","일어나기 싫다…"],["나도 옮았어","조금만 옆으로 가 봐"],"slip","heart"],
 "catbed":[[[-52,2,0],[52,2,0]],[7,0],[7,5],["골골 소리 난다","너무 귀여워…"],["쉿, 잠들었어","나한테도 와 줘"],"meow","heart"],
 "box":[[[0,.2,22],[76,4,0]],[5,1],[102,124],["아무도 없습니다","여긴 내 비밀기지"],["귀 다 보여","택배 왔나?"],"boing","box"],
 "fan":[[[-54,6,0],[54,6,0]],[1,3],[1,6],["아 아 아 아~","우 주 인 이 다"],["나 한 테 도 바 람~","머리 다 날려!"],"whoosh","fluff"],
 "rocker":[[[2,1,24],[68,3,0]],[3,0,4],[125,0],["흔들… 흔들…","나는 이제 할아버지다"],["내가 밀어 줄까?","멀미 안 나?"],"slip","zed"],
 "piano":[[[0,-2,30],[84,3,0]],[9],[130],["신청곡 받습니다~","도 미 솔 도~"],["랄라라~","춤이 절로 나와!"],"bell","note"],
 "stand":[[[-42,3,0],[42,3,0]],[4,0],[3,4],["불빛이 따뜻해","책 읽기 딱 좋다"],["쿨…","한 장만 더 읽어 줘"],"tap","star"],
 "books":[[[-60,3,0],[60,3,0]],[4],[4,1,5],["이 장면 최고야","다음 권 어디 있어?"],["결말 말하지 마!","주인공이 나 닮았어"],"page","paper"],
 "disco":[[[-34,54,0],[34,54,0]],[130],[132],["춤추는 시간~!","오늘 밤은 안 재운다"],["엉덩이를 흔들어!","이게 바로 뽕짝이지"],"tada","note"]}
const FRONT=["tub","box"]
signal ticked
var clock=0.0
var owned={}          # 얻은 물건: null이면 상자에, [방, x, y]면 놓여 있다
var papers=[[0,0],[3,1]]    # 방마다 벽지와 바닥
var two=[]
var token=0
var busy=false
var next_at=1.0
var last_style=-1
var last_item=""
var on=false
var deco=false
var tray=0
var drag=""
var drag_from=null
var drag_at=Vector2.ZERO
var grab=null         # 손가락으로 든 주인공
var press_at=-9.0
var press_p=Vector2.ZERO
var idle_for=0.0
var fresh=""          # 마지막에 놓은 물건
var cards=[]
var card_at=-9.0
var hs=1.0
var org=[Vector2.ZERO,Vector2.ZERO]
var tall=true
var opened=[-9.0,-9.0]
var using={}          # 지금 쓰고 있는 물건: 언제까지
var poked={}
var channel=0
var bites=0
var dark=false
var asleep=false
var eve=0.0           # 창밖의 어두움. 불을 끄면 밖도 밤이 된다.
var flying=null
var view_to=0
var cat={"r":0,"x":0.,"y":0.,"wake":-9.}
var hopeful=[]
var keys={}           # 집에서 누르는 단추. 거리의 buttons는 매 순간 비워지므로 따로 둔다.

func setup(host):
	game=host
	rng.randomize()
	show_behind_parent=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	for k in 2: two.append({"k":k,"r":0,"x":320.+k*30.,"y":60.,"up":0.,"pose":-1,"run":0,"face":1,"side":false,"back":false,"stride":0.,"pop":-9.,"bk":"","bt":-9.,"dim":0.,"last":-1,"until":0.,"held":false,"fall":0.,"trip":0,"fast":false})
	for id in START: owned[id]=START[id].duplicate()
	load_home()

# ------------------------------------------------ 저장: 이 기기의 브라우저에만 남는다
func headless(): return DisplayServer.get_name()=="headless"
func save_home():
	if headless(): return
	var f=FileAccess.open("user://home.json",FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"items":owned,"papers":papers}))

func load_home():
	if headless() or not FileAccess.file_exists("user://home.json"): return
	var d=JSON.parse_string(FileAccess.get_file_as_string("user://home.json"))
	if not d is Dictionary: return
	if d.get("items") is Dictionary:
		for id in d["items"]:
			if not ITEMS.has(id): continue
			var v=d["items"][id]
			owned[id]=[clampi(int(v[0]),0,1),float(v[1]),float(v[2])] if v is Array and v.size()==3 else null
	if d.get("papers") is Array and d["papers"].size()==2:
		for r in 2:
			if d["papers"][r] is Array and d["papers"][r].size()==2: papers[r]=[posmod(int(d["papers"][r][0]),4),posmod(int(d["papers"][r][1]),4)]

# ------------------------------------------------ 물건 얻기
func gain(id):
	if owned.has(id): return
	owned[id]=null
	cards.append(id)
	hopeful.append(id)
	save_home()

func gift(town,spot): gain(GIFT[town][spot])
func found(key,o):
	if key=="shop" and o!=null: key="shop%d"%o.data[1]
	if FIND.has(key): gain(FIND[key])

# ------------------------------------------------ 들어가고 나가기
func enter():
	if game.toby.refuse(): return
	game.iris(func():
		on=true
		game.mode="home"
		game.life.skit=-1
		game.life.dance=minf(game.life.dance,.01)
		visible_street(false)
		token+=1
		busy=true
		deco=false
		dark=false
		asleep=false
		using.clear()
		bits.clear()
		words.clear()
		idle_for=0.
		bites=0
		for g in two:
			calm(g)
			g.r=0
			g.x=DOOR[0]
			g.y=3.
			g.dim=.7
		opened[0]=clock+1.6
		game.dress_now("")
		game.toby.arrive()
		arrive(token))

func arrive(my):
	var a=two[game.state.hero]
	var b=two[1-game.state.hero]
	b.dim=.8
	if not await hold(.5,my): return
	game.audio.hit("door",-6)
	tell(a,["다녀왔습니다~!","아, 집이다!","역시 집이 최고야"][rng.randi()%3])
	if not await walk_to(a,0,250.,70.,my): return
	walk_to(b,0,316.,62.,my)
	pose(a,100+WAVE,1.)
	if not await hold(1.1,my): return
	if not hopeful.is_empty(): tell(b,"새 물건 놓아 보자!")
	else: tell(b,["배고프다…","손 씻고 놀자!","누가 불 켜 뒀어?","이불이 나를 불러"][rng.randi()%4])
	if not await hold(1.2,my): return
	done(my)

func leave():
	if game.t-game.iris_at<1.: return
	token+=1
	busy=true
	deco=false
	game.iris(func():
		on=false
		game.mode="walk"
		bits.clear()
		words.clear()
		visible_street(true)
		game.state.pos=game.PORCH
		game.camera=game.state.pos
		game.face=-1      # 짝꿍이 출구 쪽이 아니라 길 쪽에 선다
		game.back=false
		game.life.follow_here()
		game.notice(["산책 가자!","문 잠갔지?","오늘은 뭘 주워 올까?"][rng.randi()%3]))

func visible_street(yes):
	for o in [game.weather,game.lamps,game.life]: o.visible=yes

# ------------------------------------------------ 둘의 움직임. 기다리는 함수는 token이 바뀌면 거짓을 돌려주고 멈춘다.
func calm(g):
	g.pose=-1
	g.run=0
	g.up=0.
	g.side=false
	g.back=false
	g.dim=0.
	g.held=false

func hold(secs,my):
	var goal=clock+secs
	while clock<goal:
		await ticked
		if my!=token: return false
	return my==token

func pose(g,n,secs=0.):
	if n==200:
		g.pose=-1
		g.back=true
		g.side=false
	else:
		g.back=false
		if g.pose!=n: g.pop=t
		g.pose=n
	g.until=clock+secs if secs>0. else 1e9

# 조각이 집 밖 마당으로 떨어지지 않게 방바닥에서 멈춘다.
func throw(kind,p,n,up=1.0):
	var before=bits.size()
	super.throw(kind,p,n,up)
	var r=maxi(0,room_at(p*hs))
	for i in range(mini(before,maxi(0,bits.size()-n)),bits.size()): bits[i].floor=minf(bits[i].floor,org[r].y/hs+WH+FD-6.)

func bounce_(g,kind):
	g.bk=kind
	g.bt=t

func tell(g,s,size=17):
	var up=88. if g.pose<0 or g.pose>=100 or g.pose in [11,12] else 74.
	say(s,spot(g.r,g.x,g.y)+Vector2(0,-up-g.up),size,"fff6dc",1.5,true)
	game.audio.hit("voice_"+["lion","bunny"][g.k],-5,rng.randf_range(.92,1.1))

func shout_(g,s,size=30,col="ffe08a"): say(s,spot(g.r,g.x,g.y)+Vector2(0,-96-g.up),size,col)

func spot(r,x,y): return org[r]/hs+Vector2(x,WH+y)

func walk_to(g,r,x,y,my,fast=false):
	g.up=0.
	g.pose=-1
	g.back=false
	x=clampf(x,24.,RW-24.)
	y=clampf(y,3.,FD-6.)
	g.run=1
	# 새 걸음이 시작되면 하던 걸음은 그만둔다.
	g.trip+=1
	var trip_=g.trip
	while true:
		var through=g.r!=r
		var goal=Vector2(DOOR[g.r],3.) if through else Vector2(x,y)
		g.dim=move_toward(g.dim,0.,step_dt*2.)
		var d=goal-Vector2(g.x,g.y)
		if d.length()<3.:
			if not through: break
			# 문으로 나가 옆방 문으로 들어온다.
			opened[g.r]=clock+.5
			game.audio.hit("open",-12)
			for n in 2:
				var from=clock
				if n==1:
					g.r=r
					g.x=DOOR[r]
					opened[r]=clock+.6
				while clock-from<.22:
					g.dim=clampf((clock-from)/.22,0.,1.)*.8 if n==0 else .8*(1.-(clock-from)/.22)
					await ticked
					if g.trip!=trip_: return false
					if my!=token:
						g.dim=0.
						g.run=0
						return false
			g.dim=0.
			continue
		var speed=(250. if fast else 128.)*step_dt
		var m=d.limit_length(speed)
		g.x+=m.x
		g.y+=m.y
		g.side=absf(d.x)>absf(d.y)*.9
		g.back=not g.side and d.y<0.
		if absf(d.x)>2.: g.face=int(signf(d.x))
		var before=int(g.stride/3.)
		g.stride+=step_dt*(17. if fast else 11.)
		if int(g.stride/3.)!=before: game.audio.hit("step_alley%d"%(1+before%2),-13,rng.randf_range(.95,1.1))
		g.fast=fast
		await ticked
		if g.trip!=trip_: return false
		if my!=token:
			g.run=0
			g.side=false
			g.back=false
			return false
	g.run=0
	g.side=false
	g.back=false
	return true
var step_dt=.016

func seat(g,id,n,my,fast=false):
	var o=owned[id]
	var s=USE[id][0][n]
	var y=(o[2]+s[1]) if ITEMS[id][1]=="floor" else float(s[1])
	# 반짝이 공은 방 한가운데에서 춤춘다.
	var mid=210. if id=="disco" else float(o[1])
	if not await walk_to(g,o[0],mid+s[0],y,my,fast): return false
	# 옆에 앉을 때 방 밖으로 나가지 않게 걸음이 멈춘 자리를 그대로 쓴다.
	if ITEMS[id][1]=="floor" and absf(s[0])<36.: g.x=o[1]+s[0]
	if ITEMS[id][1]=="floor": g.y=clampf(o[2]+s[1],2.,FD-4.)
	g.up=float(s[2])
	if s[2]>0: bounce_(g,"jelly")
	return true

func any(list): return list[rng.randi()%list.size()]
func placed_(): return owned.keys().filter(func(id): return owned[id]!=null)
func at_item(id):
	var o=owned.get(id)
	if o==null: return spot(0,210.,60.)
	return spot(o[0],o[1],o[2]) if ITEMS[id][1]=="floor" else org[o[0]]/hs+Vector2(o[1],o[2])

func use(id,secs):
	using[id]=clock+secs
	if id=="tv": channel=rng.randi()%5
	if id=="telescope": view_to=rng.randi()%6

func done(my):
	if my!=token: return
	busy=false
	next_at=clock+rng.randf_range(.7,2.2)
	for g in two: if g.up<=0. and not asleep: calm(g)

# ------------------------------------------------ 저절로 논다
func live():
	busy=true
	var my=token
	if dark:
		await night_play(my)
		return
	var list=placed_()
	var id=""
	if fresh!="" and owned.get(fresh)!=null:
		id=fresh
		fresh=""
	elif list.size()>0 and rng.randf()<.86:
		for n in 6:
			id=any(list)
			if id!=last_item: break
	last_item=id
	var a=two[rng.randi()%2]
	var b=two[1-a.k]
	if id=="":
		await call(any(["free_janken","free_roll","free_tag","free_stare","free_dance"]),a,b,my)
	else:
		var style=rng.randi()%6
		if style==last_style: style=(style+1+rng.randi()%5)%6
		last_style=style
		var own="own_"+id
		if has_method(own) and rng.randf()<.42: await call(own,a,b,id,my)
		else: await call(["style_together","style_grab","style_prank","style_boast","style_doze","style_late"][style],a,b,id,my)
	done(my)

# 쓰는 동안 소리와 조각을 흘리고 자세를 바꾼다.
func enjoy(g,id,poses,secs,my,loud=true):
	var goal=clock+secs
	var beat=clock
	use(id,secs)
	while clock<goal:
		if clock>=beat:
			beat=clock+rng.randf_range(.7,1.3)
			pose(g,any(poses))
			effect(id,g)
			if loud and rng.randf()<.7: noise(id)
		await ticked
		if my!=token: return false
	return true

func noise(id):
	var n=USE[id][5]
	game.audio.hit(n,{"rail":-15,"sizzle":-15,"tada":-14,"whoosh":-10,"meow":-12}.get(n,-9),rng.randf_range(.9,1.15))

func effect(id,g):
	var p=at_item(id)
	match id:
		"piano":
			game.audio.hit("bell",-9,[.75,.84,1.,1.12,1.26,1.5][rng.randi()%6])
			throw("note",p+Vector2(0,-60),2)
		"table": throw(any(["fish","bread","orange","rice"]),p+Vector2(0,-34),1,.5)
		"tub": throw("drop",p+Vector2(0,-24),5,.8)
		"sofa","rocker","futon": throw(USE[id][6],spot(g.r,g.x,g.y)+Vector2(0,-60-g.up),1)
		_: throw(USE[id][6],p+Vector2(0,-46 if ITEMS[id][1]=="floor" else 0),2,.6)

# 1 사이좋게
func style_together(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	pose(a,any(USE[id][1]))
	tell(a,any(USE[id][3]))
	if not await enjoy(a,id,USE[id][1],1.6,my): return
	while b.run:
		await ticked
		if my!=token: return
	pose(b,any(USE[id][2]))
	tell(b,any(USE[id][4]))
	if not await pair(a,b,id,rng.randf_range(2.4,4.6),my): return
	if rng.randf()<.4:
		throw("heart",spot(a.r,(a.x+b.x)/2,a.y)+Vector2(0,-70),6)
		game.audio.hit("sparkle",-8)
		if not await hold(.9,my): return

func pair(a,b,id,secs,my):
	enjoy(b,id,USE[id][2],secs,my,false)
	return await enjoy(a,id,USE[id][1],secs,my)

# 2 자리 다툼
func style_grab(a,b,id,my):
	if not await seat(a,id,0,my): return
	tell(a,any(USE[id][3]))
	if not await enjoy(a,id,USE[id][1],1.7,my): return
	if not await walk_to(b,a.r,a.x+(58. if a.x<RW/2 else -58.),a.y+3.,my,true): return
	pose(b,100+ROAR)
	bounce_(b,"long")
	shout_(b,any(["내 차례야!","비켜 비켜!","혼자만 하기냐!"]),26,"ff8f7d")
	game.audio.hit("roar",-8)
	if not await hold(.9,my): return
	# 엉덩이로 밀어낸다.
	var way=signf(a.x-b.x)
	game.audio.hit("boing",-3)
	throw("star",spot(a.r,a.x,a.y)+Vector2(0,-40),7)
	a.up=0.
	pose(a,114)
	var from=a.x
	var goal=clampf(a.x+way*120.,24.,RW-24.)
	var start=clock
	while clock-start<.5:
		var q=(clock-start)/.5
		a.x=lerpf(from,goal,q)
		a.up=sin(PI*q)*46.
		await ticked
		if my!=token: return
	a.up=0.
	pose(a,115)
	bounce_(a,"flat")
	game.audio.hit("thud",-3)
	if not await seat(b,id,0,my): return
	pose(b,any(USE[id][1]))
	tell(b,any(["헤헤, 따뜻하다","역시 여기야","승리!"]))
	if not await hold(1.2,my): return
	pose(a,any([117,100+SULK,100+MELT]))
	if a.pose==117: game.audio.hit("cry",-8)
	if not await enjoy(b,id,USE[id][1],1.8,my): return
	if rng.randf()<.7:
		tell(b,any(["…같이 하자","미안, 반씩 쓰자","울지 마~"]))
		if not await hold(1.1,my): return
		if not await seat(a,id,1,my): return
		pose(a,100+LOVE if a.up<=0 else 7)
		if not await pair(b,a,id,2.2,my): return
	else:
		tell(a,any(["두고 보자…","이따가 뺏을 거야","흥, 재미없어 보여"]))
		if not await hold(1.6,my): return

# 3 뒤에서 왁!
func style_prank(a,b,id,my):
	if not await seat(a,id,0,my): return
	tell(a,any(USE[id][3]))
	enjoy(a,id,USE[id][1],3.6,my)
	if not await walk_to(b,a.r,clampf(a.x+(64. if rng.randf()<.5 else -64.),30.,RW-30.),maxf(3.,a.y-5.),my): return
	pose(b,100+SMIRK)
	tell(b,any(["쉿…","후후후…","하나, 둘…"]),15)
	if not await hold(1.4,my): return
	pose(b,116)
	shout_(b,any(["왁!!","까꿍!!","어흥!!"]),44,"ff8f7d")
	game.audio.hit("gasp",-1)
	using.erase(id)
	a.up=0.
	pose(a,114)
	bounce_(a,"long")
	throw("spark",spot(a.r,a.x,a.y)+Vector2(0,-60),9)
	if not await hold(1.1,my): return
	if rng.randf()<.5:
		pose(a,115)
		bounce_(a,"flat")
		game.audio.hit("fall",-5)
		tell(b,any(["어… 괜찮아?","영혼 나갔다","너무 놀랐나?"]))
		if not await hold(1.6,my): return
		pose(b,104)
		if not await hold(.8,my): return
	else:
		await chase(a,b,my)
	if my==token: await laugh(a,b,my)

func chase(a,b,my):
	shout_(a,any(["너 이리 와!","거기 서!","잡히면 간지럼이야!"]),24,"ffb27a")
	var r=a.r
	for n in 3:
		var x=rng.randf_range(40.,380.)
		walk_to(b,r,x,rng.randf_range(20.,120.),my,true)
		if not await hold(.35,my): return
		if not await walk_to(a,r,x+30.,rng.randf_range(20.,120.),my,true): return
		throw("dust",spot(a.r,a.x,a.y),3,.4)
	while b.run:
		await ticked
		if my!=token: return
	tell(a,any(["헉… 헉…","잡았다!","더는… 못 뛰어…"]))
	pose(a,104)
	pose(b,104)
	if not await hold(1.1,my): return

func laugh(a,b,my):
	for g in [a,b]:
		g.up=0.
		pose(g,any([101,116,1]))
		bounce_(g,"jelly")
	game.audio.hit("giggle",-4)
	throw("star",spot(a.r,a.x,a.y)+Vector2(0,-70),5)
	await hold(1.5,my)

# 4 으스대다 꽈당
func style_boast(a,b,id,my):
	if not await seat(a,id,0,my): return
	seat(b,id,1,my)
	pose(a,any([106,100+SMIRK]))
	tell(a,any(["잘 봐, 내가 전문가야","한 손으로도 한다","눈 감고도 하지"]))
	if not await hold(1.6,my): return
	while b.run:
		await ticked
		if my!=token: return
	pose(b,any([100+BLANK,101]) if b.up<=0 else 0)
	if not await enjoy(a,id,USE[id][1],1.3,my): return
	a.up=0.
	var lose=rng.randf()<.75
	if lose:
		pose(a,114)
		bounce_(a,"long")
		shout_(a,any(["어어어?!","미끄덩~","앗차차!"]),30)
		game.audio.hit("slip",-2)
		if not await hold(.7,my): return
		pose(a,115)
		bounce_(a,"flat")
		game.audio.hit("thud",-1)
		throw("dust",spot(a.r,a.x,a.y),9,.5)
		if not await hold(.9,my): return
		pose(b,any([116,100+BLANK,100+SMIRK]) if b.up<=0 else 1)
		tell(b,any(["전문가라며?","…못 본 걸로 할게","10점 만점에 2점","괜찮아, 멋있었어"]))
		game.audio.hit("giggle",-6)
		if not await hold(1.4,my): return
		pose(a,any([142,100+SULK,100+MELT]))
		if not await hold(1.5,my): return
	else:
		pose(a,116)
		throw("confetti",spot(a.r,a.x,a.y)+Vector2(0,-80),16)
		game.audio.hit("applause",-6)
		pose(b,102 if b.up<=0 else 5)
		tell(b,any(["진짜네?!","스승님!","한 번 더 해 봐!"]))
		if not await hold(2.,my): return

# 5 놀다가 스르르
func style_doze(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	if not await enjoy(a,id,USE[id][1],1.6,my): return
	pose(a,3)
	tell(a,any(["눈이 스르르…","하암…","조금만 눈 감고…"]),15)
	if not await hold(1.6,my): return
	while b.run:
		await ticked
		if my!=token: return
	b.up=0.
	pose(b,any([100+BLANK,125]))
	tell(b,any(["자?","…진짜 자네","낙서할까?"]),15)
	if not await snore(a,1.8,my): return
	if rng.randf()<.5:
		b.y=a.y+1.
		pose(b,109)
		game.audio.hit("page",-6)
		throw("heart",spot(a.r,a.x,a.y)+Vector2(0,-60),4)
		tell(b,"이불 덮어 줘야지",15)
		if not await snore(a,1.8,my): return
	else:
		game.audio.hit("giggle",-10)
		pose(b,101)
		if not await snore(a,1.2,my): return
		a.up=0.
		pose(a,102)
		bounce_(a,"long")
		tell(a,any(["안 잤어!","나 뭐 했어?","눈만 감은 거야!"]))
		if not await hold(1.5,my): return

func snore(g,secs,my):
	var goal=clock+secs
	var beat=clock
	while clock<goal:
		if clock>=beat:
			beat=clock+.8
			throw("zed",spot(g.r,g.x,g.y)+Vector2(18,-62-g.up),1)
		await ticked
		if my!=token: return false
	return true

# 6 혼자 신났다가 뒤늦게 합류
func style_late(a,b,id,my):
	var other=any(placed_())
	seat(b,other,0,my)
	if not await seat(a,id,0,my): return
	tell(a,any(USE[id][3]))
	if not await enjoy(a,id,USE[id][1],2.2,my): return
	while b.run:
		await ticked
		if my!=token: return
	pose(b,any(USE[other][1]))
	use(other,2.)
	if not await enjoy(a,id,USE[id][1],1.6,my): return
	tell(a,any(["야~ 이거 봐!","빨리 와 봐!","여기 진짜 재밌어!"]))
	pose(a,1 if a.up>0 else 101)
	if not await hold(.9,my): return
	pose(b,102 if b.up<=0 else 5)
	if not await hold(.4,my): return
	if not await seat(b,id,1,my,true): return
	tell(b,any(USE[id][4]))
	if not await pair(a,b,id,2.8,my): return

# ------------------------------------------------ 물건이 없어도 논다
func meet(a,b,my,gap=64.):
	var x=clampf(a.x,90.,330.)
	var y=clampf(a.y,40.,110.)
	walk_to(b,a.r,x+gap/2,y,my)
	if not await walk_to(a,a.r,x-gap/2,y,my): return false
	while b.run:
		await ticked
		if my!=token: return false
	return true

func free_janken(a,b,my):
	if not await meet(a,b,my,74.): return
	tell(a,any(["진 사람이 설거지!","진 사람이 불 끄기!","진 사람이 간식 사기!"]))
	if not await hold(1.3,my): return
	for s in ["가위","바위","보!"]:
		say(s,spot(a.r,(a.x+b.x)/2,a.y)+Vector2(0,-104),28,"ffe08a",.5)
		game.audio.hit("tap",-4)
		pose(a,136)
		pose(b,136)
		bounce_(a,"jelly")
		bounce_(b,"jelly")
		if not await hold(.5,my): return
	var win=[a,b][rng.randi()%2]
	var lose=b if win==a else a
	pose(win,116)
	pose(lose,any([117,100+MELT,115]))
	shout_(win,"이겼다!!",32)
	game.audio.hit("tada",-6)
	throw("confetti",spot(win.r,win.x,win.y)+Vector2(0,-80),12)
	if not await hold(1.8,my): return
	tell(lose,any(["삼세판!","한 번만 봐줘…","무효야, 무효!"]))
	if not await hold(1.4,my): return

func free_roll(a,b,my):
	if not await meet(a,b,my,100.): return
	pose(a,13)
	tell(a,any(["데굴데굴~","바닥이 시원해","아무것도 안 할래"]))
	if not await hold(1.4,my): return
	pose(b,13)
	game.audio.hit("slip",-8)
	tell(b,any(["나도~","여기서 살자","천장에 얼룩 있다"]))
	if not await hold(3.2,my): return
	if rng.randf()<.5:
		game.audio.hit("belly",-2)
		say("꼬르르륵",spot(a.r,a.x,a.y)+Vector2(0,-70),30,"ffb27a")
		if not await hold(.6,my): return
		pose(b,101)
		pose(a,142)
		if not await hold(1.4,my): return

func free_tag(a,b,my):
	if not await meet(a,b,my): return
	pose(b,125)
	say("톡",spot(a.r,a.x,a.y)+Vector2(10,-70),22)
	game.audio.hit("pop",-4)
	tell(b,any(["네가 술래!","잡아 봐라~"]))
	if not await hold(.8,my): return
	await chase(a,b,my)
	if my==token: await laugh(a,b,my)

func free_stare(a,b,my):
	if not await meet(a,b,my,60.): return
	tell(a,"먼저 웃는 사람이 지는 거다")
	if not await hold(1.4,my): return
	pose(a,100+BLANK)
	pose(b,100+BLANK)
	say("…",spot(a.r,(a.x+b.x)/2,a.y)+Vector2(0,-104),36)
	if not await hold(1.7,my): return
	var c=[a,b][rng.randi()%2]
	pose(c,any([100+DIZZY,114,100+ROAR,100+LOVE]))
	bounce_(c,"long")
	game.audio.hit("boing",-6)
	if not await hold(.9,my): return
	pose(b if c==a else a,116)
	shout_(b if c==a else a,"푸하하하!",32)
	game.audio.hit("giggle",-2)
	if not await hold(1.9,my): return

func free_dance(a,b,my):
	if not await meet(a,b,my,80.): return
	tell(a,any(["갑자기 춤추고 싶다","이 노래 좋다~"]))
	await dance_(a,b,4.2,my)

func dance_(a,b,secs,my):
	var goal=clock+secs
	var n=0
	while clock<goal:
		pose(a,130+n%4)
		pose(b,130+(n+2)%4)
		if n%2==0: game.audio.hit("clap",-12)
		if n%3==0: throw("note",spot(a.r,(a.x+b.x)/2,a.y)+Vector2(rng.randf_range(-60,60),-80),1)
		n+=1
		if not await hold(.26,my): return

# ------------------------------------------------ 물건마다 따로 있는 장난
# 베개 싸움
func own_fishpillow(a,b,id,my):
	if not await seat(a,id,0,my): return
	if not await walk_to(b,a.r,a.x+(170. if a.x<RW/2 else -170.),a.y+6.,my): return
	var o=owned[id]
	var hits=0
	for n in 2+rng.randi()%4:
		var from=a if n%2==0 else b
		var to=b if n%2==0 else a
		pose(from,11)
		tell(from,any(["받아라!","간다~!","붕어 슛!"]),15)
		if not await hold(.55,my): break
		pose(from,101)
		flying={"a":spot(from.r,from.x,from.y)+Vector2(0,-66),"b":spot(to.r,to.x,to.y)+Vector2(0,-36),"at":clock}
		game.audio.hit("whoosh",-3)
		if not await hold(.42,my): break
		flying=null
		if rng.randf()<.7:
			hits+=1
			pose(to,any([114,115,100+DIZZY]))
			bounce_(to,"flat")
			game.audio.hit("thud",-3)
			throw("feather",spot(to.r,to.x,to.y)+Vector2(0,-50),12)
			shout_(to,any(["퍽!","으악!","푸흡"]),30)
		else:
			pose(to,11)
			shout_(to,"잡았다!",24)
			game.audio.hit("clap",-3)
		if not await hold(.7,my): break
	flying=null
	if my!=token: return
	o=owned.get(id)
	if o!=null:
		game.audio.hit("pop",-6)
	await laugh(a,b,my)

# 숨바꼭질
func own_box(a,b,id,my):
	if not await seat(a,id,0,my): return
	pose(a,5)
	tell(a,any(["아무도 없습니다","저는 상자입니다"]),15)
	if not await walk_to(b,1-owned[id][0],210.,70.,my): return
	pose(b,102)
	tell(b,any(["어디 갔지?","나 찾는다~!"]))
	if not await hold(1.2,my): return
	if not await walk_to(b,owned[id][0],owned[id][1]+(90. if owned[id][1]<RW/2 else -90.),owned[id][2]+4.,my): return
	pose(b,100+BLANK)
	tell(b,any(["흠… 여긴 없네","수상한 상자다"]))
	pose(a,3 if rng.randf()<.3 else 0)
	if not await hold(1.5,my): return
	game.audio.hit("boing",-2)
	pose(a,1)
	bounce_(a,"long")
	throw("confetti",at_item(id)+Vector2(0,-60),14)
	shout_(a,"짜잔!!",40)
	pose(b,114)
	bounce_(b,"long")
	if not await hold(1.4,my): return
	a.up=0.
	await laugh(a,b,my)

# 매운맛 대결
func own_burner(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	tell(a,any(["안 매워. 하나도 안 매워","이 정도는 간식이지"]))
	if not await enjoy(a,id,[2],1.8,my): return
	while b.run:
		await ticked
		if my!=token: return
	pose(a,100+BLANK)
	if not await hold(.7,my): return
	pose(a,126)
	bounce_(a,"long")
	throw("fire",spot(a.r,a.x,a.y)+Vector2(0,-74),12)
	game.audio.hit("fire",-2)
	shout_(a,"매워어어!!",42,"ff8f7d")
	pose(b,5)
	if not await hold(1.4,my): return
	if owned.get("fridge")!=null:
		if not await seat(a,"fridge",0,my,true): return
		pose(a,200)
		use("fridge",2.2)
		game.audio.hit("open",-4)
		tell(a,"물! 우유! 아무거나!")
		if not await hold(1.6,my): return
		pose(a,108)
	else:
		pose(a,117)
		game.audio.hit("cry",-6)
	pose(b,2)
	tell(b,any(["(혼자 다 먹는 중)","남은 건 내 거~"]))
	if not await hold(2.2,my): return

# 채널 싸움
func own_tv(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	if not await enjoy(a,id,[8],1.8,my): return
	while b.run:
		await ticked
		if my!=token: return
	pose(b,8)
	for n in 4:
		var g=[a,b][n%2]
		channel=(channel+1)%5
		using[id]=clock+4.
		game.audio.hit("tap",-2)
		bounce_(g,"jelly")
		tell(g,any(["축구 봐야지","드라마 할 시간!","만화 볼래","요리 방송!","날씨만 보고"]),15)
		if not await hold(.95,my): return
	channel=0
	say("지지직…",at_item(id)+Vector2(0,-90),26,"cfd8f0")
	game.audio.hit("zap",-6)
	pose(a,6)
	pose(b,6)
	if not await hold(1.6,my): return
	tell(a,any(["…밖에 나가 놀까?","고물이라 그래","때리면 나온대"]))
	if not await hold(1.6,my): return

# 거꾸로 매단 것처럼 흔들흔들
func own_rocker(a,b,id,my):
	if not await seat(a,id,0,my): return
	seat(b,id,1,my)
	if not await enjoy(a,id,[3,0],2.,my): return
	while b.run:
		await ticked
		if my!=token: return
	pose(b,136)
	tell(b,any(["더 세게 밀어 줄까?","출발~"]))
	using[id]=clock+3.
	poked[id]=t
	if not await hold(.8,my): return
	pose(a,5)
	shout_(a,"으어어어~",30)
	game.audio.hit("slip",-3)
	if not await hold(1.5,my): return
	a.up=0.
	pose(a,100+DIZZY)
	if not await hold(1.6,my): return

func own_disco(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	shout_(a,any(["파티다~!","조명 켜!"]),30)
	use(id,6.)
	game.audio.hit("tada",-5)
	await dance_(a,b,5.4,my)

func own_piano(a,b,id,my):
	if not await seat(a,id,0,my): return
	if not await seat(b,id,1,my): return
	use(id,6.)
	var tune=any([[1.,1.12,1.26,1.,1.,1.12,1.26,1.],[1.5,1.26,1.,1.26,1.5,1.5,1.5],[1.,1.,1.5,1.5,1.68,1.68,1.5]])
	for n in tune.size():
		game.audio.hit("bell",-6,tune[n])
		pose(a,9+n%2)
		pose(b,130+n%4)
		throw("note",at_item(id)+Vector2(rng.randf_range(-40,40),-60),1)
		if not await hold(.34,my): return
	if rng.randf()<.5:
		game.audio.hit("zap",-4)
		pose(a,5)
		pose(b,115)
		shout_(a,"삑—!!",36,"ff8f7d")
		if not await hold(1.3,my): return
		await laugh(a,b,my)
	else:
		game.audio.hit("applause",-6)
		pose(a,1)
		throw("petal",at_item(id)+Vector2(0,-90),14)
		tell(b,"앙코르!")
		if not await hold(1.8,my): return

func own_catbed(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	pose(a,7)
	tell(a,any(["나비야~","이름은 뭘로 할까?"]))
	if not await hold(1.4,my): return
	cat.wake=clock+3.
	game.audio.hit("meow",-3,1.2)
	throw("heart",at_item(id)+Vector2(0,-30),5)
	if not await hold(1.4,my): return
	pose(a,any([1,115]))
	pose(b,any([7,5]))
	tell(b,any(["할퀴었어?","너만 좋아하네…","냐~ 라고 했어!"]))
	if not await hold(2.,my): return

func own_rose(a,b,id,my):
	seat(b,id,1,my)
	if not await seat(a,id,0,my): return
	pose(a,105)
	tell(a,"에… 에…",20)
	if not await hold(1.2,my): return
	pose(a,114)
	bounce_(a,"long")
	shout_(a,"에취이!!",44,"ff8f7d")
	game.audio.hit("achoo",0)
	throw("petal",at_item(id)+Vector2(0,-60),26)
	while b.run:
		await ticked
		if my!=token: return
	pose(b,115)
	var from=b.x
	var goal=clampf(b.x+signf(b.x-a.x)*90.,24.,RW-24.)
	var start=clock
	while clock-start<.45:
		b.x=lerpf(from,goal,(clock-start)/.45)
		await ticked
		if my!=token: return
	bounce_(b,"flat")
	game.audio.hit("thud",-4)
	if not await hold(1.1,my): return
	tell(a,"미안…")
	pose(a,142)
	if not await hold(1.6,my): return

# ------------------------------------------------ 불을 끄면 잔다. 가끔 몰래 일어난다.
func night_play(my):
	if not asleep:
		var bed=owned.get("futon")!=null
		for g in two:
			pose(g,111)
		tell(two[rng.randi()%2],any(["잘 자~","내일 또 놀자","하아암…"]))
		if not await hold(1.4,my): return
		if bed:
			seat(two[1],"futon",1,my)
			if not await seat(two[0],"futon",0,my): return
		else:
			walk_to(two[1],two[0].r,250.,70.,my)
			if not await walk_to(two[0],two[0].r,180.,70.,my): return
		while two[1].run:
			await ticked
			if my!=token: return
		asleep=true
		for g in two: pose(g,3)
	if not await snore(two[0],2.4,my): return
	if not await snore(two[1],2.4,my): return
	if rng.randf()<.5: tell(two[rng.randi()%2],any(["음냐… 붕어빵…","한 입만… 쿨…","거기 서… 만두…","헤헤… 1등이다…"]),14)
	if not await snore(two[0],2.,my): return
	if rng.randf()<.28: await snack(my)
	if my==token: busy=false

func snack(my):
	var a=two[rng.randi()%2]
	var b=two[1-a.k]
	var id="fridge" if owned.get("fridge")!=null else ("steamer" if owned.get("steamer")!=null else ("table" if owned.get("table")!=null else ""))
	if id=="": return
	asleep=false
	a.up=0.
	pose(a,106)
	tell(a,any(["(살금살금…)","(배고파서 안 되겠어)"]),14)
	if not await hold(1.3,my): return
	pose(b,3)
	if not await seat(a,id,0,my): return
	pose(a,200 if id=="fridge" else 2)
	use(id,9.)
	game.audio.hit("open",-10)
	if not await hold(1.6,my): return
	pose(a,107)
	game.audio.hit("crunch",-8)
	if not await hold(1.2,my): return
	b.up=0.
	if not await seat(b,id,1,my): return
	pose(b,100+BLANK)
	tell(b,any(["…혼자 먹어?","나도 깼어","소리 다 들렸어"]))
	if not await hold(1.,my): return
	pose(a,114)
	bounce_(a,"long")
	game.audio.hit("gasp",-4)
	if not await hold(1.1,my): return
	pose(a,107)
	pose(b,107)
	tell(a,"…반씩 먹자")
	if not await hold(2.2,my): return
	using.erase(id)

# ------------------------------------------------ 매 순간
func update(dt):
	t=game.t
	step_dt=dt
	if card_at<-1. and cards.size()>0 and game.mode in ["walk","home"] and not (on and deco):
		card_at=t
		game.audio.hit("sparkle",-2)
	if cards.size()>0 and card_at>0. and t-card_at>3.2:
		cards.pop_front()
		card_at=-9.
	if not on:
		queue_redraw()
		return
	game.quiet=0.
	clock+=dt
	idle_for+=dt
	visible_street(false)
	layout()
	eve=move_toward(eve,1. if dark else game.night,dt*.9)
	for q in later.duplicate():
		if t>=q[0]:
			later.erase(q)
			q[1].call()
	for b in bits:
		b.age+=dt
		b.v.y+=b.g*dt
		if b.k in ["leaf","petal","feather","paper","confetti","fluff"]: b.v=Vector2(b.v.x*(1.-dt)+sin(t*3+b.n)*dt*70,minf(b.v.y,58))
		b.p+=b.v*dt
		if b.g>0 and b.p.y>b.floor:
			b.p.y=b.floor
			b.v=Vector2(b.v.x*.55,-b.v.y*.42 if b.v.y>50 else 0.)
	bits=bits.filter(func(b): return b.age<b.life)
	for w in words: w.age+=dt
	words=words.filter(func(w): return w.age<w.life)
	for id in using.keys():
		if clock>using[id]:
			using.erase(id)
			if id=="pear": bites=(bites+1)%3
	for g in two:
		if clock>g.until and not busy: calm(g)
		if g.fall>0. or (g.up>0. and g==dropped):
			g.fall+=dt*900.
			g.up=maxf(0.,g.up-g.fall*dt)
			if g.up<=0.: land(g)
	ticked.emit()
	game.toby.update_home(dt)
	if not busy and not deco and grab==null and clock>next_at: live()
	queue_redraw()
var dropped=null
var petting=false     # 손가락이 토비 위에서 시작했다

func land(g):
	g.fall=0.
	dropped=null
	pose(g,115)
	bounce_(g,"flat")
	game.audio.hit("thud",-2)
	throw("dust",spot(g.r,g.x,g.y),8,.4)
	after(.9,func():
		pose(g,any([100+DIZZY,100+SULK,101]),1.2)
		tell(g,any(["아이고 허리야…","또 해 줘!","놀랐잖아!","나 무겁지?"])))
	var other=two[1-g.k]
	if not other.run: pose(other,any([101,102,125]),1.6)
	next_at=clock+2.6
	busy=false

# 세로 화면은 위아래 두 층, 가로 화면은 나란히 두 칸
func layout():
	var u=game.screen.x
	var v=game.screen.y
	var low=140.
	var one=WH+FD
	var a=minf((u-22)/RW,(v-58-low)/(one*2+58))
	var b=minf((u-40)/(RW*2+10),(v-58-low)/(one+64))
	tall=a>=b
	hs=maxf(.2,maxf(a,b))
	if tall:
		var h=(one*2+58)*hs
		var top=58+maxf(0.,(v-58-low-h)*.5)+50*hs
		org=[Vector2((u-RW*hs)/2,top+(one+8)*hs),Vector2((u-RW*hs)/2,top)]
	else:
		var h=(one+64)*hs
		var top=58+maxf(0.,(v-58-low-h)*.5)+58*hs
		var x=(u-(RW*2+10)*hs)/2
		org=[Vector2(x,top),Vector2(x+(RW+10)*hs,top)]

func room_at(p):
	for r in 2:
		if Rect2(org[r],Vector2(RW,WH+FD)*hs).has_point(p): return r
	return -1

# ------------------------------------------------ 손가락
func down(p):
	press_at=t
	press_p=p
	drag_at=p
	var hidden=idle_for>6. and not deco
	idle_for=0.
	if hidden: keys.clear()
	for k in keys:
		if keys[k].has_point(p):
			game.audio.hit("tap")
			press_at=-9.
			tapped(k)
			return
	if deco:
		var id=item_at(p)
		if id!="":
			drag=id
			drag_from=owned[id]
	elif game.toby.hit(p):
		petting=true
		game.toby.rub_from=p
	else: grab=who_at(p)

func tapped(k):
	match k:
		"out":
			game.toby.left()
			leave()
		"t_snack","t_ball","t_bath","t_brush","t_walk": game.toby.command(k.substr(2))
		"rec": game.recorder.toggle()
		"deco":
			deco=true
			tray=0
			token+=1
			busy=true
			asleep=false
			dark=false
			hopeful.clear()
			for g in two: calm(g)
		"done":
			deco=false
			busy=false
			game.toby.settle_things()
			next_at=clock+.2
			save_home()
			for g in two: tell(g,any(["좋다~","우리 집 최고","놀자!"]))
		"dark":
			dark=not dark
			asleep=false
			token+=1
			busy=false
			next_at=clock+.1
			game.audio.hit("tap",0,.8)
			for g in two: calm(g)
			if not dark:
				pose(two[0],112,1.4)
				pose(two[1],111,1.4)
				tell(two[rng.randi()%2],any(["벌써 아침이야?","눈부셔~","5분만 더…"]))
				next_at=clock+1.6
		"left": tray=maxi(0,tray-per())
		"right": if tray+per()<ITEMS.size(): tray+=per()
		"wall0","wall1","floor0","floor1":
			var r=int(k.right(1))
			var n=0 if k.begins_with("wall") else 1
			papers[r][n]=(papers[r][n]+1)%4
			game.audio.hit("page")
			save_home()
		_:
			if k.begins_with("item_"):
				var id=k.substr(5)
				if not owned.has(id): say_hint(id)
				else:
					drag=id
					drag_from=owned[id]
					press_at=t

func say_hint(id): game.notice(ITEMS[id][2]+"!")

func move(p):
	idle_for=0.
	drag_at=p
	if petting:
		if p.distance_to(game.toby.rub_from)>16. and game.toby.hit(p):
			game.toby.rub_from=p
			game.toby.stroke()
		return
	if grab!=null and p.distance_to(press_p)>14 and not grab.held:
		token+=1
		busy=true
		asleep=false
		for g in two: calm(g)
		grab.held=true
		pose(grab,12)
		game.audio.hit("gasp",-6)
		tell(grab,any(["내려 줘어~","으아아 높다!","나 난다~!"]))
		using.clear()
	if grab!=null and grab.held:
		var r=room_at(p)
		if r>=0:
			grab.r=r
			var q=(p-org[r])/hs
			grab.x=clampf(q.x,24.,RW-24.)
			# 손끝에 매달려 늘 바닥에서 떠 있다.
			grab.y=clampf(q.y-WH+50.+34.,8.,FD-8.)
			grab.up=maxf(0.,WH+grab.y-q.y-50.)

func up(p):
	if grab!=null and grab.held:
		grab.held=false
		dropped=grab
		grab.fall=.01
		if grab.up<=2.: land(grab)
		grab=null
		return
	var tap=t-press_at<.4 and p.distance_to(press_p)<12
	if petting:
		petting=false
		if tap: game.toby.touch(p)
		return
	if deco:
		if drag!="":
			var from=press_p.y>game.screen.y-132
			if tap and from and owned[drag]==null: auto_place(drag)
			elif tap and from: owned[drag]=null
			elif tap: game.audio.hit(USE[drag][5],-8)
			else: drop_item(drag,p)
			save_home()
		drag=""
		return
	var g=grab
	grab=null
	if not tap: return
	if g!=null: tickle(g)
	else:
		var id=item_at(p)
		if id!="": call_to(id)
		elif game.toby.ball!=null and room_at(p)==game.toby.r: game.toby.ball_goal=(p-org[game.toby.r])/hs-Vector2(0,WH)
		else: come(p)

func drop_item(id,p):
	var r=room_at(p+Vector2(0,20) if ITEMS[id][1]=="floor" else p)
	if r<0:
		owned[id]=null
		game.audio.hit("close",-4)
		return
	put_item(id,r,(p-org[r])/hs)

func put_item(id,r,q):
	var s=Nest.AT[id]
	var w=s[2]/HD*.5
	var x=clampf(q.x,w+2.,RW-w-2.)
	if ITEMS[id][1]=="floor": owned[id]=[r,x,clampf(q.y-WH+s[3]/HD*.35,14.,FD-5.)]
	else: owned[id]=[r,x,clampf(q.y,s[3]/HD*.5+2.,WH-24.-s[3]/HD*.5)]
	fresh=id
	poked[id]=t
	game.audio.hit("stamp" if ITEMS[id][1]=="floor" else "tap",-4)
	throw("star",at_item(id)+Vector2(0,-20),6)
	var g=two[rng.randi()%2]
	pose(g,any([101,106,122,136]),1.3)
	tell(g,any(["오, 딱이다!","거기 좋다!","조금만 왼쪽… 농담!","빨리 써 보고 싶어","집이 점점 멋있어져"]))

# 상자에서 톡 누르면 빈 곳을 찾아 놓는다.
func auto_place(id):
	var s=Vector2(Nest.AT[id][2],Nest.AT[id][3])/HD
	var low=ITEMS[id][1]=="floor"
	var best=null
	var least=1e9
	for r in 2:
		for i in 13:
			for j in 4:
				var c=Vector2(clampf(30.+i*30.,s.x*.5+4,RW-s.x*.5-4),(26.+j*32.) if low else (s.y*.5+6.+j*18.))
				var cost=rng.randf()*30.
				if low:
					# 문 앞은 비워 둔다.
					if j==0 and absf(c.x-DOOR[r])<s.x*.5+34.: cost+=4000.
				else:
					if c.y>WH-26.-s.y*.5: continue
					cost+=cross(c,s,Vector2(GLASS_AT[r],66.),Vector2(120,92))+cross(c,s,Vector2(DOOR[r],114.),Vector2(66,126))
				for other in placed_():
					var o=owned[other]
					if o[0]!=r: continue
					var z=Vector2(Nest.AT[other][2],Nest.AT[other][3])/HD
					cost+=60.
					# 바닥 물건은 앞뒤로 조금 겹쳐도 되므로 깊이만 본다.
					if low and ITEMS[other][1]=="floor": cost+=cross(c,Vector2(s.x+16.,34.),Vector2(o[1],o[2]),Vector2(z.x,34.))
					elif not low and ITEMS[other][1]=="wall": cost+=cross(c,s,Vector2(o[1],o[2]),z)
					elif not low and o[2]<60.: cost+=cross(c,s,Vector2(o[1],WH+o[2]-z.y*.5),z)*.6
				if cost<least:
					least=cost
					best=[r,c]
	if best!=null: put_item(id,best[0],best[1]+Vector2(0,WH-Nest.AT[id][3]/HD*.35 if low else 0.))

# 두 네모가 겹치는 넓이
func cross(a,s,b,z): return maxf(0.,(s.x+z.x)*.5-absf(a.x-b.x))*maxf(0.,(s.y+z.y)*.5-absf(a.y-b.y))

func item_at(p):
	var best=""
	var front=-1.
	for id in placed_():
		var o=owned[id]
		var s=Vector2(Nest.AT[id][2],Nest.AT[id][3])/HD
		var c=at_item(id)*hs
		var area=Rect2(c+Vector2(-s.x*.5,-s.y if ITEMS[id][1]=="floor" else -s.y*.5)*hs,s*hs).grow(4)
		var z=o[2]+(1000. if ITEMS[id][1]=="floor" else 0.)
		if area.has_point(p) and z>front:
			front=z
			best=id
	return best

func who_at(p):
	var best=null
	for g in two:
		var c=spot(g.r,g.x,g.y-g.up)*hs
		if Rect2(c+Vector2(-30,-86)*hs,Vector2(60,90)*hs).has_point(p) and (best==null or g.y>best.y): best=g
	return best

# 주인공을 톡 누르면 간지럼
func tickle(g):
	token+=1
	busy=true
	var was=asleep
	asleep=false
	using.clear()
	for q in two: q.run=0
	g.up=0.
	var n=poked.get(g.k,0)
	poked[g.k]=n+1
	if was:
		pose(g,102)
		tell(g,any(["지진이야?!","아침이야?","나 안 잤어!"]))
	else:
		var r=[[101,"간지러워~","giggle"],[116,"그만, 그만!","giggle"],[100+LOVE,"왜~ 좋아?","sparkle"],[100+MELT,"흐물흐물…","slip"],[126,"야아아!!","roar"],[142,"부끄럽게…","pop"]][n%6]
		pose(g,r[0])
		tell(g,r[1])
		game.audio.hit(r[2],-3)
	bounce_(g,"jelly")
	throw("heart",spot(g.r,g.x,g.y)+Vector2(0,-60),5)
	rest_after(1.6,token)

func rest_after(secs,my):
	if await hold(secs,my): done(my)

# 물건을 누르면 가까운 쪽이 달려와 쓴다.
func call_to(id):
	poked[id]=t
	noise(id)
	effect(id,two[0])
	token+=1
	busy=true
	asleep=false
	using.clear()
	flying=null
	for g in two: calm(g)
	var o=owned[id]
	var a=two[0]
	for g in two:
		if (g.r!=o[0] and a.r==o[0]): continue
		if (a.r!=o[0] and g.r==o[0]) or absf(g.x-o[1])<absf(a.x-o[1]): a=g
	called(a,two[1-a.k],id,token)

func called(a,b,id,my):
	tell(a,any(["나 이거 할래!","그거 좋지!","지금 간다~"]))
	var own="own_"+id
	if has_method(own) and rng.randf()<.6: await call(own,a,b,id,my)
	else: await call(any(["style_together","style_together","style_grab","style_boast","style_prank"]),a,b,id,my)
	done(my)

# 빈 바닥을 누르면 주인공이 그리로 간다.
func come(p):
	var r=room_at(p)
	if r<0: return
	token+=1
	busy=true
	asleep=false
	using.clear()
	flying=null
	for g in two: calm(g)
	came(r,(p-org[r])/hs,token)

func came(r,q,my):
	var a=two[game.state.hero]
	if not await walk_to(a,r,q.x,q.y-WH,my): return
	pose(a,any([100+WAVE,106,101]))
	if not await hold(1.1,my): return
	done(my)

# ------------------------------------------------ 그리기
func pic(id,x,y,s,shade=Color.WHITE,rot=0.,squash_=Vector2.ONE,mid=false):
	var r=Nest.AT[id]
	var w=r[2]/HD
	var h=r[3]/HD
	draw_set_transform(Vector2(x,y)*game.factor,rot,Vector2.ONE*game.factor*s*squash_)
	draw_texture_rect_region(PIC,Rect2(-w*.5,-h*.5 if mid else -h+1.,w,h),Rect2(r[0],r[1],r[2],r[3]),shade)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)

func patch(id,x,y,s):
	var r=Nest.AT[id]
	draw_texture_rect_region(PIC,Rect2(x,y,r[2]/HD*s,r[3]/HD*s),Rect2(r[0],r[1],r[2],r[3]))

func wiggle(id):
	var a=t-poked.get(id,-9.)
	if a<0. or a>1.: return Vector2.ONE
	return Vector2.ONE+Vector2(.12,-.12)*exp(-4.*a)*cos(a*21)

func _draw():
	if not game: return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	keys.clear()
	if on:
		house()
		for b in bits: bit(b,b.p*hs,hs)
		for w in words:
			var q=w.p*hs
			var size=int(w.size*(1.+.55*maxf(0.,1.-w.age*7.)))
			var half=SIGN.get_string_size(w.s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
			var x=clampf(q.x,half+14,maxf(half+14,game.screen.x-half-14))
			if w.talk: balloon(x,maxf(q.y,46),w.s,size,q.x)
			else: bold(x,maxf(size+8.,q.y-w.age*16),w.s,size,w.col,maxi(6,int(size*.27)))
	card()

# 새 물건을 얻었을 때 뜨는 카드
func card():
	if cards.is_empty() or card_at<0. or game.mode not in ["walk","home"]: return
	var a=t-card_at
	var id=cards[0]
	var y=lerpf(-120.,(150. if game.until>t else 112.),1.-pow(1.-clampf(a*4.,0.,1.),3.))
	if a>2.9: y-=(a-2.9)*700
	var x=game.screen.x/2
	box(x-132,y+4,264,92,"38283850",0,16)
	box(x-132,y,264,92,"fffaf0",3,16)
	for i in 10:
		var g=i*TAU/10+t*.8
		draw_colored_polygon(PackedVector2Array([Vector2(x-84,y+46),Vector2(x-84,y+46)+Vector2.from_angle(g)*38,Vector2(x-84,y+46)+Vector2.from_angle(g+.3)*38]),c("ffe9a8"))
	icon(id,x-84,y+46,62)
	txt(x+40,y+34,"새 물건을 얻었어요!",15,"b34732")
	txt(x+40,y+60,ITEMS[id][0],20)
	txt(x+40,y+81,"우리 집에 놓을 수 있어요",12,M)

func icon(id,x,y,size,shade=Color.WHITE):
	var r=Nest.AT[id]
	var s=minf(size/(r[2]/HD),size/(r[3]/HD))
	pic(id,x,y,s,shade,0.,Vector2.ONE,true)
	if id in FRONT: pic(id+"_",x,y+(3 if id=="box" else 6)*s,s,shade,0.,Vector2.ONE,true)

func lit(id): return using.has(id)

# 노을은 크림색을 거쳐 살구색으로 물든다. 하늘색에서 바로 섞으면 잿빛이 된다.
# 불을 끄면 언제든 밤하늘이 된다
func sky_hour(): return lerpf(fposmod(game.hour,24.),22.5,eve) if dark and game.hour>6. and game.hour<22.5 else game.hour

func dusk_sky():
	var e=clampf(1.-absf(game.hour-18.)/2.4,0.,1.)
	return Color("bfe6f4").lerp(Color("ffe6cb"),minf(1.,e*2.)).lerp(Color("fbb890"),maxf(0.,e*2.-1.))

# 마당에 놓는 동네 소품
func yard(id,x,y,h):
	var r=Cells.AT[id]
	var w=h*r[2]/r[3]
	draw_texture_rect_region(ATLAS,Rect2(x-w/2,y-h,w,h),Rect2(r[0],r[1],r[2],r[3]),Color.WHITE.lerp(Color(.5,.55,.8),eve*.8))

func house():
	var u=game.screen.x
	var v=game.screen.y
	var night_=eve
	# 하늘과 마당
	draw_rect(Rect2(0,0,u,v),sky_colors(sky_hour())[2])
	heaven(Rect2(0,0,u,org[0].y+(60. if not tall else 90.)*hs),sky_hour(),maxf(game.weather.moisture,game.weather.snow*.7),7)
	var bottom=org[0].y+(WH+FD+9)*hs
	# 빌라 앞 골목
	draw_rect(Rect2(0,bottom-6,u,v-bottom+6),Color("e9dcc4").lerp(Color("55557e"),night_))
	draw_rect(Rect2(0,bottom-6,u,5),Color("cdbb9d").lerp(Color("3f4068"),night_))
	for i in int(u/62)+2:
		for k in 5: draw_line(Vector2(i*62.-(31 if k%2 else 0),bottom+16+k*22),Vector2(i*62.-(31 if k%2 else 0),bottom+38+k*22),Color("d6c5a8").lerp(Color("494a72"),night_),1.5)
	for k in 6: draw_line(Vector2(0,bottom+16+k*22),Vector2(u,bottom+16+k*22),Color("d6c5a8").lerp(Color("494a72"),night_),1.5)
	# 빌라 바깥벽. 옆집 창문은 저마다 켜졌다 꺼진다.
	var w=(RW if tall else RW*2+10)*hs
	var x0=minf(org[0].x,org[1].x)
	var y0=minf(org[0].y,org[1].y)
	var e=9*hs
	var wall=Color("e6d3bd").lerp(Color("6d679a"),night_)
	var edge=Color(c(K))
	var far_l=0. if x0>90 else x0-e
	var far_r=u if x0>90 else x0+w+e
	draw_rect(Rect2(far_l,y0-e,far_r-far_l,bottom-y0+e),wall)
	if x0>90:
		for s in 2:
			for i in int((x0-e)/104.):
				for k in 3:
					var p=Vector2(x0-e-62-i*104. if s==0 else x0+w+e+14+i*104.,y0+24+k*(bottom-y0)/3.)
					var on_=fposmod(sin(i*7.3+k*3.1+s*5.7+floorf(t/23.+i*.37+k*.61))*43.7,1.)<.3+.35*night_
					draw_rect(Rect2(p-Vector2(5,5),Vector2(58,66)),Color("fbf6ea").lerp(Color("8f8ab8"),night_))
					draw_rect(Rect2(p,Vector2(48,54)),Color("ffe7ae") if on_ else Color("a9c4d9").lerp(Color("3d4a80"),night_))
					draw_rect(Rect2(p,Vector2(48,54)),edge,false,2.5)
					draw_line(p+Vector2(24,0),p+Vector2(24,54),edge,2.)
					draw_line(p+Vector2(0,20),p+Vector2(48,20),edge,2.)
					if on_ and (i+k)%2==0:
						draw_circle(p+Vector2(13+4*sin(t*.8+i),46),8,Color("8d6a50"))
						draw_circle(p+Vector2(35,48+sin(t*2.+k)),7,Color("c98d5a"))
	# 옥상: 난간, 노란 물탱크, 빨랫줄
	var roof=y0-e-8*hs
	var tank=x0+w*.80
	var rail=roof-24*hs
	for i in 2: line(tank+(i*2-1)*13*hs,roof,tank+(i*2-1)*13*hs,roof-12*hs,K,3)
	box(tank-22*hs,roof-40*hs,44*hs,30*hs,"ffc94f",3,int(9*hs))
	box(tank-11*hs,roof-45*hs,22*hs,7*hs,"f0a93a",3,int(3*hs))
	line(tank-20*hs,roof-25*hs,tank+20*hs,roof-25*hs,"d99a35",2)
	var pole_=[x0+w*.10,x0+w*.52]
	for q in pole_: line(q,roof,q,roof-42*hs,"8a7a70",3)
	line(pole_[0],roof-39*hs,pole_[1],roof-39*hs,K,1.6)
	for i in 5:
		var q=lerpf(pole_[0],pole_[1],(i+.7)/5.6)
		var sway=breeze_at(q/hs*1.4)*8*hs
		var tone=c(["fbf6ea","ef8f86","a9c4d9","ffd576","b9dcae"][i])
		draw_colored_polygon(PackedVector2Array([Vector2(q-8*hs,roof-39*hs),Vector2(q+8*hs,roof-39*hs),Vector2(q+8*hs+sway,roof-17*hs),Vector2(q-8*hs+sway,roof-17*hs)]),tone)
		draw_polyline(PackedVector2Array([Vector2(q-8*hs,roof-39*hs),Vector2(q-8*hs+sway,roof-17*hs),Vector2(q+8*hs+sway,roof-17*hs),Vector2(q+8*hs,roof-39*hs)]),edge,1.8,true)
	for i in int((far_r-far_l)/16.)+1: line(far_l+i*16.,rail+12*hs,far_l+i*16.,roof,"7a7470",2)
	line(far_l,rail+12*hs,far_r,rail+12*hs,"7a7470",3)
	box(far_l-6,roof,far_r-far_l+12,9*hs,"fbf6ea",3,3)
	for r in 2: box(org[r].x-e*.6,org[r].y-e*.6,RW*hs+e*1.2,(WH+FD)*hs+e*1.2,"fbf0d6",3,4)
	for r in 2: room(r)
	alley(u,v,bottom)
	if deco: tools_()
	elif idle_for<6. and not game.recorder.on: menu()
	if game.until>t:
		var half=FONT.get_string_size(game.bubble,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x/2+18
		box(u/2-half,64,half*2,38,"fff6db",3,14)
		txt(u/2,90,game.bubble,17)

# 방 밖으로 새지 않는 둥근 빛
func glow_in(full,at,rad,col):
	var a=Rect2(at-Vector2.ONE*rad,Vector2.ONE*rad*2.)
	var b=a.intersection(full)
	if b.size.x<=0. or b.size.y<=0.: return
	var s=Vector2(HALO.get_size())
	draw_texture_rect_region(HALO,b,Rect2((b.position-a.position)/a.size*s,b.size/a.size*s),col)

# 빌라 앞 골목: 화단, 평상, 화분, 재활용통, 오토바이, 길고양이, 지나가는 이웃. 단추가 있는 가운데 줄은 비워 둔다.
func alley(u,v,bottom):
	var room_=v-bottom
	if room_<34.: return
	var k=clampf(room_/150.,.55,1.15)
	var base=bottom+minf(56.*k,room_-4.)
	var tone=Color.WHITE.lerp(Color(.52,.56,.82),eve*.75)
	var night_=eve
	# 벽 밑 화단
	for i in int(u/(118.*k))+1: yard("bed",(i+.5)*118.*k,bottom+27.*k,24.*k)
	if night_>.3:
		for x in [u*.13,u*.87]: draw_texture_rect(HALO,Rect2(x-120*k,base-120*k,240*k,190*k),false,Color(1,.76,.4,.42*night_))
	# 지나가는 이웃 둘
	for i in 2:
		var way=1. if i==0 else -1.
		var span=u+900.
		var x=fposmod(t*(30.+i*9.)*way+i*span*.55,span)-450.
		var kind=[0,5,1,3,6,2][int(t/40.+i*2.)%6]
		var s=k*.92
		var at=Vector2(x,base+10*k)
		oval(x,at.y-1,17*s,3.4*s,"40294340")
		draw_set_transform(at*game.factor,0,Vector2(way,1)*game.factor*s)
		draw_texture_rect_region(CAST2,Rect2(-CW*.5,3-CH,CW,CH),Rect2(CW*HD*(int(t*(5.4+i))%8),CH*HD*kind,CW*HD,CH*HD),tone)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	yard("bike",48*k,base+4*k,46*k)
	yard("det20_47",92*k,base,34*k)
	yard("lamp",u*.13+34*k,base+2*k,78*k)
	yard("det1_74",u-34*k,base+6*k,60*k)
	yard("det8_43",u-92*k,base,31*k)
	if u>760.:
		yard("bench",u*.24,base+4*k,34*k)
		yard("prop4_53",u*.31,base,34*k)
		yard("prop5_53",u*.76,base+6*k,46*k)
		yard("det9_43",u*.70,base,30*k)
	# 길고양이: 화분 옆에서 졸다가 꼬리를 친다
	var nap=fposmod(t,7.)
	var cx=(u*.24 if u>760. else 128.*k)
	var up_=30.*k if u>760. else 0.
	draw_texture_rect_region(CAST,Rect2(cx-20*k,base-34*k-up_+3*k,40*k,33*k),Rect2((4+(2 if nap>6.4 else int(t*2)%2))*CW*HD,13*CH*HD,48*HD,40*HD),tone)
	if night_>.4:
		for i in 5: oval(u*.13+34*k+sin(t*1.3+i*2.)*16*k,base-70*k+cos(t*1.7+i)*7*k,1.4,1.4,"fff0b0")

func room(r):
	var o=org[r]
	patch("wall%d"%papers[r][0],o.x,o.y,hs)
	patch("floor%d"%papers[r][1],o.x,o.y+WH*hs,hs)
	view_out(r)
	var dx=o.x+DOOR[r]*hs
	var dy=o.y+(WH+2)*hs
	pic("door_" if clock<opened[r] else "door",dx,dy,hs)
	sunlight(r)
	game.toby.wall_marks(r)
	var list=[]
	game.toby.home_list(list,r)
	for id in placed_():
		var p=owned[id]
		if p[0]!=r or id==drag: continue
		if ITEMS[id][1]=="wall": wall_item(id,o+Vector2(p[1],p[2])*hs)
		else:
			list.append([p[2],0,id])
			if id in FRONT: list.append([p[2]+.5,0,id+"_"])
			if id=="futon" and asleep: list.append([p[2]+.4,0,"blanket"])
	for g in two:
		if g.r==r: list.append([g.y+.1,1,g])
	list.sort_custom(func(a,b): return a[0]<b[0])
	for q in list:
		if q[1]==1: person(q[2])
		elif q[1]==2: game.toby.draw_home()
		elif q[1]==3: game.toby.draw_thing(q[2])
		else: floor_item(q[2],owned.get(q[2].trim_suffix("_") if q[2]!="blanket" else "futon"),r)
	if flying!=null:
		var k=clampf((clock-flying.at)/.42,0.,1.)
		var p=flying.a.lerp(flying.b,k)+Vector2(0,-sin(PI*k)*40)
		if room_at(p*hs)==r: pic("fishpillow",p.x*hs,p.y*hs,hs*.8,Color.WHITE,k*TAU,Vector2.ONE,true)
	# 불 끈 밤: 어둠을 덮고, 빛나는 물건 둘레만 밝힌다.
	var party_=lit("disco") and owned["disco"]!=null and owned["disco"][0]==r
	# 저녁에 불을 켜 둔 방: 모서리는 어둑하고, 천장등과 스탠드에서 둥근 빛이 번진다.
	var cozy=0. if dark or party_ else smoothstep(.35,.95,maxf(game.night,eve))
	if cozy>.02:
		var full=Rect2(o,Vector2(RW,WH+FD)*hs)
		var mid=o+Vector2(210,118)*hs
		var dusk=Color(.24,.10,.30,.34*cozy)
		var clear=Color(.30,.15,.10,.03*cozy)
		for q in [[full.position,Vector2(full.end.x,full.position.y)],[Vector2(full.end.x,full.position.y),full.end],[full.end,Vector2(full.position.x,full.end.y)],[Vector2(full.position.x,full.end.y),full.position]]:
			draw_polygon(PackedVector2Array([q[0],q[1],mid]),PackedColorArray([dusk,dusk,clear]))
		var flick=1.+.012*sin(t*9.+r*2.)
		glow_in(full,mid+Vector2(0,-88)*hs,150*hs*flick,Color(1,.80,.42,.40*cozy))
		glow_in(full,mid+Vector2(0,92)*hs,190*hs*flick,Color(1,.76,.38,.30*cozy))
		# 천장등
		line(mid.x,o.y,mid.x,o.y+15*hs,"5a4450",2)
		draw_colored_polygon(PackedVector2Array([Vector2(mid.x-9*hs,o.y+15*hs),Vector2(mid.x+9*hs,o.y+15*hs),Vector2(mid.x+19*hs,o.y+27*hs),Vector2(mid.x-19*hs,o.y+27*hs)]),Color("e8877a"))
		draw_polyline(PackedVector2Array([Vector2(mid.x-9*hs,o.y+15*hs),Vector2(mid.x+9*hs,o.y+15*hs),Vector2(mid.x+19*hs,o.y+27*hs),Vector2(mid.x-19*hs,o.y+27*hs),Vector2(mid.x-9*hs,o.y+15*hs)]),c(K),2.,true)
		oval(mid.x,o.y+28*hs,11*hs,4.6*hs,"fff6cf")
	if dark or party_: draw_rect(Rect2(o,Vector2(RW,WH+FD)*hs),Color(.1,.09,.28,.62 if dark else .34))
	for id in ["stand","garland","tv","fridge","disco"]:
		var p=owned.get(id)
		if p==null or p[0]!=r or id==drag: continue
		var q=at_item(id)*hs
		if id=="stand" and cozy>.02: glow_in(Rect2(o,Vector2(RW,WH+FD)*hs),q+Vector2(0,-78)*hs,110*hs,Color(1,.84,.5,.5*cozy))
		if id=="tv" and lit(id):
			# 텔레비전 빛: 장면이 바뀔 때마다 색이 튀고, 앞에 앉은 얼굴에 비친다
			var cut=floorf(t*1.7)
			var tone=Color(["8fc8ff","ffd9a0","b9f0c8","ffb0c8","d8c8ff"][int(cut)%5])
			var power=(.34 if dark else .12+.2*cozy)*(.82+.18*sin(t*13.)*sin(t*5.3))
			glow_in(Rect2(o,Vector2(RW,WH+FD)*hs),q+Vector2(0,-6)*hs,104*hs,Color(tone,power))
			for g in two:
				if g.r==r and absf(g.x-p[1])<120. and g.y>p[2]-8.: halo(o.x+g.x*hs-signf(g.x-p[1])*7*hs,o.y+(WH+g.y-g.up-48)*hs,21*hs,Color(tone,power*1.25))
			if game.toby.r==r and absf(game.toby.x-p[1])<110.: halo(o.x+game.toby.x*hs,o.y+(WH+game.toby.y-28)*hs,16*hs,Color(tone,power))
		if id=="stand" and dark:
			halo(q.x,q.y-80*hs,150*hs,Color(1,.86,.5,.55))
			pic(id,q.x,q.y,hs)
		if id=="garland" and dark:
			for i in 5: halo(q.x+(i-2)*34*hs,q.y+12*hs,46*hs,Color(1,.8,.5,.4+.15*sin(t*3+i*2)))
			pic(id,q.x,q.y,hs,Color.WHITE,0.,Vector2.ONE,true)
		if id=="tv" and lit(id) and dark: halo(q.x,q.y-50*hs,120*hs,Color(.6,.8,1,.4+.1*sin(t*13)))
		if id=="fridge" and lit(id) and dark: halo(q.x,q.y-50*hs,130*hs,Color(1,.96,.75,.6))
		if id=="disco" and party_:
			for i in 14:
				var g=i*2.4+t*.9
				var s=o+Vector2(210+cos(g)*190.*absf(sin(i*1.7)),150+sin(g*1.3)*130)*hs
				halo(s.x,s.y,30*hs,Color(["ff9ec4","ffe27a","9fe0ff","b9f0a0","d3b0ff"][i%5],.75))
			halo(q.x,q.y,70*hs,Color(1,1,.9,.5))
			pic(id,q.x,q.y,hs,Color.WHITE,0.,Vector2.ONE,true)
	draw_rect(Rect2(o,Vector2(RW,WH+FD)*hs),c("6a4c48"),false,3)

# 햇살: 창 모양 그대로 방바닥에 드리운다. 해를 따라 옆으로 옮겨 가고, 저녁에는 길고 붉다. 밤에는 달빛.
func sunlight(r):
	var o=org[r]
	var side_=clampf((game.hour-12.)/6.5,-1.,1.)
	var sun=clampf(1.-absf(game.hour-12.)/7.,0.,1.)
	var power=smoothstep(0.,.22,sun)*(1.-.8*game.weather.moisture)*(1.-.4*game.weather.snow)*(1.-eve)
	var warm=smoothstep(.35,1.,absf(side_))
	var tone=Color("fffbe0").lerp(Color("ffb878") if side_>0. else Color("ffdca0"),warm)
	var a=power*(.62+.16*warm)
	if eve>.5:
		tone=Color("b9cdf6")
		a=(eve-.5)*.5
		side_=-.35
	if a<.02: return
	var x0=GLASS_AT[r]-37.
	var reach=64.+50.*absf(side_)
	var lean=side_*96.
	var near_=Color(tone,a)
	var far_=Color(tone,a*.5)
	for i in 2:
		for j in 2:
			var u0=x0+i*38.+2.
			var u1=u0+33.
			var k0=.06+j*.5
			var k1=k0+.42
			var p=[]
			for q in [[u0,k0],[u1,k0],[u1,k1],[u0,k1]]: p.append(o+Vector2(clampf(q[0]+lean*q[1]+(q[0]-x0-37.)*.25*q[1],2.,RW-2.),WH+6.+reach*q[1])*hs)
			draw_polygon(PackedVector2Array(p),PackedColorArray([near_.lerp(far_,k0),near_.lerp(far_,k0),near_.lerp(far_,k1),near_.lerp(far_,k1)]))
	# 창에서 바닥까지 비스듬한 빛줄기와 떠다니는 먼지
	var beam=Color(tone,a*.34)
	var none=Color(tone,0.)
	draw_polygon(PackedVector2Array([o+Vector2(x0,40)*hs,o+Vector2(x0+74,40)*hs,o+Vector2(clampf(x0+84+lean,2,RW-2),WH+reach)*hs,o+Vector2(clampf(x0-10+lean,2,RW-2),WH+reach)*hs]),PackedColorArray([beam,beam,none,none]))
	for i in 9:
		var k=fposmod(i*.137+t*.021*(1.+i%3*.4),1.)
		var q=o+Vector2(x0+10+fposmod(i*23.7,58.)+lean*k+sin(t*.7+i)*7.,52+(WH+reach-52)*k)*hs
		var s=(1.+i%2)*hs
		draw_texture_rect(DISC,Rect2(q-Vector2.ONE*s,Vector2.ONE*s*2.),false,Color(1,1,.92,a*1.5*sin(PI*k)))

# 창밖: 시간과 날씨가 그대로 보인다.
func view_out(r):
	var x=org[r].x+GLASS_AT[r]*hs
	var y=org[r].y+66*hs
	var a=Rect2(x-37*hs,y-30*hs,74*hs,58*hs)
	heaven(a,sky_hour(),maxf(game.weather.moisture,game.weather.snow*.7),2,hs*.42)
	for i in 4:
		var h=[16,24,12,20][i]
		draw_rect(Rect2(a.position.x+i*18.5*hs,a.end.y-h*hs,18.5*hs,h*hs),Color(["d9a68e","c9b8a4","e0c9a4","b9a9b4"][i]).lerp(Color("454a72"),eve*.85))
		if eve>.4: draw_rect(Rect2(a.position.x+(i*18.5+5)*hs,a.end.y-(h-4)*hs,5*hs,5*hs),c("ffe7ae"))
	if game.weather.moisture>.2:
		for i in 12:
			var q=Vector2(fposmod(i*17.3,72),fposmod(i*23.+t*130,50))
			draw_line(a.position+q*hs,a.position+(q+Vector2(-1,7))*hs,Color(.85,.95,1,.8),1.6)
	if game.weather.snow>.2:
		for i in 14: draw_texture_rect(DISC,Rect2(a.position+Vector2(fposmod(i*17.3+sin(t+i)*5,70),fposmod(i*23.+t*18,54))*hs,Vector2.ONE*3.4*hs),false,Color.WHITE)
	pic("frame",x,y,hs,Color.WHITE,0.,Vector2.ONE,true)
	for s in [-1,1]: pic("curtain",x+s*44*hs,y+2*hs,hs,Color.WHITE,0.,Vector2(-s,1.),true)

func wall_item(id,q):
	var sway=sin(t*3)*.03 if id in ["scroll","drawing"] and lit(id) else 0.
	pic(id,q.x,q.y,hs,Color.WHITE,sway,wiggle(id),true)
	if id=="clock":
		var m=q+Vector2(-.5,1.5)*hs
		var hand_=(game.hour/12.)*TAU-PI/2
		draw_line(m,m+Vector2.from_angle(hand_)*9*hs,c(K),3*hs,true)
		draw_line(m,m+Vector2.from_angle(fposmod(game.hour,1.)*TAU-PI/2)*14*hs,c(K),2*hs,true)

func floor_item(id,o,r):
	if o==null: return
	var root=id.trim_suffix("_")
	var q=org[r]+Vector2(o[1],WH+o[2])*hs
	if flying!=null and id=="fishpillow": return
	var sq_=wiggle(root)
	if not id.ends_with("_") and id not in ["futon","blanket","train"]: oval(q.x,q.y-2*hs,Nest.AT[id][2]/HD*.46*hs,5*hs,"40294338")
	match id:
		"blanket": pic(id,q.x,q.y+2*hs,hs,Color.WHITE,0.,Vector2(1.,.72+.03*sin(t*1.8)))
		"tub_": pic(id,q.x,q.y+4*hs,hs,Color.WHITE,0.,sq_)
		"box_": pic(id,q.x+3*hs,q.y,hs,Color.WHITE,0.,sq_)
		"box": pic(id,q.x,q.y+4*hs,hs,Color.WHITE,0.,sq_)
		"fan": pic("fan_" if lit(id) and int(t*22)%2 else "fan",q.x,q.y,hs,Color.WHITE,0.,sq_)
		"fridge":
			var open_=lit(id)
			pic("fridge_" if open_ else "fridge",q.x+(16*hs if open_ else 0.),q.y,hs,Color.WHITE,0.,sq_)
			if not open_: game.toby.fridge_marks(q,hs)
		"pear": pic("pear_" if bites>0 else "pear",q.x,q.y,hs*(1.-.12*bites),Color.WHITE,0.,sq_)
		"rocker":
			var rock=sin(t*(7. if t-poked.get(id,-9.)<3. else 2.6))*(.16 if t-poked.get(id,-9.)<3. else .07) if lit(id) else 0.
			pic(id,q.x,q.y,hs,Color.WHITE,rock,Vector2.ONE)
		"train":
			pic(id,q.x,q.y,hs)
			var a=t*(3.2 if lit(id) else .7)
			var p=q+Vector2(cos(a)*56,-26+sin(a)*20)*hs
			pic("train_",p.x,p.y+3*hs,hs*.8,Color.WHITE,0.,Vector2(-1. if sin(a)>0. else 1.,1.))
		"steamer":
			pic(id,q.x,q.y,hs,Color.WHITE,0.,sq_)
			var lift_=(16.+absf(sin(t*9))*9.) if lit(id) else absf(sin(t*5))*1.6
			pic("steamer_",q.x,q.y-(46+lift_)*hs,hs,Color.WHITE,sin(t*9)*.06 if lit(id) else 0.)
			if fposmod(t,1.4)<step_dt: throw("steam",q/hs+Vector2(0,-70),1)
		"tv":
			pic(id,q.x,q.y,hs,Color.WHITE,0.,sq_)
			if lit(id): show_tv(q+Vector2(-26,-68)*hs)
		"catbed":
			pic(id,q.x,q.y,hs,Color.WHITE,0.,sq_)
			var up_=clock<cat.wake
			draw_texture_rect_region(CAST,Rect2(q+Vector2(-24,-46)*hs,Vector2(48,40)*hs),Rect2((4+(int(t*4)%2 if up_ else 5))*CW*HD,13*CH*HD,48*HD,40*HD))
		"telescope":
			pic(id,q.x,q.y,hs,Color.WHITE,0.,sq_)
			if lit(id): scope(q+Vector2(46,-118)*hs)
		_: pic(id,q.x,q.y,hs,Color.WHITE,0.,sq_)

func show_tv(p):
	var a=Rect2(p,Vector2(39,33)*hs)
	var m=a.get_center()
	match channel:
		0: for i in 24: draw_rect(Rect2(p+Vector2((i%6)*6.5,int(i/6)*8.2)*hs,Vector2(6.5,8.2)*hs),Color(1,1,1)*randf_range(.35,1.) if i>=0 else Color.WHITE)
		1:
			draw_rect(a,c("7cc06a"))
			draw_rect(Rect2(p+Vector2(30,8)*hs,Vector2(6,18)*hs),c("ffffff"))
			oval(p.x+fposmod(t*22,36)*hs,p.y+(24-absf(sin(t*5))*12)*hs,3*hs,3*hs,"ffffff")
		2:
			draw_rect(a,c("ffc2d4"))
			piece("b_heart",m.x,m.y,(16+sin(t*6)*4)*hs)
		3:
			draw_rect(a,c("8fd0f0"))
			piece("b_star",m.x+sin(t*3)*9*hs,m.y,14*hs)
		4:
			draw_rect(a,c("ffe2a0"))
			piece("b_fish",m.x,m.y+sin(t*4)*3*hs,13*hs)
	draw_line(p+Vector2(4,6)*hs,p+Vector2(12,3)*hs,Color(1,1,1,.8),2.)
	draw_rect(a,c("4a3f4a"),false,2.*hs)

# 망원경으로 보이는 것
func scope(p):
	oval(p.x,p.y,33*hs,33*hs,K)
	oval(p.x,p.y,30*hs,30*hs,"2f3766")
	for i in 7: draw_rect(Rect2(p+Vector2.from_angle(i*2.2)*(8+i*2.6)*hs,Vector2.ONE*2.2*hs),c("fff0c0"))
	var y=p.y+sin(t*2)*2*hs
	match view_to:
		0: oval(p.x,y,14*hs,14*hs,"fff0c0")
		1: piece("b_fish",p.x,y,22*hs)
		2: piece("bird2",p.x,y,24*hs)
		3: draw_texture_rect_region(CAST,Rect2(p.x-20*hs,y-20*hs,40*hs,33*hs),Rect2(4*CW*HD,13*CH*HD,48*HD,40*HD))
		4: piece("b_heart",p.x,y,22*hs)
		5:
			oval(p.x,y+4*hs,16*hs,5*hs,"b9c4d6")
			oval(p.x,y-1*hs,8*hs,8*hs,"9fe8c0")
	line(p.x-26*hs,p.y+20*hs,p.x-40*hs,p.y+44*hs,K,3)

func person(g):
	body_kind=g.bk
	body_at=g.bt
	sq=squash()
	sq.y=maxf(sq.y,.42)
	dim=g.dim
	var q=org[g.r]+Vector2(g.x,WH+g.y-g.up)*hs
	if g.up>0.: oval(q.x,org[g.r].y+(WH+g.y)*hs,17*hs,4*hs,"40294340")
	if g.pose>=0 and g.pose<100:
		if g.up<=0.: oval(q.x,q.y-1,20*hs,4*hs,"40294361")
		var hop=absf(sin(t*8+g.k))*3. if g.pose in [1,7] else 0.
		var breath=Vector2(1.-.012*sin(t*2.6+g.k),1.+.018*sin(t*2.6+g.k))
		var a=t-g.pop
		if a<.5: breath+=Vector2(-.12,.16)*exp(-7*a)*cos(a*24)
		var rot=sin(t*8)*.16 if g.pose==12 else 0.
		if lit("rocker") and owned["rocker"]!=null and g.up>20. and absf(g.x-owned["rocker"][1])<8.: rot=sin(t*2.6)*.07
		draw_set_transform((q+Vector2(0,(3-hop)*hs))*game.factor,rot,Vector2.ONE*game.factor*hs*sq*breath)
		draw_texture_rect_region(LOUNGE,Rect2(-CW*.5,-CH,CW,CH),Rect2(g.pose*CW*HD,g.k*CH*HD,CW*HD,CH*HD),Color.WHITE.darkened(dim))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
		return
	mood=g.pose-100 if g.pose>=100 else -1
	if mood==WAVE: mood+=int(t*5)%2
	last_mood=mood
	pop_at=g.pop
	side=g.side
	stride=g.stride
	idle=0.
	umbrella=false
	cold=false
	mirror=false
	gaze=-1
	if g.run==0 and g.pose<0 and not g.back:
		var d=two[1-g.k]
		if d.r==g.r and absf(d.x-g.x)>20.: gaze=0 if d.x<g.x else 1
		if deco and drag!="": gaze=0 if drag_at.x<q.x else 1
	dash=g.run>0 and g.get("fast",false) and g.side
	animal(0,0,g.k,1.,g.run,g.face,g.back,false,q*game.factor,game.factor*hs)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)

# ------------------------------------------------ 단추와 물건 상자
func key(id,x,y,w,h,label,bg,fg=W):
	keys[id]=Rect2(x-w/2,y-h/2,w,h)
	box(x-w/2,y-h/2+3,w,h,"38283850",0,int(h*.4))
	box(x-w/2,y-h/2,w,h,bg,3,int(h*.4))
	txt(x,y+7,label,19,fg)

func menu():
	var u=game.screen.x
	var y=game.screen.y-46
	box(14,14,168,40,"fff2c7",3,14)
	txt(98,41,"우리 집   %d / %d"%[owned.size(),ITEMS.size()],18)
	var w=minf(126.,(u-40)/3.)
	key("out",u/2-w-8,y,w,54,"나가기","6fa9c4")
	key("deco",u/2,y,w,54,"꾸미기" if hopeful.is_empty() else "꾸미기 !","ffcd54",K)
	key("dark",u/2+w+8,y,w,54,"불 켜기" if dark else "불 끄기","574365")
	if game.recorder.js!=null: key("rec",u-62,34,96,42,"녹화","b34f4a")
	# 토비와 놀기
	var n=5
	var k=minf(82.,(u-24)/n)
	box(u/2-k*n/2-6,y-86,k*n+12,46,"38283838",0,16)
	for i in n: key(["t_snack","t_ball","t_bath","t_brush","t_walk"][i],u/2+(i-2)*k,y-63,k-6,38,["간식","공","목욕","빗질","산책"][i],["fff2c7","fff2c7","fff2c7","fff2c7","f3a27e"][i],K)

func per(): return maxi(4,int((game.screen.x-96)/74.))

func order():
	# 놓을 수 있는 것, 놓은 것, 아직 못 찾은 것 순서
	var a=ITEMS.keys().filter(func(id): return owned.has(id) and owned[id]==null)
	return a+ITEMS.keys().filter(func(id): return owned.get(id)!=null)+ITEMS.keys().filter(func(id): return not owned.has(id))

func tools_():
	var u=game.screen.x
	var v=game.screen.y
	for r in 2:
		key("wall%d"%r,org[r].x+44*hs+8,org[r].y+22,74,32,"벽지","7fae90")
		key("floor%d"%r,org[r].x+44*hs+88,org[r].y+22,74,32,"바닥","c98d5a")
	box(14,14,186,40,"fff2c7",3,14)
	txt(107,41,"끌어서 놓아 보세요",17)
	key("done",u-62,34,96,42,"다 됐어","ee6b84")
	box(6,v-128,u-12,124,"8d6a50",3,14)
	box(12,v-122,u-24,112,"fbf0d6",0,10)
	var list=order()
	var n=per()
	tray=clampi(tray,0,maxi(0,list.size()-1))
	var x0=u/2-n*37.+37
	for i in n:
		if tray+i>=list.size(): break
		var id=list[tray+i]
		var x=x0+i*74
		var have=owned.has(id)
		box(x-34,v-112,68,72,("fffaf0" if owned[id]==null else "d9e8d0") if have else "e4d5bb",2,10,"b99a7c")
		keys["item_"+id]=Rect2(x-34,v-112,68,72)
		if have:
			if id!=drag: icon(id,x,v-76,54,Color.WHITE if owned[id]==null else Color(1,1,1,.55))
			if owned[id]!=null: txt(x,v-46,"놓음",12,"5a7a50")
		else:
			icon(id,x,v-78,48,Color(.35,.27,.3,.28))
			txt(x,v-66,"?",30,"8d6a50")
	txt(u/2,v-19,ITEMS[drag][0] if drag!="" else "톡 누르면 저절로 놓여요. 회색은 아직 못 찾은 물건",13 if u<520 else 15,"6a4c48")
	if tray>0: key("left",26,v-76,34,60,"<","c98d5a")
	if tray+n<list.size(): key("right",u-26,v-76,34,60,">","c98d5a")
	if drag!="":
		var s=Nest.AT[drag]
		var p=drag_at
		var r=room_at(p+Vector2(0,20) if ITEMS[drag][1]=="floor" else p)
		if ITEMS[drag][1]=="floor": p.y+=s[3]/HD*.35*hs
		if r>=0 and ITEMS[drag][1]=="floor": p.y=maxf(p.y,org[r].y+(WH+14)*hs)
		pic(drag,p.x,p.y-8 if r>=0 else p.y,hs*1.06,Color(1,1,1,.95),sin(t*7)*.04,Vector2.ONE,ITEMS[drag][1]=="wall")
		if drag in FRONT: pic(drag+"_",p.x,p.y-8,hs*1.06)
