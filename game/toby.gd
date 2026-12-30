extends RefCounted
# 토비(2.5): 둘이 키우는 말하는 강아지. 말은 둘에게만 들리고 남에게는 멍멍으로 들린다.
# 집에서는 nest.gd가, 산책 중에는 street.gd가 부른다. 그림은 tools/cast.py toby, 이름은 tobycells.gd GO에 있다.
# 배고픔, 병, 벌점은 일부러 없다. 저장하는 것도 없다.
const Cell=preload("res://tobycells.gd")
const PIC=preload("res://toon/toby.png")
const TW=80.0
const TH=66.0
const MID=38.0
const SOLE=62.0
const PD=3.0
const SIZE=1.       # 주인공 키에 견준 크기
const LEAD=92.0      # 목줄 길이
var game
var nest
var life
var rng=RandomNumberGenerator.new()
# 집
var r=0
var x=300.0
var y=70.0
var up=0.0
var face=1
var anim="sit_base"
var since=0.0        # 자세가 바뀐 때
var token=0
var busy=false
var next_at=2.0
var last=""
var running=false
var fluffy_until=-9.0
var bark_at=-9.0
var hairs=[]
var prints=[]
var hair_at=14.0
var ball=null        # {"r","x","y","up","seen"}
var foam=0
var washing=false
var brushing=false
var rub=0.0
var rub_from=Vector2.ZERO
var pets=0
var bed=[0,330.0,104.0]
var dish=[0,262.0,120.0]
var toys=[["bone",1,330.0,112.0],["duck",1,86.0,118.0]]
# 산책
var out=false
var item
var pos=Vector2.ZERO
var doing=""
var doing_until=0.0
var goal=null
var after_goal=""
var talk_at=6.0
var sniff_at=6.0
var flop_at=34.0
var beg_at=0.0
var ears_at=0.0
var refused=false
var step=0.0
var beat=0.0
var drag_said=0.0
var spoke=0.0
var wake=0.0

const LINES={
 "hello":["왜 이제 와써어~ 백 년 기다렸자나!","아빠다! 엄마다! 토비 심장 터져!","토비 두고 어디 가써써? 냄새 맡아 볼 거야!","보고 시퍼써! 뽀뽀! 뽀뽀!"],
 "back":["산책 최고오! 토비 발 닦아 주세요~","다녀와따! 이제 간식 시간이지?","오늘 냄새 백 개 맡아따!"],
 "head":["거기거기~ 더 해 주세요오","헤헤, 토비 녹는다아…","토비가 세상에서 제일 예쁘지?","손 멈추면 안 돼애~"],
 "belly":["꺄하하! 배는 반칙이야아!","토비 배 말랑하지? 만져도 돼~","조금만 더어… 거기이…"],
 "paw":["손! 토비 천재지?","손 줬으니까 간식 주세요~","이쪽 손도 있어!"],
 "idle":["심심해애~ 토비랑 놀자아","아빠 냄새 조타…","엄마 무릎은 토비 자리야!","토비 오늘도 귀여워서 큰일이야","방금 하품한 거 아니야. 노래한 거야","토비 안 보고 뭐 해애?"],
 "tail":["잡힌다, 잡힌다아!","저 꼬리 토비 거야? 진짜?","어지러어…"],
 "sock":["이 양말 토비가 아껴 줄게!","헤헤, 못 잡게찌~","아빠 냄새 나서 조은 건데에…"],
 "sofa":["여긴 토비 자리! 옆은 빌려줄게~","푹신푹신… 토비 안 내려가아"],
 "door":["산책? 산책?! 지금 산책이라고 해써?","문아 열려라~ 토비가 부탁해애","밖에서 바람이 토비 불러써!"],
 "beg":["그거… 토비 거지?","토비 며칠 굶어써! (방금 먹음)","한 입만… 진짜 한 입만…","냄새만 맡을게! (침 뚝뚝)"],
 "bow":["놀자, 놀자아!","토비 잡아 봐라~!","준비이… 땅!"],
 "window":["저기 고양이 지나간다! 안녀엉!","구름이 간식 모양이야","밖에 토비 팬 있나 봐"],
 "between":["토비도 끼워 줘어~","가운데가 제일 따뜻해!","셋이 있으니까 조타아"],
 "sing":["아우우~ 토비는 가수다아~","랄라라~ 간식송 들려줄게!"],
 "snack":["간식이다아아!","토비 기다릴 수 이써. 진짜야!","냠! …하나 더 이찌?"],
 "ball":["던져 던져!","토비가 잡아 올게!","또! 또 던져 주세요!"],
 "bath":["물 시러어… 토비 안 더러워어","힝… 거품은 조금 재밌다","간지러워어~"],
 "clean":["토비 뽀송뽀송해!","냄새 맡아 봐! 꽃 냄새!"],
 "brush":["으응~ 시원하다아","거기 털 뭉쳤어써","토비 두 마리 만들 수 있겠다!"],
 "fluffy":["토비 솜사탕 돼따!","오늘은 토비가 모델이야~"],
 "night":["토비도 같이 자아…","쿨… 간식… 냠…","코오…"],
 "go":["산채애액!! 토비 준비 끝!","빨리빨리! 토비 다리 짧아!"],
 "walk":["킁킁, 여기 어제랑 냄새 달라!","오늘 바람 맛있다아","토비가 앞장설게!","다리 아프면 토비가 안아… 못 안아","저 아저씨 토비 보고 웃어써!","우리 셋이 제일 멋지지?"],
 "sniff":["킁킁… 이건 콩이 냄새!","킁킁… 누가 만두 흘려써","킁킁킁! 중요한 편지야"],
 "pee":["토비 왔다 감!","여기 토비 이름 써써~"],
 "flop":["토비 못 가. 안아 줘어","다리가 없어져써…","여기서 살래애","바닥이랑 한 몸이야"],
 "drag":["끌려간다아~","걸레질해 주는 거야!","으어어 배 시원해"],
 "getup":["헤헤, 알아써~ 갈게!","간식 주면 일어나지이~ 일어나따!"],
 "home":["집 시러! 더 놀 거야아!","안 가아! 토비 여기서 살래!","아직 냄새 세 개 남아써어!"],
 "cart":["할머니이~ 토비 며칠 굶어써요…","꼬리만… 꼬리만 주세요…","토비 눈 봐요. 슬프지요?"],
 "thanks":["할머니 사랑해요오!","바삭바삭! 팥이다아!"],
 "rain":["우비 입은 토비 어때? 배달견 같지?","빗방울이 토비 코를 때려써!","첨벙! 한 번만 더어!","비 냄새 조타… 지렁이 안녕!"],
 "snow":["하늘에서 간식이 내려어!","앗 차가! 앗 차가! 재미써!","토비 발자국 봐! 꽃 모양!","눈 먹어도 돼? 벌써 먹어써"],
 "hot":["토비 녹는다아… 아이스크림 주세요…","바닥이 시원해애… 여기가 천국","혀가 집에 안 들어가…"],
 "folk":["저 사람한테 뽀뽀해도 돼?","안녕하세요! 토비예요!","간식 냄새 나요!","토비 만져도 돼요!"]}
# 토비 말이 남에게는 이렇게 들린다
# 콩이와 둘만의 수다. 토비가 먼저, 번갈아 말한다.
const GOSSIP=[
 ["콩이야! 너네 아저씨도 늦잠 자?","우리 아저씨는 내가 알람이야","토비네도! 토비 혀가 알람!","그거 야근이야. 간식 더 받아"],
 ["아빠가 토비 간식 몰래 먹어써!","뭐? 신고해야지","근데 맛없다고 뱉어써…","그게 더 나쁘네"],
 ["우리 집은 토비가 제일 높아","나도. 소파는 원래 내 거야","둘은 바닥에 앉더라","잘 키웠네"],
 ["엄마가 토비한테 노래 불러 줘","잘해?","…사랑해, 엄마","그렇구나…"],
 ["산책 가자고 하면 자꾸 핸드폰 봐","우리 아저씨도 그래","그럴 땐 드러누워!","오, 배웠다"],
 ["너는 이름이 왜 콩이야?","콩만 해서. 너는?","토비는… 토비라서!","멋지다"],
 ["둘이 싸우면 어떡해?","가운데 가서 배를 보여 줘","천재다…","화해하면 간식도 나와"]]
const AFTER=["둘이 무슨 얘기 해?","멍멍, 왈왈… 사이좋네~","방금 우리 흉본 것 같은데…","통역하면 큰일 나겠다"]
const HEARD=["어머, 멍멍 짖네~","우쭈쭈, 뭐라고?","멍멍? 배고픈가 보네","아이고, 목소리도 예뻐라","강아지가 말이 많네~"]
const OURS=["방금 간식 달라고 했어요","…통역은 안 할래요","자기소개한 거예요"]

func setup(host):
	game=host
	nest=host.nest
	life=host.life
	rng.randomize()
	item=game.add_item("toby",game.HOME.x,game.HOME.y,[self])
	item.visible=false
	settle_things()

func any(list): return list[rng.randi()%list.size()]
func pose(n):
	if anim!=n:
		anim=n
		since=game.t

# ------------------------------------------------ 그리기
# on에다 (x, y)를 발바닥으로 찍는다. k는 배율.
func paint(on,at,k,name_="",flip=0,rot=0.0,shade=Color.WHITE,sq=Vector2.ONE,frame=-1):
	if name_=="": name_=anim
	if flip==0: flip=face
	var go=Cell.GO[name_]
	var n=frame if frame>=0 else frame_of(name_,go[1])
	n=go[0]+posmod(n,go[1])
	on.draw_set_transform(at,rot,Vector2(flip,1)*k*SIZE*sq)
	on.draw_texture_rect_region(PIC,Rect2(-MID,-SOLE,TW,TH),Rect2(n%Cell.COLS*TW*PD,int(n/Cell.COLS)*TH*PD,TW*PD,TH*PD),shade)

# 비 오는 날 밖에서는 노란 우비를 입는다.
func dressed(n):
	if game.nest.on or game.weather.moisture<.3: return n
	if n.begins_with("sit") or n in ["tilt","paw","belly","curl","stand2"]: return "coat_sit"
	if n in ["walk","run","sniff","stand","stand_talk","pee"]: return "coat_walk"
	return {"back":"coat_back","front":"coat_front"}.get(n,n)

func frame_of(name_,many):
	if many==1: return 0
	var t=game.t
	if name_ in ["walk","coat_walk","run","sock","ball","fish","back","front","coat_back","coat_front"]: return int(step*(many/8.))
	match name_:
		"curl": return int(t*1.1)
		"belly": return [0,1,0,2][int(t*7)%4]
		"shake": return int(t*18)%2+(2 if t-since>.5 else 0)
		"tilt": return int(t*.9)
		"bath": return int(t*2.4)%2+(2 if foam>5 else 0)
		"flop","flat","sniff": return int(t*3)
		"coat_sit": return 1 if t-spoke<1.2 and int(t*8)%2 else 0
	if many==3 and name_.begins_with("sit"): return [0,1,2,1][int(t*(13. if name_ in ["sit_spark","sit_love"] else 7.))%4]
	return int(t*(6. if name_ in ["sit_spark","leash","stand2","sit_love","bow"] else 3.4))

func good(on,id,at,k,rot=0.0,shade=Color.WHITE,mid=false):
	var a=Cell.AT[id]
	var w=a[2]/PD
	var h=a[3]/PD
	on.draw_set_transform(at,rot,Vector2.ONE*k)
	on.draw_texture_rect_region(PIC,Rect2(-w*.5,-h*.5 if mid else -h+1.,w,h),Rect2(a[0],a[1],a[2],a[3]),shade)

# 말하는 동안 입을 벙긋거린다
func shown():
	if game.t-spoke<1.1 and int(game.t*8)%2 and anim in ["sit_base","sit_smile","sit_grin","sit_pant","sit_blink"]: return "sit_talk"
	if game.t-spoke<1.1 and int(game.t*8)%2 and anim=="stand": return "stand_talk"
	if anim=="sit_base" and fposmod(game.t,3.7)>3.55: return "sit_blink"
	return anim

# ------------------------------------------------ 집: 물건 자리
# 토비 방석과 밥그릇은 둘이 놓은 가구를 피해 빈 곳을 고른다.
func settle_things():
	var spots=[]
	for q in 2:
		for i in 6:
			for j in 3: spots.append([q,52.+i*62.,54.+j*34.])
	var taken=[]
	for id in nest.placed_():
		if nest.ITEMS[id][1]!="floor": continue
		var o=nest.owned[id]
		taken.append([o[0],o[1],o[2],nest.Nest.AT[id][2]/nest.HD])
	bed=roomy(spots,taken,74.,[0,330.,104.])
	taken.append([bed[0],bed[1],bed[2],80.])
	dish=roomy(spots,taken,36.,[bed[0],bed[1]-62.,bed[2]+6.])
	taken.append([dish[0],dish[1],dish[2],40.])
	for q in toys:
		var s=roomy(spots,taken,24.,[q[1],q[2],q[3]])
		q[1]=s[0]
		q[2]=s[1]
		q[3]=s[2]
		taken.append([s[0],s[1],s[2],26.])

# 가구에 가리지 않는 자리. 가까운 곳부터, 앞쪽부터 고른다.
func open_spot(q,wish):
	var best=wish
	var least=1e9
	for i in 13:
		for j in 5:
			var s=Vector2(48.+i*27.,60.+j*16.)
			var cost=s.distance_to(wish)*.1-s.y*.12
			for id in nest.placed_():
				var o=nest.owned[id]
				if o[0]!=q or nest.ITEMS[id][1]!="floor": continue
				var w=nest.Nest.AT[id][2]/nest.HD
				var h=nest.Nest.AT[id][3]/nest.HD
				var over=clampf(((w+56.)*.5-absf(s.x-o[1]))/30.,0.,1.)
				if o[2]>=s.y: cost+=over*clampf((s.y-(o[2]-h)+14.)/30.,0.,1.)*60.
				elif s.y-o[2]<14.: cost+=over*14.
			if cost<least:
				least=cost
				best=s
	return best

func roomy(spots,taken,w,wish):
	var best=wish
	var least=1e9
	for s in [wish]+spots:
		if s[1]<w*.5+4 or s[1]>nest.RW-w*.5-4: continue
		var cost=absf(s[1]-wish[1])*.12+absf(s[2]-wish[2])*.12+(30. if s[0]!=wish[0] else 0.)
		if s[2]<60. and absf(s[1]-nest.DOOR[s[0]])<60.: cost+=400.
		for o in taken:
			if o[0]!=s[0]: continue
			cost+=maxf(0.,(w+o[3])*.5-absf(s[1]-o[1]))*maxf(0.,26.-absf(s[2]-o[2]))
		if cost<least:
			least=cost
			best=s
	return best.duplicate()

# ------------------------------------------------ 집: 움직임
func here_(): return nest.spot(r,x,y)
func tell(kind,size=16):
	var s=any(LINES[kind]) if LINES.has(kind) else kind
	hush()
	nest.say(s,here_()+Vector2(0,-50-up),size,"fff6dc",1.7+s.length()*.03,true)
	bubble=nest.words[-1]
	voice()
	return s

# 말풍선은 토비를 따라다니고, 새 말을 하면 앞의 말은 지운다.
var bubble=null
func hush():
	if bubble!=null: bubble.age=bubble.life
	bubble=null

func voice():
	spoke=game.t
	if rng.randf()<.35: game.audio.hit("bark",-13,rng.randf_range(1.35,1.6))
	else: game.audio.hit("voice_bunny",-7,rng.randf_range(1.45,1.75))

func hold(secs,my):
	var end=nest.clock+secs
	while nest.clock<end:
		await nest.ticked
		if my!=token: return false
	return my==token

func go_to(q,gx,gy,my,fast=false,name_=""):
	up=0.
	running=true
	gx=clampf(gx,26.,nest.RW-26.)
	gy=clampf(gy,5.,nest.FD-14.)
	while true:
		var through=r!=q
		var d=(Vector2(nest.DOOR[r],4.) if through else Vector2(gx,gy))-Vector2(x,y)
		if d.length()<4.:
			if not through: break
			nest.opened[r]=nest.clock+.4
			r=q
			x=nest.DOOR[r]
			nest.opened[r]=nest.clock+.5
			continue
		var m=d.limit_length((230. if fast else 112.)*nest.step_dt)
		x+=m.x
		y+=m.y
		step+=nest.step_dt*(15. if fast else 13.)
		if absf(d.x)>3.: face=1 if d.x>0. else -1
		if name_!="": pose(name_)
		elif absf(d.x)<absf(d.y)*.5: pose("back" if d.y<0. else "front")
		else: pose("run" if fast else "walk")
		if prints.size()>0 and prints[-1][4]>nest.clock+24. and Vector2(prints[-1][1],prints[-1][2]).distance_to(Vector2(x,y))>17. and prints.size()<16: prints.append([r,x,y,face,nest.clock+30.])
		await nest.ticked
		if my!=token:
			running=false
			return false
	running=false
	return true

func start():
	token+=1
	busy=true
	up=0.
	washing=false
	brushing=false
	foam=0
	ball=null
	running=false
	return token

func rest(my,secs=0.):
	if my!=token: return
	busy=false
	next_at=nest.clock+(secs if secs>0. else rng.randf_range(1.2,3.4))
	if anim not in ["curl","belly","fluffy","flat"]: pose("sit_smile" if rng.randf()<.5 else "sit_base")

# 둘 중 하나와 함께 하는 일을 시작한다. 하던 놀이는 멈춘다.
func partner():
	nest.token+=1
	nest.busy=true
	nest.asleep=false
	nest.using.clear()
	nest.flying=null
	for g in nest.two: nest.calm(g)
	return nest.two[game.state.hero]

# 집에 들어올 때
func arrive():
	settle_things()
	hairs=hairs.slice(0,6)
	var my=start()
	if out:
		out=false
		refused=false
		r=0
		x=nest.DOOR[0]-26.
		y=16.
		prints=[[0,x,y,1,nest.clock+30.]]
		pose("walk")
		came_home(my)
	else:
		prints=[]
		r=0
		x=140.
		y=96.
		pose("sit_shock")
		welcome(my)

func came_home(my):
	if not await hold(.9,my): return
	if not await go_to(0,170.,104.,my): return
	pose("shake")
	game.audio.hit("whoosh",-8,1.3)
	nest.throw("drop" if game.weather.moisture+game.weather.snow>.2 else "dust",here_()+Vector2(0,-30),9)
	if not await hold(.9,my): return
	pose("sit_grin")
	tell("back")
	if not await hold(1.8,my): return
	rest(my)

func welcome(my):
	if not await hold(1.,my): return
	var g=nest.two[game.state.hero]
	pose("sit_love")
	tell("hello")
	if not await hold(.7,my): return
	if not await go_to(0,g.x-34.,g.y+8.,my,true): return
	for i in 4:
		pose("run")
		up=0.
		var from=nest.clock
		face=-face
		while nest.clock-from<.34:
			up=sin(PI*(nest.clock-from)/.34)*22.
			step+=nest.step_dt*12.
			await nest.ticked
			if my!=token: return
		up=0.
	pose("sit_love")
	nest.throw("heart",here_()+Vector2(0,-40),7)
	if g.run==0 and not nest.deco: nest.bounce_(g,"jelly")
	if not await hold(1.8,my): return
	rest(my)

# 매 순간
func update_home(_dt):
	if bubble!=null: bubble.p=here_()+Vector2(0,-56-up)
	if nest.clock>hair_at and hairs.size()<9:
		hair_at=nest.clock+rng.randf_range(12.,22.)
		hairs.append([r,x+rng.randf_range(-20,20),clampf(y+rng.randf_range(-6,8),8.,nest.FD-6.),rng.randf()*6.])
	prints=prints.filter(func(q): return q[4]>nest.clock)
	if not busy and not nest.deco and nest.clock>next_at: live()

# ------------------------------------------------ 집: 혼자 놀기
func live():
	var my=start()
	if nest.dark:
		await sleep_(my)
		return
	var list=["wander","wander","tail","sock","belly_","doze","door","bow_","window","between","sing","chew","follow","talk"]
	for g in nest.two:
		if g.pose in [2,14] or nest.lit("burner") or nest.lit("steamer") or nest.lit("table") or nest.lit("fridge"): list+=["beg_","beg_","beg_"]
	if nest.owned.get("sofa")!=null and not nest.lit("sofa"): list+=["sofa_"]
	var pick=any(list)
	if pick==last: pick=any(list)
	last=pick
	await call(pick,my)
	rest(my)

func wander(my):
	var q=r if rng.randf()<.7 else 1-r
	var s=open_spot(q,Vector2(rng.randf_range(40.,380.),rng.randf_range(30.,122.)))
	if not await go_to(q,s.x,s.y,my,rng.randf()<.25): return
	if rng.randf()<.5:
		pose("sniff")
		if not await hold(1.4,my): return
	pose(any(["sit_smile","tilt","sit_pant"]))
	await hold(rng.randf_range(1.,2.6),my)

func talk(my):
	pose(any(["sit_smile","tilt","sit_grin","sit_pant"]))
	tell("idle")
	await hold(2.4,my)

func tail(my):
	if not await front(my): return
	tell("tail")
	var end=nest.clock+rng.randf_range(1.8,3.)
	var n=0
	while nest.clock<end:
		pose("run")
		n+=1
		face=1 if int(nest.clock*7)%2 else -1
		step+=nest.step_dt*13.
		if int(nest.clock*3)!=int((nest.clock-nest.step_dt)*3): nest.throw("dust",here_(),1,.3)
		await nest.ticked
		if my!=token: return
	pose("shake")
	since=game.t-1.
	game.audio.hit("slip",-10,1.3)
	if not await hold(1.1,my): return
	pose("flat")
	await hold(1.6,my)

# 양말 훔치기: 가까운 쪽이 쫓아온다
func sock(my):
	var g=nest.two[rng.randi()%2]
	if not await go_to(g.r,g.x+26.,g.y+4.,my,true): return
	pose("sock")
	nest.say("쏙!",here_()+Vector2(0,-60),24,"ffe08a")
	game.audio.hit("pop",-5)
	tell("sock")
	var chasing=not nest.busy and not nest.deco and not nest.dark
	var nt=0
	if chasing:
		nest.token+=1
		nest.busy=true
		nt=nest.token
		nest.calm(g)
		nest.pose(g,102)
	for i in 3:
		var q=r if rng.randf()<.7 else 1-r
		var tx=rng.randf_range(40.,380.)
		if chasing and nt==nest.token and i<2:
			nest.tell(g,any(["토비야, 양말!!","그거 아빠 거야!" if g.k==0 else "그거 엄마 거야!","거기 서~!"]))
			nest.walk_to(g,q,tx-50.,90.,nt,true)
		if not await go_to(q,tx,rng.randf_range(30.,122.),my,true,"sock"): return
	pose("belly")
	nest.throw("sock",here_()+Vector2(0,-20),1,.8)
	tell("belly" if chasing else "sofa")
	if chasing and nt==nest.token:
		nest.pose(g,any([101,116,100+nest.MELT]))
		game.audio.hit("giggle",-8)
	if not await hold(2.2,my): return
	if chasing and nt==nest.token: nest.done(nt)

func belly_(my):
	if not await front(my): return
	pose("belly")
	tell("belly")
	await hold(rng.randf_range(2.4,4.),my)

func doze(my):
	if not await go_to(bed[0],bed[1],bed[2]+1.,my): return
	up=5.
	pose("curl")
	await dream(rng.randf_range(5.,9.),my)

func dream(secs,my):
	var end=nest.clock+secs
	while nest.clock<end:
		nest.throw("zed",here_()+Vector2(14*face,-34-up),1)
		if rng.randf()<.12: tell("쿨… 간식… 냠…",13)
		if not await hold(1.1,my): return false
	return true

func door(my):
	if not await go_to(0,nest.DOOR[0]-30.,14.,my): return
	pose("leash")
	tell("door")
	if not await hold(2.6,my): return
	pose("sit_beg")
	await hold(1.6,my)

func bow_(my):
	var g=nest.two[rng.randi()%2]
	if not await go_to(g.r,g.x+48.,g.y+6.,my): return
	face=-1
	pose("bow")
	tell("bow")
	game.audio.hit("bark",-9,1.3)
	if not await hold(1.4,my): return
	for i in 3:
		if not await go_to(g.r,rng.randf_range(40.,380.),rng.randf_range(30.,120.),my,true): return
	pose("sit_pant")
	await hold(1.2,my)

func window(my):
	var q=rng.randi()%2
	if not await go_to(q,nest.GLASS_AT[q]-20.,8.,my): return
	pose("back")
	up=10.
	tell("window")
	if not await hold(2.8,my): return
	up=0.

func between(my):
	var a=nest.two[0]
	var b=nest.two[1]
	if a.r!=b.r: return
	if not await go_to(a.r,(a.x+b.x)*.5,maxf(a.y,b.y)+7.,my,true): return
	pose("sit_love")
	tell("between")
	nest.throw("heart",here_()+Vector2(0,-44),5)
	if not nest.busy:
		for g in nest.two: nest.pose(g,100+nest.LOVE,1.8)
	await hold(2.6,my)

# 노래하면 옆집에는 멍멍으로 들린다
func sing(my):
	if not await front(my): return
	pose("sit_grin")
	tell("sing")
	for i in 5:
		game.audio.hit("bark",-10,[1.,1.12,1.26,1.12,1.5][i]*1.2)
		nest.throw("note",here_()+Vector2(0,-46),2)
		if not await hold(.42,my): return
	nest.say("(옆집) 멍멍 소리 귀엽네~",nest.org[r]/nest.hs+Vector2(110,40),14,"cfd8f0",1.8,true)
	await hold(1.6,my)

func chew(my):
	var q=toys[rng.randi()%2]
	if not await go_to(q[1],q[2]-20.,q[3]-1.,my): return
	face=1
	pose("sniff")
	for i in 4:
		game.audio.hit("crunch" if q[0]=="bone" else "chirp",-17,1.5)
		if not await hold(.5,my): return
	pose("sit_lick")
	await hold(1.,my)

func follow(my):
	var g=nest.two[rng.randi()%2]
	for i in 3:
		if not await go_to(g.r,g.x-36.*g.face,g.y+4.,my): return
		face=g.face
		pose(any(["sit_pant","tilt","sit_smile"]))
		if not await hold(1.4,my): return

func beg_(my):
	var g=nest.two[rng.randi()%2]
	if not await go_to(g.r,g.x+40.,g.y+9.,my,true): return
	face=-1
	pose("sit_beg")
	tell("beg")
	if not await hold(2.4,my): return
	if rng.randf()<.6:
		pose("stand2")
		if not await hold(1.2,my): return
		nest.throw("bread",here_()+Vector2(-20,-60),1,.5)
		pose("sit_lick")
		game.audio.hit("crunch",-9,1.3)
		await hold(1.4,my)

func sofa_(my):
	var o=nest.owned.get("sofa")
	if o==null: return
	if not await go_to(o[0],o[1],o[2]+1.,my,true): return
	up=19.
	pose("belly" if rng.randf()<.5 else "curl")
	tell("sofa")
	await hold(rng.randf_range(4.,7.),my)
	up=0.

# 불을 끄면 둘 사이로 파고든다
func sleep_(my):
	var o=nest.owned.get("futon")
	var q=[o[0],o[1],o[2]+3.] if o!=null else bed
	if not await go_to(q[0],q[1],q[2],my): return
	tell("night",14)
	up=13. if o!=null else 4.
	pose("curl")
	while nest.dark:
		if not await dream(3.3,my): return
	pose("sit_shock")
	rest(my,1.4)

# ------------------------------------------------ 집: 만지기와 놀아 주기
func hit(p):
	if not nest.on: return false
	var q=here_()*nest.hs-Vector2(0,up)*nest.hs
	var wide=36. if anim in ["belly","flat","walk","run","sock"] else 26.
	return Rect2(q+Vector2(-wide,-52)*nest.hs,Vector2(wide*2,58)*nest.hs).has_point(p)

func touch(p):
	pets+=1
	if washing or brushing:
		stroke()
		return
	var high=(here_().y*nest.hs-p.y)/nest.hs-up
	var my=start()
	var kind="belly" if anim=="belly" else ("head" if high>20. else "paw")
	if kind=="head" and pets%4==3: kind="belly"
	if anim=="curl":
		pose("sit_shock")
		tell(any(["으응? 아침이야?","토비 안 자써!"]))
	else:
		pose({"head":"sit_love" if pets%3==2 else "sit_grin","belly":"belly","paw":"paw"}[kind])
		tell(kind)
	bark_at=game.t
	nest.glow_until=game.t+4.
	game.audio.hit("sparkle" if kind!="belly" else "giggle",-9,1.3)
	nest.throw("heart",here_()+Vector2(0,-42),4)
	settle_down(my,2.6 if kind!="belly" else 3.4)

func settle_down(my,secs):
	if await hold(secs,my): rest(my)

# 손가락으로 문지르기
func stroke():
	if washing:
		foam=mini(foam+1,14)
		game.audio.hit("splash",-12,rng.randf_range(1.2,1.6))
		nest.throw("bubble",here_()+Vector2(0,-46),3)
	elif brushing:
		foam+=1
		game.audio.hit("sweep",-14,1.4)
		nest.throw("fluff",here_()+Vector2(0,-30),3)
	else:
		if not busy or anim not in ["sit_love","belly"]:
			var my=start()
			pose("belly" if rng.randf()<.3 else "sit_love")
			tell("head")
			settle_down(my,2.8)
		if int(game.t*5)%3==0: nest.throw("heart",here_()+Vector2(0,-44),1)

func command(k):
	match k:
		"snack": snack()
		"ball": play_ball()
		"bath": wash()
		"brush": comb()
		"walk": go_out()

func beside(g,gap=46.):
	return clampf(x+(-gap if x>nest.RW*.5 else gap),30.,nest.RW-30.)

func snack():
	var my=start()
	var g=partner()
	var nt=nest.token
	pose("sit_spark")
	tell("snack")
	if not await front(my): return
	pose("sit_spark")
	if not await nest.walk_to(g,r,beside(g),y-2.,nt,true): return stop(my)
	face=1 if g.x>x else -1
	g.face=-face
	nest.pose(g,106)
	nest.tell(g,any(["토비, 손!","앉아! 손!"]))
	if not await hold(1.1,my): return
	pose("paw")
	game.audio.hit("clap",-9,1.4)
	if not await hold(.9,my): return
	if rng.randf()<.55:
		# 기다려
		nest.tell(g,"기다려…")
		pose("sit_beg")
		if not await hold(1.4,my): return
		tell("…지금?",14)
		nest.throw("drop",here_()+Vector2(0,-18),2,.3)
		if not await hold(1.1,my): return
		tell("……지금??",17)
		pose("stand2")
		if not await hold(1.1,my): return
		nest.tell(g,"먹어!")
	pose("sit_lick")
	nest.throw("bread",here_()+Vector2(-18*face,-60),1,.6)
	game.audio.hit("crunch",-4,1.25)
	nest.throw("heart",here_()+Vector2(0,-44),6)
	if nt==nest.token: nest.pose(g,100+nest.LOVE)
	if not await hold(.8,my): return
	tell(any(["냠냠… 하나 더어!","토비 인생 간식이야!","씹지도 않아써. 하나 더?"]))
	if not await hold(1.6,my): return
	if nt==nest.token: nest.done(nt)
	rest(my)

func front(my):
	var q=open_spot(r,Vector2(x,y))
	return await go_to(r,q.x,q.y,my,true)

func stop(my):
	if my==token: rest(my)

func play_ball():
	var my=start()
	var g=partner()
	var nt=nest.token
	pose("bow")
	tell("ball")
	if not await nest.walk_to(g,r,beside(g,60.),y,nt,true): return stop(my)
	for n in 3:
		var from=Vector2(g.x,g.y)
		var q=r
		var to=ball_goal if ball_goal!=null else Vector2(rng.randf_range(40.,380.),rng.randf_range(24.,122.))
		ball_goal=null
		nest.pose(g,111)
		nest.tell(g,any(["간다~!","토비, 잡아!","멀리 던진다!"]),15)
		if not await hold(.45,my): return
		nest.pose(g,101)
		game.audio.hit("whoosh",-6,1.2)
		var at=nest.clock
		face=1 if to.x>x else -1
		pose("sit_spark")
		while nest.clock-at<.8:
			var k=(nest.clock-at)/.8
			var s=from.lerp(to,k)
			ball={"r":q,"x":s.x,"y":s.y,"up":absf(sin(k*PI*1.5))*(60.-34.*k)}
			await nest.ticked
			if my!=token: return
			if nt!=nest.token: return stop(my)
		game.audio.hit("boing",-14,1.5)
		if not await go_to(q,to.x-12.*face,to.y,my,true): return
		ball=null
		game.audio.hit("pop",-8,1.3)
		if n==1 and rng.randf()<.5:
			# 물고 안 준다
			tell(any(["이거 토비 거야~","안 줘어! 잡아 봐!"]))
			if not await go_to(q,rng.randf_range(50.,370.),rng.randf_range(30.,120.),my,true,"ball"): return
			if not await hold(.6,my): return
		if not await go_to(q,g.x+(30. if g.x<200 else -30.),g.y+3.,my,false,"ball"): return
		pose("sit_pant")
		nest.pose(g,109)
		nest.throw("heart",here_()+Vector2(0,-44),3)
		if not await hold(.7,my): return
		if nt!=nest.token: return stop(my)
		if n<2: tell(any(["또! 또!","한 번만 더어!"]),15)
	pose("flat")
	tell("토비… 하얗게 불태워써…")
	nest.pose(g,any([101,116]))
	if not await hold(2.,my): return
	if nt==nest.token: nest.done(nt)
	rest(my)
var ball_goal=null

func wash():
	var my=start()
	var g=partner()
	var nt=nest.token
	pose("sit_shock")
	tell("목욕…?! 토비 안 더러워어!")
	if not await hold(.8,my): return
	# 한 번은 도망간다
	if not await go_to(r,40. if x>210. else 380.,110.,my,true): return
	var q=open_spot(r,Vector2(210,96))
	q=Vector2(clampf(q.x,60.,360.),minf(q.y,108.))
	nest.walk_to(g,r,q.x+(66. if q.x<210. else -66.),q.y-12.,nt,true)
	if not await go_to(r,q.x,q.y,my): return
	if not await hold(.6,my): return
	washing=true
	foam=0
	up=9.
	pose("bath")
	game.audio.hit("splash",-2)
	nest.throw("drop",here_()+Vector2(0,-20),12)
	tell("bath")
	nest.say("손가락으로 문질러 주세요!",here_()+Vector2(0,-108),15,"fff6dc",2.6)
	g.face=1 if x>g.x else -1
	nest.pose(g,109)
	var end=nest.clock+6.5
	var said=false
	while nest.clock<end:
		if int(nest.clock*2.)!=int((nest.clock-nest.step_dt)*2.):
			foam=mini(foam+1,14)
			nest.throw("bubble",here_()+Vector2(0,-46),1)
			if nt==nest.token: nest.bounce_(g,"jelly")
		if foam>5 and not said:
			said=true
			tell(any(["간지러워어~","힝… 조금 시원하다…"]))
		await nest.ticked
		if my!=token: return
		if nt!=nest.token: break
	washing=false
	up=0.
	pose("shake")
	since=game.t
	game.audio.hit("splash",-1,.9)
	game.audio.hit("whoosh",-5)
	for i in 3:
		nest.throw("drop",here_()+Vector2(0,-30),14,1.2)
		if not await hold(.32,my): return
	# 다 튀었다
	if nt==nest.token:
		for o in nest.two:
			if o.r!=r: continue
			o.run=0
			nest.pose(o,any([102,114,100+nest.MELT]))
			nest.throw("drop",nest.spot(o.r,o.x,o.y)+Vector2(0,-60),7)
		nest.tell(g,any(["우리가 더 젖었어…","토비야아!!","누가 목욕한 거야?"]))
	if not await hold(1.4,my): return
	hairs.clear()
	prints.clear()
	pose("sit_grin")
	tell("clean")
	nest.throw("star",here_()+Vector2(0,-40),7)
	game.audio.hit("sparkle",-5)
	if not await hold(1.8,my): return
	if nt==nest.token: nest.done(nt)
	rest(my)

func comb():
	var my=start()
	var g=partner()
	var nt=nest.token
	if not await front(my): return
	pose("sit_smile")
	if not await nest.walk_to(g,r,beside(g,46.),y-2.,nt,true): return stop(my)
	brushing=true
	foam=0
	tell("brush")
	nest.say("쓱쓱 문질러 주세요!",here_()+Vector2(0,-100),15,"fff6dc",2.4)
	g.face=1 if x>g.x else -1
	nest.pose(g,109)
	var end=nest.clock+5.
	while nest.clock<end:
		pose("sit_grin" if foam%2 else "sit_blink")
		if int(nest.clock*2.2)!=int((nest.clock-nest.step_dt)*2.2):
			foam+=1
			nest.throw("fluff",here_()+Vector2(0,-28),2)
			game.audio.hit("sweep",-19,1.5)
		await nest.ticked
		if my!=token: return
		if nt!=nest.token: break
	brushing=false
	hairs.clear()
	pose("fluffy")
	fluffy_until=nest.clock+20.
	nest.throw("star",here_()+Vector2(0,-40),9)
	nest.throw("fluff",here_()+Vector2(0,-30),10)
	game.audio.hit("tada",-9,1.2)
	tell("fluffy")
	if nt==nest.token:
		nest.pose(g,102)
		nest.tell(g,any(["토비가 두 배가 됐어!","구름이야, 강아지야?"]))
	if not await hold(3.2,my): return
	if nt==nest.token: nest.done(nt)
	rest(my,2.)

func go_out():
	var my=start()
	partner()
	var nt=nest.token
	pose("leash")
	tell("go")
	game.audio.hit("bark",-5,1.25)
	for g in nest.two: nest.walk_to(g,0,nest.DOOR[0]-16.*g.k,12.,nt,true)
	if not await hold(.7,my): return
	if not await go_to(0,nest.DOOR[0]-36.,14.,my,true): return
	var end=nest.clock+2.4
	while (nest.two[0].run or nest.two[1].run) and nest.clock<end:
		await nest.ticked
		if my!=token: return
	if game.t-game.iris_at<1.: return rest(my)
	begin_walk()
	nest.leave()

# 토비를 두고 나갈 때
func left():
	if out: return
	var my=start()
	pose("sit_pout")
	tell(any(["나두… 나두 데려가아…","토비 두고 가…? 진짜…?","빨리 와야 해애… 약속!"]))
	settle_down(my,3.)

func begin_walk():
	out=true
	refused=false
	doing=""
	goal=null
	flop_at=game.t+rng.randf_range(26.,42.)
	sniff_at=game.t+4.
	talk_at=game.t+3.
	beg_at=0.
	chat_at=game.t+3.
	sky_at=game.t+5.

# ------------------------------------------------ 집: 그리기
func home_list(list,q):
	for a in hairs:
		if a[0]==q: list.append([-1.,3,["hair",a[1],a[2],a[3]]])
	for a in prints:
		if a[0]==q: list.append([-1.,3,["steps",a[1],a[2],0. if a[3]>0 else PI]])
	if q==0: list.append([9.,3,["shoes",326.,17.,0.]])
	if bed[0]==q: list.append([bed[2],3,["bed",bed[1],bed[2],0.]])
	if dish[0]==q: list.append([dish[2],3,["bowl",dish[1],dish[2],0.]])
	for a in toys:
		if a[1]==q: list.append([a[3],3,[a[0],a[2],a[3],0.]])
	if ball!=null and ball.r==q: list.append([ball.y,3,["ball",ball.x,ball.y,game.t*9.,ball.up]])
	if r==q: list.append([y+.2,2,self])

func draw_thing(a):
	var q=nest.org[cur]+Vector2(a[1],nest.WH+a[2]-(a[4] if a.size()>4 else 0.))*nest.hs
	var k=nest.hs
	var shade=Color(1,1,1,.75) if a[0]=="steps" else Color.WHITE
	if a[0] in ["bed","bowl","ball","duck","bone"]: nest.oval(q.x,nest.org[cur].y+(nest.WH+a[2]-1)*k,Cell.AT[a[0]][2]/PD*.46*k,3*k,"40294330")
	good(nest,a[0],q*game.factor,k*game.factor,a[3] if a[0] in ["ball","steps"] else 0.,shade,a[0] in ["ball","steps","hair"])
	done_()
var cur=0
func done_(): nest.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)

func draw_home():
	var k=nest.hs
	var q=nest.org[r]+Vector2(x,nest.WH+y-up)*k
	var a=game.t-bark_at
	var sq=Vector2.ONE+(Vector2(.14,-.14)*exp(-4.*a)*cos(a*20) if a<1. else Vector2.ZERO)
	a=game.t-since
	if a<.4: sq+=Vector2(-.08,.1)*exp(-8.*a)*cos(a*24)
	var breath=sin(game.t*(2. if anim=="curl" else 4.4))
	sq+=Vector2(-.008,.014)*breath
	if washing: nest.pic("tub",q.x,q.y+14*k,k*.86)
	else: nest.oval(q.x,nest.org[r].y+(nest.WH+y-1)*k,(26 if anim in ["flat","belly","run","walk"] else 18)*k,3.6*k,"40294350")
	var n=shown()
	if nest.clock<fluffy_until and n.begins_with("sit"): n="fluffy"
	paint(nest,q*game.factor,k*game.factor*(1.04 if n=="fluffy" else 1.),n,0,sin(game.t*46)*.07 if anim=="shake" else 0.,Color.WHITE,sq)
	done_()
	if washing:
		nest.pic("tub_",q.x,q.y+18*k,k*.86)
		for i in foam:
			var s=q+Vector2(sin(i*2.4)*(20+i%3*7),-12-(i%5)*9-absf(sin(game.t*2+i))*2)*k
			nest.oval(s.x,s.y,(4+i%3)*k,(4+i%3)*k,"ffffffdd")
			nest.oval(s.x-1.4*k,s.y-1.6*k,1.3*k,1.2*k,"cfeaf5")
	if brushing: 
		good(nest,"comb",(q+Vector2(10*sin(game.t*6),-34+8*cos(game.t*6))*k)*game.factor,k*game.factor,-.5)
		done_()

# 벽의 낙서와 키 재기 눈금, 냉장고 자석
func wall_marks(q):
	cur=q
	var o=nest.org[q]
	var k=nest.hs
	var f=game.factor
	if q==0: good(nest,"grow",(o+Vector2(336,124)*k)*f,k*f,0.,Color.WHITE,true)
	else: good(nest,"scribble",(o+Vector2(150,146)*k)*f,k*f,-.03,Color.WHITE,true)
	done_()

func fridge_marks(q,k):
	var f=game.factor
	for a in [["photo",-13,-82,-.06],["note",3,-86,.05],["magnet1",5,-73,0.],["magnet0",-17,-28,.1],["magnet0",9,-26,-.2]]: good(nest,a[0],(q+Vector2(a[1],a[2])*k)*f,k*f*.95,a[3],Color.WHITE,true)
	done_()

# ================================================ 산책
func say_(s,secs=1.8):
	if LINES.has(s): s=any(LINES[s])
	hush()
	life.say(s,pos+Vector2(0,-58),16,"fff6dc",secs,true)
	bubble=life.words[-1]
	voice()
	heard()

# 지나가던 사람은 멍멍으로 듣는다
var heard_at=8.0
func heard():
	if game.t<heard_at: return
	for f in game.folks:
		if absf(f.position.x-pos.x)<170 and absf(f.position.y-pos.y)<90:
			heard_at=game.t+15.
			life.after(1.1,func():
				if is_instance_valid(f): life.say(any(HEARD),f.position+Vector2(0,-112),15,"fff6dc",1.7,true))
			if rng.randf()<.5: life.after(2.6,func():
				if game.mode=="walk": life.say(any(OURS),game.state.pos+Vector2(0,-112),15,"fff6dc",1.7,true))
			return

func act(what,secs):
	doing=what
	doing_until=game.t+secs

func away(): return not out or game.mode in ["select","home","diner","trip"] or game.trip.busy()

func update_street(dt):
	item.visible=not away()
	if away():
		if out:
			pos=game.state.pos+Vector2(-30,6)
			doing=""
			goal=null
		return
	var t=game.t
	var p=game.state.pos
	if pos.distance_to(p)>460.: pos=p+Vector2(-40,6)
	var gone=pos.distance_to(p)
	if doing!="" and t>doing_until: finish()
	if doing=="": choose(dt)
	var move=Vector2.ZERO
	if doing in ["flop","home"]:
		# 버티면 배로 끌려간다
		if gone>LEAD:
			move=(p-pos)*(1.-LEAD/gone)
			if int(t*8)!=int((t-dt)*8): life.throw("dust",pos,1,.3)
			if t>drag_said:
				drag_said=t+3.2
				say_("drag")
		pose("flop")
	elif doing=="chat":
		var q=pal.position if is_instance_valid(pal) else pos
		var d=q+Vector2(-46*pal_side,8)-pos
		if d.length()>5.:
			move=d.limit_length(dt*210.)
			step+=dt*13.
			pose("walk")
		else: pose("tilt" if int(t/2.)%2 else "sit_grin")
		face=pal_side
		if gone>LEAD*2.6 or not is_instance_valid(pal): doing=""
	elif doing=="hop":
		pose("run")
		step+=dt*10.
		if gone>LEAD*1.5: doing=""
	elif doing=="melt": pose("flat")
	elif doing in ["sniff","pee","beg","eat","shake","curl","belly","sit"]:
		pose({"sniff":"sniff","pee":"pee","beg":"sit_beg","eat":"fish","shake":"shake","curl":"curl","belly":"belly","sit":anim}[doing])
		if gone>LEAD*1.7:
			doing=""
			goal=null
	else:
		var to=goal if goal!=null else heel(p)
		var d=to-pos
		if d.length()>(6. if goal!=null or game.moving==0 else 16.):
			var fast=d.length()>70. or game.hero.dash
			move=d.normalized()*minf(d.length(),dt*(300. if fast else 185.)*maxf(1.,game.pace*.9))
			step+=dt*(15. if fast else 13.)
			if absf(d.x)>4.: face=1 if d.x>0. else -1
			if absf(d.x)<absf(d.y)*.6: pose("back" if d.y<0. else "front")
			else: pose("run" if fast else "walk")
		elif goal!=null:
			goal=null
			var next=after_goal
			after_goal=""
			reach(next)
		elif anim in ["walk","run","back","front"]:
			pose(any(["sit_pant","sit_smile","stand"]))
			face=1 if p.x>pos.x else -1
	hop=absf(sin(t*9.))*15. if doing=="hop" else maxf(0.,hop-dt*90.)
	if game.weather.moisture>.3 and move.length()>.5 and int(t*7)!=int((t-dt)*7): life.throw("drop",pos,1,.35)
	pos+=move
	item.position=pos
	if bubble!=null: bubble.p=pos+Vector2(0,-62)
	item.queue_redraw()

# 주인공이 서 있으면 짝꿍 반대쪽에 앉는다
func heel(p):
	if game.moving==0: return p+Vector2(-50*life.beside,9)
	var tr=life.trail
	if tr.size()>8 and int(game.t/7.)%3==0: return tr[maxi(0,tr.size()-7)]+Vector2(0,11)
	return p+Vector2(46*game.face if game.hero.side else 38,12)      # 거의 앞장선다

func choose(_dt):
	var t=game.t
	var p=game.state.pos
	if goal!=null: return
	if t>talk_at:
		talk_at=t+rng.randf_range(7.,13.)
		say_("folk" if rng.randf()<.35 and heard_at<t else "walk")
	if game.indoor or game.mode!="walk": return
	if t>chat_at:
		for f in game.folks+game.obstacles:
			if f.kind in ["walker","npc"] and f.data[0]==5 and f.position.distance_to(p)<165.:
				gossip(f)
				return
	if t>sky_at:
		sky_at=t+rng.randf_range(11.,18.)
		var w=game.weather
		if w.moisture>.4:
			say_("rain")
			if game.moving==0:
				act("hop",1.1)
				life.throw("drop",pos,8,.7)
				game.audio.hit("splash",-10,1.3)
			return
		if w.snow>.4 or w.cover>.5:
			say_("snow")
			act("hop",1.7)
			life.throw("fluff",pos,6,.6)
			return
		if w.season==1 and game.hour>10. and game.hour<17.5 and w.moisture<.05:
			say_("hot")
			act("melt",3.4 if game.moving==0 else 1.6)
			return
	if t>beg_at:
		for o in game.obstacles:
			if o.kind=="cart" and o.position.distance_to(p)<150.:
				beg_at=t+50.
				goal=o.position+Vector2(-70,60)
				after_goal="beg"
				return
	if t>sniff_at and game.moving>0:
		sniff_at=t+rng.randf_range(7.,14.)
		for o in game.obstacles+life.things:
			if o.kind in ["pole","post","tree","lamp"] or (o.kind=="thing" and o.data[0] in ["hedge","bench","bollard","trash","bed"]):
				if absf(o.position.x-p.x)<LEAD and absf(o.position.y-p.y)<76.:
					goal=o.position+Vector2(-22 if p.x<o.position.x else 22,7)
					after_goal="mark" if o.kind in ["pole","post","tree","lamp"] else "sniff"
					return
	if t>flop_at and game.moving>0 and game.nest!=null:
		flop_at=t+rng.randf_range(45.,80.)
		act("flop",4.6)
		say_("flop")
		life.after(.9,func():
			if game.mode=="walk": life.say(any(["토비야아…","또 시작이다","집에 갈 때 안아 줘야겠다"]),life.buddy.position+Vector2(0,-112),16,"fff6dc",1.6,true))
		return
	# 오래 서 있으면 딴짓
	if game.quiet>5. and t>wake:
		wake=t+rng.randf_range(4.,8.)
		var what=any(["curl","belly","sit","sit","sit"])
		if what=="sit": pose(any(["tilt","sit_grin","sit_pant","paw","sit_love","sit_lick"]))
		act(what,rng.randf_range(2.6,4.6) if what!="curl" else 7.)

func reach(next):
	match next:
		"mark","sniff":
			act("sniff",1.5)
			after_goal=next if next=="mark" else ""
			if rng.randf()<.6: say_("sniff",1.5)
		"beg":
			face=1
			act("beg",2.8)
			after_goal="fed"
			say_("cart",2.2)

func finish():
	var was=doing
	doing=""
	if was=="sniff" and after_goal=="mark":
		after_goal=""
		act("pee",1.3)
		say_("pee",1.4)
		life.throw("drop",pos+Vector2(-20*face,-4),3,.3)
	elif was=="beg" and after_goal=="fed":
		after_goal=""
		life.say(any(["어이구, 눈 좀 봐. 옛다!","또 왔구나, 요 녀석~","꼬리는 네 거다!"]),pos+Vector2(80,-130),16,"fff6dc",1.8,true)
		life.throw("fish",pos+Vector2(20,-70),1,.7)
		game.audio.hit("voice_granny",-4)
		act("eat",2.6)
		life.after(.7,func(): say_("thanks",1.6))
		life.cheer(4)
	elif was=="eat":
		life.throw("heart",pos+Vector2(0,-46),5)
		pose("sit_lick")
	elif was in ["flop","home"]:
		pose("sit_grin")

# 콩이와 수다. 남들 귀에는 멍멍, 왈왈이다.
var pal
var pal_side=1
var chat_at=6.
var sky_at=5.
var told=[]
func gossip(f):
	chat_at=game.t+70.
	pal=f
	pal_side=1 if f.position.x>pos.x else -1
	if told.is_empty():
		told=range(GOSSIP.size())
		told.shuffle()
	var lines=GOSSIP[told.pop_back()]
	act("chat",lines.size()*2.1+.6)
	life.throw("note",pos+Vector2(0,-50),3)
	for i in lines.size():
		life.after(.3+i*2.1,func():
			if doing!="chat" or not is_instance_valid(pal): return
			game.audio.hit("bark",-9,1.45 if i%2==0 else 1.)
			if i%2==0:
				hush()
				life.say(lines[i],pos+Vector2(0,-62),16,"fff6dc",1.8,true)
				bubble=life.words[-1]
				spoke=game.t
			else: life.say(lines[i],pal.position+Vector2(26*pal_side,-74),16,"e8f3ff",1.8,true))
	life.after(lines.size()*2.1+.5,func():
		if game.mode!="walk" or not is_instance_valid(pal) or pal.position.distance_to(game.state.pos)>420.: return
		life.say(any(AFTER),game.state.pos+Vector2(0,-112),16,"fff6dc",1.7,true)
		game.feel(any([1,5,6]),1.3)
		life.cheer(3))

# 집에 가자고 하면 한 번은 드러눕는다. 참이면 조금 뒤에 다시 들어간다.
func refuse():
	if not out or refused or game.mode!="walk": return false
	refused=true
	goal=null
	act("home",3.)
	say_("home",2.2)
	game.audio.hit("bark",-6,1.2)
	game.feel(4,1.6)
	var where=game.town
	life.after(1.3,func():
		if game.mode=="walk": life.say(any(["간식 줄게, 가자~","토비야, 내일 또 오자","…안고 가자"]),game.state.pos+Vector2(0,-112),16,"fff6dc",1.5,true))
	life.after(2.7,func():
		if game.mode=="walk" and game.town==where and not nest.on and game.t-game.iris_at>1.6 and not game.trip.busy() and game.climb.kind=="": game.go_home())
	return true

# 거리에서 토비를 눌렀을 때
func poke():
	bark_at=game.t
	pets+=1
	if doing=="flop":
		act("sit",1.4)
		pose("sit_grin")
		say_("getup")
		game.feel(1,1.2)
	else:
		goal=null
		after_goal=""
		var k=["head","paw","belly"][pets%3]
		pose({"head":"sit_love","paw":"paw","belly":"belly"}[k])
		act("belly" if k=="belly" else "sit",2.4)
		say_(k)
		game.feel(life.LOVE,1.4)
	life.throw("heart",pos+Vector2(0,-44),5)
	game.audio.hit("sparkle",-7,1.3)
	life.cheer(1.5)

# town.gd가 부른다. on의 원점이 토비 발밑이다.
var hop=0.
func draw_street(on):
	var k=1./on.GRID
	on.oval(0,0,(25 if anim in ["walk","run","flop","flat","belly"] else 17)*k,3.6*k,"49304855")
	var a=game.t-bark_at
	var sq=Vector2.ONE+(Vector2(.14,-.14)*exp(-4.*a)*cos(a*20) if a<1. else Vector2.ZERO)
	sq+=Vector2(-.008,.014)*sin(game.t*4.4)
	leash(on,k)
	if on.SHADE>.02:
		var go=Cell.GO[dressed(shown())]
		var n_=go[0]+posmod(frame_of(dressed(shown()),go[1]),go[1])
		on.drape(PIC,Rect2((-MID if face>0 else MID-TW)*k*SIZE,(-SOLE-hop)*k*SIZE,TW*k*SIZE,TH*k*SIZE),Rect2(n_%Cell.COLS*TW*PD,int(n_/Cell.COLS)*TH*PD,TW*PD,TH*PD),(TH-SOLE)*k*SIZE-2.,1.,1.,face<0)
	var n=dressed(shown())
	if hop>0.: on.t=game.t
	if anim in ["walk","run","front","back"]:
		var beat=sin(step*PI*.5)
		sq+=Vector2(-.04,.054)*beat
		var depth=game.weather.depth_at(pos)
		if depth>.05:
			for i in 4:
				var u=fposmod(step*.25+i*.25,1.)
				on.draw_circle(Vector2((7.+13.*u)*(-1 if i%2 else 1),-sin(u*PI)*11.)*k,k*(2.-u),Color(.77,.94,1.,depth*(1.-u)))
	paint(on,Vector2(0,-hop)*k,k,n,0,0.,Color.WHITE,sq,-1 if n!="coat_walk" or anim in ["walk","run"] else 0)
	if game.weather.cover>.4 and anim not in ["belly"]:
		# 머리와 등에 쌓인 눈
		for i in 4: on.draw_texture_rect(on.DISC,Rect2(Vector2((-9+i*5)*face-3,-47-absf(i-1.5)*-1.6-hop)*k*SIZE,Vector2(7,4)*k),false,Color(1,1,1,.9))
	on.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# 목줄: 목에서 주인공 손까지. 가까우면 늘어지고 멀면 팽팽하다.
func leash(on,k):
	var neck=Vector2((12 if anim in ["walk","run","stand","sniff","flop","pee","fish"] else 0)*face,(-20 if anim!="flop" else -9))*k*SIZE*1.15
	var hand=game.state.pos-pos+Vector2(17*(game.face if game.hero.side else -signf(game.state.pos.x-pos.x+.01)),-20)*k
	var sag=maxf(2.,(LEAD-neck.distance_to(hand))*.42)
	var pts=PackedVector2Array()
	for i in 13:
		var q=i/12.
		pts.append(neck.lerp(hand,q)+Vector2(sin(game.t*3+q*5)*1.4,sag*4.*q*(1.-q)))
	for i in pts.size(): pts[i].y=minf(pts[i].y,maxf(hand.y+20*k,1.))
	on.draw_polyline(pts,on.c("5a2a30"),3.8,true)
	on.draw_polyline(pts,on.c("e0645a"),2.,true)
