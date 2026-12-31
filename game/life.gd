extends "res://ink.gd"
# 살아 있는 동네: 만지면 반응하고(1.4), 가만히 두면 콩트가 시작되고(1.5), 웃길수록 행복이 번진다(1.6).
# 반응을 늘리려면 REACT, 콩트를 늘리려면 skit() 아래 play_* 함수를 고친다.
var game
var bits=[]          # 날리는 조각
var words=[]         # 떠오르는 글자
var springs={}       # 출렁이는 물건
var later=[]         # 조금 뒤에 할 일
var pokes={}         # 물건마다 누른 횟수
var things=[]        # 장애물이 아닌 소품
var actors=[]
var bloom
var buddy
var trail=[]
var joy=0.0
var glow=0.0
var dance=0.0
var beat_at=0.0
var skit=-1
var skit_t=0.0
var skit_prev=0.0
var skit_rest=0.0
var bag=[]
var stage_at=Vector2.ZERO
var greeted={}
var five_at=9.0
var beside=-1
var step_n=0
var body_kind=""
var body_at=-9.0
var rng=RandomNumberGenerator.new()
const SKITS=8
# 표정과 동작 번호: ink.gd pose_cell 순서
const MELT=20
const LOVE=22
const DIZZY=23
const BLANK=24
const SMIRK=25
const ROAR=26
const WAVE=27
const SULK=29
const DANCE=30
const FIVE=36
const BURNT=38
const BLUSH=42
# 이름: [[글자, 소리, 조각, 개수, 출렁임, 주인공 표정], ...] 누를 때마다 다음 줄로 넘어간다
const REACT={
 "tree":[["우수수~","page","leaf",16,"shake",6],["도토리다!","pop","acorn",6,"shake",1],["벌이다아!","gasp","bee",9,"jelly",-14]],
 "cat":[["골골골…","meow","heart",4,"jelly",LOVE],["발라당~","meow","heart",7,"belly",LOVE],["캬악!","meow","star",5,"startle",-14]],
 "keeper":[["뽁!","pop","bubble",6,"wake",1],["어서 오세요!!","voice_owner","star",4,"grin",6],["…다시 쿨쿨","voice_owner","zed",3,"",5]],
 "ladies":[["깔깔깔!","giggle","note",6,"jelly",1],["어머 어머~","giggle","heart",5,"shake",SMIRK],["글쎄 그 집이…!","giggle","star",6,"jelly",-2]],
 "npc5":[["멍멍!","bark","heart",5,"jump",LOVE],["콩이, 손!","bark","star",5,"jelly",6],["핥짝핥짝","bark","drop",7,"shake",-1]],
 "npc4":[["지각이에요!","voice_alba","drop",5,"jump",4],["비켜 주세요~","voice_alba","dust",7,"shake",2],["빵 떨어진다!","slip","bread",3,"spin",-14]],
 "walker0":[["수고하세요!","voice_boss","star",3,"jump",WAVE],["택배 왔습니다","pop","box",3,"jelly",6]],
 "walker1":[["안녕하세요!","voice_alba","note",3,"jump",WAVE],["숙제 했다!","voice_alba","paper",6,"jelly",1]],
 "walker2":[["아이고, 고와라","voice_granny","heart",5,"jelly",LOVE],["귤 하나 먹어","voice_granny","orange",4,"jump",6]],
 "walker3":[["오늘 세일이래!","voice_granny","star",5,"jump",6],["파가 천 원!","voice_granny","leek",5,"jelly",2]],
 "walker4":[["으아아 늦었다","voice_alba","dust",9,"spin",2],["우당탕!","thud","bread",3,"spin",-15]],
 "walker5":[["허허, 산책 좋지","voice_owner","note",3,"jelly",WAVE],["콩이야 같이 가~","bark","heart",4,"jump",LOVE]],
 "walker6":[["하나 둘, 하나 둘!","voice_granny","dust",6,"jelly",6],["팔을 더 크게!","voice_granny","star",5,"jump",1]],
 "walker7":[["퇴근이다…","voice_boss","drop",4,"jelly",4],["앗, 넥타이!","slip","star",4,"spin",2]],
 "walker8":[["병아리 반이에요!","giggle","note",6,"jump",LOVE],["손 꼭 잡고~","giggle","heart",6,"jelly",1]],
 "walker9":[["정상이 코앞이야!","voice_owner","star",5,"jump",6],["오이 하나 먹어","voice_owner","leek",3,"jelly",7]],
 "walker10":[["태! 권!","voice_alba","spark",7,"jump",ROAR],["얍! 얍! 얍!","giggle","star",8,"shake",1]],
 "walker11":[["쉿, 방금 잠들었어","tap","zed",4,"",BLANK],["까꿍!","giggle","heart",6,"jelly",LOVE]],
 "walker12":[["후! 후! 하! 하!","voice_alba","drop",6,"jelly",4],["같이 뛸래요?","voice_alba","note",5,"jump",2]],
 "walker13":[["따르릉~ 지나갑니다","bell","note",5,"jelly",WAVE],["파 떨어진다!","slip","leek",6,"jump",-14]],
 "worker0":[["쓱싹쓱싹","sweep","leaf",7,"jelly",6],["낙엽이 끝이 없네~","voice_owner","leaf",12,"shake",4]],
 "worker1":[["조물조물, 꾹!","voice_boss","steam",5,"jelly",6],["하나 터졌다!","pop","star",6,"jump",-14]],
 "worker2":[["싱싱해요, 싱싱해!","voice_granny","star",6,"jelly",6],["앗, 떨어진다!","slip","orange",6,"jump",2]],
 "worker3":[["물 많이 먹어~","splash","drop",9,"jelly",LOVE],["활짝 폈네!","sparkle","petal",12,"jump",1]],
 "kiosk":[["만두 나왔어요~","voice_granny","steam",9,"jelly",LOVE],["떡볶이도 있어!","fire","fire",7,"jump",6]],
 "stools":[["앉으면 삐걱","slip","dust",4,"shake",11],["빙글빙글~","boing","star",6,"spin",DIZZY]],
 "rack":[["펄럭~ 세일!","whoosh","sock",7,"shake",6],["이거 나 어때?","shutter","star",6,"jelly",SMIRK]],
 "rocks":[["돌 틈에 꽃이!","sparkle","petal",7,"jelly",6]],"tent":[["장미 사세요~","voice_alba","petal",14,"shake",LOVE],["축제다!","applause","confetti",18,"jump",1]],
 "gymout":[["하나, 둘!","bell","drop",6,"shake",4],["팔이 안 올라가…","slip","drop",8,"shake",-MELT]],"roadsign":[["이쪽이 159길","tap","star",4,"shake",6]],
 "pass":[["삑!","gate","star",4,"shake",6],["잔액이 부족… 농담!","gate","star",5,"jump",2]],"booth":[["무엇을 도와드릴까요?","voice_alba","star",4,"jelly",WAVE],["우산 찾으러 왔어요?","voice_alba","note",4,"jelly",6]],
 "vend":[["덜컹! 음료수","coin","milk",3,"shake",6],["두 개 나왔다!","coin","milk",7,"jump",-16]],"metromap":[["여기가… 어디지?","page","star",4,"jelly",DIZZY],["다음 역은 먼 나라!","sparkle","star",7,"jelly",6]],
 "mbench":[["엉덩이가 따뜻해","slip","steam",4,"jelly",5]],"locker":[["누구 짐이지?","thud","sock",4,"shake",2],["양말이 나왔다!","pop","sock",8,"jump",-14]],
 "cycle":[["영차영차!","bell","drop",7,"shake",4],["다리가 안 보여!","whoosh","dust",9,"shake",-MELT]],"weights":[["끄으응…","belly","drop",7,"jelly",4],["번쩍! 들었다!","applause","star",10,"jump",ROAR]],
 "gymsign":[["지하철 타기 전에 하나, 둘!","applause","star",7,"shake",6]],
 "myhome":[["우리 집!","sparkle","heart",9,"jelly",LOVE],["벨 누르고 도망!","bell","star",6,"jump",SMIRK],["…누구세요?","tap","star",3,"shake",BLANK]],
 "gate":[["저쪽이 옆 동네!","tap","star",5,"jelly",6],["걸어서 여행 가자!","sparkle","heart",6,"shake",1]],
 "rosearch":[["반짝반짝 장미길","sparkle","petal",16,"jelly",LOVE],["꽃비다!","sparkle","petal",26,"shake",6]],
 "rosearch2":[["하트 앞에서 찰칵!","shutter","heart",10,"jelly",LOVE],["꽃비다!","sparkle","petal",26,"shake",6]],
 "tunnel_b":[["장미 향기~","sparkle","petal",10,"shake",LOVE]],
 "tunnel_f":[["우수수, 꽃잎!","sparkle","petal",18,"jelly",LOVE],["벌도 꽃구경 중","gasp","bee",5,"shake",-14]],
 "rosebed":[["활짝!","sparkle","petal",12,"jelly",LOVE],["앗, 가시!","zap","star",5,"shake",2]],
 "canola":[["유채꽃 간질간질","page","petal",9,"jelly",1]],
 "duck0":[["꽥!","chirp","drop",6,"jump",1],["꽥꽥!!","chirp","feather",7,"spin",-14]],
 "duck1":[["꽥?","chirp","drop",6,"jump",BLANK],["엄마 저기 있다!","chirp","heart",5,"jelly",LOVE]],
 "heron":[["…","tap","drop",2,"",BLANK],["물고기 잡았다!","splash","drop",12,"jump",2]],
 "parasol":[["꿀배 한 입 해요!","voice_granny","star",6,"jelly",6],["데굴데굴…","slip","orange",7,"shake",2]],
 "wallpaint":[["벽에도 장미가 피었네","sparkle","petal",7,"jelly",6]],
 "car6":[["초록 버스 왔어요~","bus","dust",7,"jelly",WAVE],["뒷문이요!!","honk","drop",6,"jump",-14]],
 "car0":[["빈 차!","honk","note",3,"jelly",WAVE],["부릉부릉","car","dust",7,"jelly",6]],
 "car1":[["빵빵!","honk","star",3,"jump",2]],"car2":[["덜컹!","thud","box",4,"jump",2],["배추 떨어진다!","thud","leek",6,"jump",-14]],
 "car3":[["출발합니다~","bus","dust",7,"jelly",WAVE],["안녕! 안녕!","giggle","heart",6,"jump",LOVE]],"car4":[["부웅!","car","dust",9,"jelly",2]],
 "car5":[["와아아아!","giggle","note",8,"jump",1],["노래하자~","giggle","heart",8,"jelly",DANCE]],
 "bird":[["구구?","chirp","feather",4,"jump",-1],["푸드덕!","whoosh","feather",10,"jump",-2]],
 "cart":[["붕어빵 왔어요~","voice_granny","fish",5,"jelly",6],["치이익~","fire","steam",9,"jelly",LOVE],["하나 더 줄게!","voice_granny","fish",12,"jump",-16]],
 "station":[["띵동댕~","arrive","note",5,"jelly",6],["바람이 휘잉!","train","paper",12,"shake",-14],["안전문 열립니다","arrive","star",6,"jelly",1]],
 "pole":[["찌릿!!","zap","spark",12,"shake",-38],["참새 다섯 마리","chirp","feather",8,"shake",6]],
 "post":[["찌리릿","zap","spark",9,"shake",-38]],
 "lamp":[["깜빡, 깜빡","tap","spark",6,"shake",6],["나방 친구들","pop","petal",7,"shake",LOVE]],
 "sign":[["뱅그르르","whoosh","star",4,"spin",DIZZY]],
 "stairs":[["언제 올라가지…","slip","drop",5,"jelly",-MELT],["가위 바위 보!","pop","star",7,"jelly",1]],
 "hedge":[["바스락","page","leaf",9,"jelly",-1],["고양이였다!","meow","leaf",7,"jump",2]],
 "rail":[["댕~","bell","note",3,"shake",6]],"signal":[["초록불!","signal","star",5,"jelly",WAVE],["빨간불, 얼음!","signal","star",3,"shake",BLANK]],
 "bollard":[["뾰로롱","pop","star",3,"jelly",6]],"bike":[["따르릉!","bell","note",5,"shake",1],["와장창!","thud","star",6,"spin",-15]],
 "stall":[["뜨끈~한 어묵","slurp","steam",9,"jelly",LOVE],["국물 더 줘요!","slurp","steam",12,"jump",6]],
 "trash":[["윽, 냄새…","gasp","fly",6,"jelly",15],["생쥐다!","boing","dust",7,"jump",-14]],
 "bed":[["활짝!","sparkle","petal",14,"jelly",LOVE],["벌써 봄인가?","sparkle","petal",20,"jelly",6]],
 "shelter":[["곧 버스 와요!","bus","star",5,"jelly",6],["버스다, 버스!","giggle","note",6,"jump",1]],
 "bench":[["삐그덕","slip","dust",4,"jelly",5],["잠깐 쉴까…","voice_owner","zed",4,"jelly",11]],
 "stone":[["…","tap","dust",2,"",BLANK],["…안녕?","tap","dust",2,"",BLANK],["안녕!!","giggle","star",12,"jump",-14]],
 "pampas":[["간질간질","page","fluff",12,"shake",1],["에취이!","boing","fluff",22,"shake",-17]],
 "det0":[["여보세요?","bell","note",4,"shake",WAVE],["잘못 거셨어요","tap","drop",3,"shake",BLANK]],
 "det1":[["편지 왔다!","page","paper",6,"jelly",6],["연애편지…?!","sparkle","heart",10,"jump",LOVE]],
 "det2":[["다음 정류장은~","bus","note",3,"shake",6]],"det3":[["뿅!","pop","star",3,"jump",1],["뿅뿅뿅!","boing","star",7,"jump",1]],
 "det5":[["누구세요?","tap","star",3,"jelly",SMIRK],["나 좀 멋진데","sparkle","star",9,"jelly",SMIRK]],"det23":[["이쪽인가?","tap","star",3,"spin",DIZZY]],
 "hero":[["간지러워~","giggle","heart",4,"",1],["그만 그만!","giggle","star",6,"",16],["야아아아!!","roar","spark",9,"",-ROAR],["흐물…","slip","drop",5,"",-MELT],["화났어요","tap","dust",3,"",SULK]],
 "buddy":[["왜 불렀어?","voice_bunny","star",3,"",0],["좋아해!","sparkle","heart",9,"",LOVE],["찌르지 마~","giggle","star",5,"",1]],
 "road":[["퐁!","pop","dust",5,"",-1]],"soil":[["뾰롱, 꽃이다","sparkle","petal",8,"",-1]],"puddle":[["찰박!","splash","drop",10,"",-1]]}
# 가게 번호마다 [글자, 소리, 조각] 두 줄씩
const SHOP={0:["뽀글뽀글","pop","bubble","옷이 쏙 줄었어!","slip","sock"],1:["쌍화차 한 잔?","slurp","steam","음악 틀어 줄게","giggle","note"],2:["떡볶이 나왔어요","slurp","steam","매워 매워!","fire","fire"],
 3:["아프지 마요","sparkle","heart","쓴 약은 싫어!","gasp","star"],4:["귤 떨어진다!","pop","orange","데굴데굴","slip","orange"],5:["하나, 둘, 찰칵!","shutter","flash","눈 감았잖아!","shutter","flash"],
 6:["싹둑싹둑","snip","hair","빡빡 깎아 줄까?","snip","hair"],7:["시끄러워!!","roar","spark","조용히 좀 해요~","roar","sock"],8:["쉿, 책 읽는 중","page","paper","와르르…","thud","book"],
 9:["어서 오세요~","bell","star","딸랑딸랑","bell","note"],10:["좋은 집 있어요","voice_boss","star","바퀴도 있어요","gasp","fly"],11:["스티커 팡팡","sparkle","star","색종이 비다!","tada","confetti"],
 12:["뜨끈~하다","slurp","steam","바나나우유 최고","slurp","milk"],13:["갓 구운 빵!","sparkle","bread","소금빵 품절!","gasp","bread"],14:["영화 시작해요","tada","confetti","팝콘 폭발!","crunch","corn"],
 15:["누구 창문이야?","giggle","sock","이불 털기~","whoosh","fluff"],16:["딩동댕동~","bell","note","와아 끝났다!","giggle","paper"],17:["창문이 반짝","sparkle","spark","저녁 먹자!","voice_granny","steam"],
 18:["백반 하나요!","voice_boss","steam","밥 한 그릇 더!","slurp","rice"],19:["빨래 걷어라~","voice_granny","sock","누구 양말이야?","giggle","sock"],20:["회의 끝!","bell","paper","퇴근이다아!!","giggle","confetti"],
 21:["배가 주렁주렁","sparkle","star","얼굴만 하지?","voice_granny","star"],22:["만두 나왔어요!","slurp","steam","뚜껑 열린다!","whoosh","steam"],23:["한 획, 두 획…","page","paper","먹물 튀었다!","splash","drop"],24:["한 다발 줄까?","sparkle","petal","온통 장미!","sparkle","petal"],25:["따르릉~","bell","note","바퀴 굴러간다!","slip","star"],
 26:["위잉, 승강기","arrive","star","창문 닦는 중~","slip","bubble"],27:["보글보글보글","slurp","steam","밥 비벼 먹자!","slurp","rice"],28:["도레미파솔~","giggle","note","태권!","roar","spark"],29:["빨래 걷어라~","voice_granny","sock","저녁 먹자!","voice_granny","steam"],30:["이불 털기~","whoosh","fluff","누구 양말이야?","giggle","sock"],31:["침 한 대 맞을까?","voice_owner","star","따끔!!","zap","spark"],32:["아~ 해 보세요","voice_alba","star","주사 싫어!","gasp","drop"],33:["새 옷 들어왔어요","voice_alba","sock","단추가 뿅!","pop","star"],34:["없는 게 없어요","voice_boss","box","와르르!","thud","box"]}
const COLORS={"heart":"ee5f78","star":"ffd257","spark":"ffe27a","drop":"9fd3ea","dust":"d9cbb4","steam":"fffaf0","note":"6f5a9a","petal":"f6a9bd","leaf":"e8925a","fluff":"f6ead2"}

# 마을이 바뀌면 옛 물건에 걸린 일을 모두 잊는다.
func forget():
	for list in [springs,pokes,bits,words,later]: list.clear()
	skit=-1
	cloud_on=false
	for a in actors: a.visible=false

func follow_here():
	trail.clear()
	buddy.position=game.state.pos+Vector2(-60*game.face,2)

func shine(): return dance>0 or joy>=99.9

func setup(host):
	game=host
	rng.randomize()
	for i in 6:
		var a=game.add_item("actor",0,0,[12,false])
		a.visible=false
		actors.append(a)
	buddy=game.add_item("hero",game.HOME.x-70,game.HOME.y,[1,0,1,false,false])
	bloom=game.add_item("bloom",0,0)
	bloom.z_index=-3

func say(s,p,size=24,col="fff6dc",life=1.3,talk=false):
	words.append({"s":s,"p":p,"age":0.,"size":size,"col":col,"life":life+(.35 if talk else 0.),"talk":talk})
	if words.size()>9: words.pop_front()

func after(secs,what): later.append([t+secs,what])

func throw(kind,p,n,up=1.0):
	for i in n:
		var a=rng.randf_range(-PI*.95,-PI*.05)
		var v=Vector2(cos(a)*rng.randf_range(40,130),sin(a)*rng.randf_range(90,210)*up)
		var b={"k":kind,"p":p+Vector2(rng.randf_range(-26,26),rng.randf_range(-12,8)),"v":v,"g":340.,"life":rng.randf_range(1.,1.9),"age":0.,"r":rng.randf()*TAU,"n":rng.randi()%6,"floor":p.y+rng.randf_range(20,64)}
		if kind in ["heart","steam","bubble","note","zed","fluff"]:
			b.v=Vector2(v.x*.4,-rng.randf_range(26,74))
			b.g=-6.
		elif kind in ["leaf","petal","feather","paper","confetti"]: b.g=95.
		elif kind in ["bee","fly"]: b.g=0.
		if kind in ["leaf","petal","feather","paper","confetti","fluff"]: b.life+=1.2
		bits.append(b)
	while bits.size()>230: bits.pop_front()

func spring(o,kind,amp=1.0):
	if kind=="": return
	if not springs.has(o): springs[o]={"home":o.position}
	springs[o].kind=kind
	springs[o].at=t
	springs[o].amp=amp

# 몸 개그: 늘어나기 long, 납작 flat, 출렁 jelly
func body(kind):
	body_kind=kind
	body_at=t

func squash():
	var a=t-body_at
	match body_kind:
		"long":
			if a<1.3: return Vector2(1,1)+Vector2(-.24,.42)*exp(-3.*a)*(1.+.5*sin(a*26))
		"flat":
			if a<.9: return Vector2(1.45,.24)
			if a<1.9: return Vector2(1,1)+Vector2(-.22,.34)*exp(-4.5*(a-.9))*cos((a-.9)*18)
		"jelly":
			if a<1.: return Vector2(1,1)+Vector2(.17,-.17)*exp(-4.*a)*cos(a*20)
	return Vector2.ONE

# 멈칫(점눈) 뒤에 얼굴이 확 무너진다. 화면 위에 얼굴 컷도 함께 뜬다.
func take(pose,secs,word=""):
	game.feel(BLANK,.5)
	var face={14:8,15:9,16:10,17:11,DIZZY:12,LOVE:13,SMIRK:15,ROAR:16,MELT:5,38:8}.get(pose,8)
	game.stage.slam(face)
	after(.5,func(): game.kick=1.)
	after(.5,func():
		game.feel(pose,secs)
		body("long" if pose in [14,16,ROAR,38] else ("flat" if pose==15 else "jelly"))
		if word!="": game.burst(word,.9))

func cheer(n):
	if dance>0: return
	joy=minf(100.,joy+n)
	if joy>=100.: party()

func party():
	game.nest.gain("disco")
	dance=17.
	beat_at=t
	skit=-1
	cloud_on=false
	for a in actors: a.visible=false
	game.audio.celebrate()
	game.burst("온 동네 춤!",1.8)
	for i in 6:
		var a=actors[i]
		a.data=[[12,false],[10,false],[15,false],[18,false],[11,false],[19,false]][i]
		a.visible=true
	stage_at=game.state.pos

func key_of(o):
	match o.kind:
		"walker","car": return o.kind+str(o.data[0])
		"npc","worker": return o.kind+str(o.data[0])
		"thing": return str(o.data[0])
		"detail": return "det"+str(o.data[0])
		"shop": return "shop"
		"hero": return "hero" if o==game.hero else "buddy"
	return o.kind

func box_of(o):
	match o.kind:
		"shop": return Vector2(118,game.Town.FACADES[o.data[1]][3])
		"thing":
			if o.data[0]=="pass": return Vector2(18,66)
			var r=Cells.AT[o.data[0]]
			return Vector2(maxf(16,r[2]*.5/FINE),maxf(34,r[3]/FINE))
		"detail": return Vector2(maxf(22,o.data[1]*.4),o.data[1])
		"actor": return Vector2(28,86)
		"toby": return Vector2(30,54)
	return {"tree":Vector2(84,205),"station":Vector2(92,146),"cart":Vector2(96,156),"pole":Vector2(13,205),"myhome":Vector2(118,357),"gate":Vector2(96,156),"sign":Vector2(52,96),"ladies":Vector2(52,86),"keeper":Vector2(27,86),"cat":Vector2(28,42),"post":Vector2(16,226),"npc":Vector2(36,86),"worker":Vector2(36,90),"stairs":Vector2(80,300),"lamp":Vector2(13,106),"walker":Vector2(30,86),"car":Vector2(66,64),"bird":Vector2(20,30),"hero":Vector2(30,90)}.get(o.kind,Vector2.ZERO)

# 화면에서 누른 곳(동네 좌표)에 가장 앞에 있는 것을 건드린다.
func poke(p):
	var best=null
	for o in game.obstacles+things+game.folks+game.traffic+game.birds+[game.hero,buddy,game.toby.item]:
		if not o.visible or o.modulate.a<.6: continue
		var b=box_of(o)
		var d=p-o.position
		if absf(d.x)>b.x+5 or d.y>8 or d.y< -b.y-4: continue
		if best==null or o.position.y>best.position.y or (o.kind=="hero" and best.kind!="hero") or o.kind=="toby": best=o
	if best!=null and best.kind=="toby":
		game.toby.poke()
		return "toby"
	if best==null:
		var key="soil" if game.on_soil(p) else "road"
		if key=="road" and game.weather.moisture>.4: key="puddle"
		respond(key,null,p)
		return key
	respond(key_of(best),best,p)
	return key_of(best)

func respond(key,o,p,soft=false):
	var id=o if o!=null else key
	var n=pokes.get(id,0)
	pokes[id]=n+1
	var r
	if key=="shop":
		var s=SHOP[o.data[1]]
		var i=(n%2)*3
		r=[s[i],s[i+1],s[i+2],9+4*(n%2),"jelly",[6,1][n%2]]
	else:
		var list=REACT.get(key,REACT.road)
		r=list[n%list.size()]
	game.audio.hit(r[1],-11 if soft else -2,rng.randf_range(.9,1.12),p)
	if not soft: game.nest.found(key,o)
	var at=p
	if o!=null: at=Vector2(clampf(p.x,o.position.x-50,o.position.x+50),minf(p.y,o.position.y-24))
	throw(r[2],at,r[3])
	if r[2]=="flash" and not soft: game.stage.flash=.5
	# 사람이 하는 말은 말풍선, 물건 소리는 만화 글자
	var human=o!=null and (o.kind in ["walker","keeper","ladies","npc","hero","worker"] or key in ["cart","kiosk","booth","car3","car5","car6"])
	say(r[0],Vector2(o.position.x,o.position.y-box_of(o).y-16) if human else Vector2(at.x,at.y-34),18 if human else 25,"fff6dc",1.3,human)
	if o!=null:
		match r[4]:
			"wake","grin","belly","startle":
				o.act=r[4]
				o.act_until=t+(2.6 if r[4]!="startle" else 1.2)
				o.queue_redraw()
				spring(o,"jump" if r[4] in ["wake","startle"] else "jelly")
			_: if o.kind!="hero": spring(o,r[4])
	var near_hero=o==null or o.position.distance_to(game.state.pos)<340
	if soft: return
	if o==buddy:
		buddy.mood=int(r[5])
		buddy_until=t+1.6
	elif near_hero and int(r[5])!=-1 and game.mode=="walk":
		# 음수는 멈칫했다가 크게 터지는 표정
		if r[5]<0: take(-int(r[5]),1.7)
		else:
			game.feel(int(r[5]),1.5)
			body("jelly")
	cheer(2.4 if n==0 else .35)

var buddy_until=0.0

func update(dt):
	t=game.t
	var on=game.mode!="select"
	visible=on
	bloom.visible=on and not game.indoor
	buddy.visible=on
	glow=lerpf(glow,joy/100.,1.-exp(-dt*1.5))
	for q in later.duplicate():
		if t>=q[0]:
			later.erase(q)
			if on: q[1].call()
	for b in bits:
		b.age+=dt
		b.v.y+=b.g*dt
		if b.k in ["bee","fly"]: b.v=Vector2(sin(t*9+b.n*2)*90,cos(t*11+b.n*3)*70)
		if b.k in ["leaf","petal","feather","paper","confetti","fluff"]: b.v=Vector2(b.v.x*(1.-dt)+sin(t*3+b.n)*dt*70,minf(b.v.y,58))
		b.p+=b.v*dt
		if b.g>0 and b.p.y>b.floor:
			b.p.y=b.floor
			b.v=Vector2(b.v.x*(.96 if b.k in ["orange","acorn"] else .55),-b.v.y*.42 if b.v.y>50 else 0.)
	bits=bits.filter(func(b): return b.age<b.life)
	for w in words: w.age+=dt
	words=words.filter(func(w): return w.age<w.life)
	if on:
		walk_together(dt)
		play_around(dt)
		greet()
		run_skit(dt)
		run_dance(dt)
	bounce()
	game.hero.sq=squash()
	var full=int(glow*30)
	if bloom.powder!=full or bloom.season!=game.weather.season:
		bloom.powder=full
		bloom.season=game.weather.season
		bloom.queue_redraw()
	queue_redraw()

func bounce():
	for o in springs.keys():
		var s=springs[o]
		var a=t-s.at
		var moving=o.kind in ["walker","car","bird","hero","actor"]
		var base=Vector2(signf(o.scale.x) if moving else 1.,1.)
		if moving and o.kind in ["walker","car"]: base=Vector2(1 if o.scale.x>0 else -1,1)
		if a>1.25:
			o.scale=base
			o.rotation=0
			if not moving and o.kind!="pole": o.position=s.home
			springs.erase(o)
			continue
		var e=exp(-4.2*a)*s.amp
		match s.kind:
			"jelly": o.scale=base*(Vector2.ONE+Vector2(.13,-.13)*e*cos(a*21))
			"shake": o.rotation=e*sin(a*34)*.075
			"spin":
				o.rotation=TAU*minf(1.,1.-pow(1.-minf(1.,a/.75),3.))
				o.position.y=(o.position.y if moving else s.home.y)-sin(PI*minf(1.,a/.75))*46
			"jump":
				o.scale=base*(Vector2.ONE+Vector2(-.12,.16)*e*cos(a*20))
				o.position.y=(o.position.y if moving else s.home.y)-absf(sin(minf(a,.9)/.45*PI))*30*maxf(0.,1.-a/.9)

# ------------------------------------------------ 둘이 함께
func walk_together(dt):
	var p=game.state.pos
	if trail.is_empty() or trail[-1].distance_to(p)>5: trail.append(p)
	if trail.size()>60: trail.pop_front()
	if game.climb.kind!="" or game.trip.busy():
		# 계단과 차에서는 정해진 자리를 따른다.
		if game.climb.kind!="" and not game.trip.busy(): game.climb.follow(buddy,dt)
		buddy.data[0]=1-game.state.hero
		buddy.data[4]=false
		buddy.idle=0.
		buddy.t=t
		buddy.dash=false
		buddy.umbrella=game.hero.umbrella
		buddy.cold=game.hero.cold
		buddy.mood=-1
		buddy.mirror=false
		buddy.gaze=-1
		buddy.queue_redraw()
		return
	buddy.lift=move_toward(buddy.lift,0.,dt*190.)
	buddy.tiny=move_toward(buddy.tiny,1.,dt)
	buddy.crop=999.
	buddy.dim=move_toward(buddy.dim,0.,dt*3.)
	var goal=trail[maxi(0,trail.size()-13)]
	var idle=game.quiet>1.6
	# 서 있을 때는 겹치지 않게 옆에 나란히 선다.
	if game.moving==0: goal=p+Vector2(60*beside,2)
	else: beside=-1 if buddy.position.x<=p.x else 1
	if buddy.position.distance_to(p)>420: buddy.position=p+Vector2(-50,0)
	var d=goal-buddy.position
	var go=d.length()>(5 if game.moving==0 else 24)
	if go:
		var s=d.normalized()*minf(d.length(),dt*(236 if d.length()>90 else 178)*game.pace)
		if not buddy.data[1]: buddy.start_at=t
		if absf(d.x)>3. and buddy.data[2]!=signf(d.x): buddy.turn_at=t
		buddy.position+=s
		buddy.footstep(s,1-game.state.hero)
		buddy.stride+=dt*11*lerpf(1.,game.pace,.6)
		buddy.dash=game.hero.dash and absf(d.x)>absf(d.y)
		buddy.angle_walk=int(sign(d.y)) if minf(absf(d.x),absf(d.y))>d.length()*.32 else 0
		buddy.side=absf(d.x)>absf(d.y)*.8
		if absf(d.x)>3: buddy.data[2]=signf(d.x)
		buddy.data[3]=d.y< -4 and not buddy.side
	else:
		if buddy.data[1]: buddy.stopped_at=t
		buddy.dash=false
	if not go and (idle or game.mode=="talk"):
		buddy.side=false
		buddy.data[3]=false
	buddy.data[0]=1-game.state.hero
	buddy.data[1]=1 if go else 0
	buddy.data[4]=game.eat_until>t
	buddy.idle=game.quiet*.8+3
	buddy.t=t
	buddy.cold=game.hero.cold
	buddy.umbrella=game.hero.umbrella
	buddy.sq=Vector2.ONE
	if t>buddy_until: buddy.mood=-1
	# 주인공이 크게 놀라면 짝꿍은 한 박자 늦게 반응한다.
	if game.hero.mood in [14,17,20,21,ROAR,BURNT,BLUSH] and buddy.mood<0 and not go:
		buddy.mood=[SMIRK,16,2,BLANK][int(t)%4]
		buddy_until=t+1.4
	if game.quiet>five_at and skit<0 and game.mode=="walk" and dance<=0:
		five_at=game.quiet+15
		buddy.position=p+Vector2(58*beside,2)
		game.feel(FIVE,1.2)
		game.hero.mirror=beside<0
		buddy.mirror=beside>0
		buddy.mood=FIVE
		buddy_until=t+1.2
		after(.3,func():
			game.audio.hit("clap")
			throw("star",p+Vector2(29*beside,-46),6)
			say("짝!",p+Vector2(29*beside,-86),30,"ffe08a")
			cheer(1.5))
	if game.quiet<=0: five_at=3.4
	if game.react!=FIVE or game.react_until<t:
		game.hero.mirror=false
		buddy.mirror=false
	buddy.queue_redraw()

func greet():
	if game.mode!="walk" or dance>0: return
	for f in game.folks:
		var d=f.position-game.state.pos
		if absf(d.x)>74 or absf(d.y)>46 or f.data[0] in [4,12,13]: continue
		if t<greeted.get(f,-1.): continue
		greeted[f]=t+26
		f.bow=t
		say(["안녕하세요!","안녕~","아이고, 산책해?","좋은 날이네!","","허허, 안녕","같이 걸어요!","아, 네… 안녕…","안녕하세요오!","어이, 반갑네!","안녕하십니까!","안녕, 쉿!"][f.data[0]],f.position+Vector2(0,-104),18,"fff6dc",1.3,true)
		if game.moving==0 and game.react_until<t: game.feel(WAVE+int(t*4)%2,1.)
		cheer(1.2)
	for f in game.folks:
		var a=t-f.bow
		f.rotation=.34*sin(PI*a/.9)*signf(f.scale.x) if a<.9 else 0.
	if game.mode=="walk" and game.react_until>t and game.react in [WAVE,WAVE+1]: game.react=WAVE+int(t*5)%2

# 먹을 걸 들고 있으면 비둘기가 줄지어 따라온다.
func parade(i):
	if game.eat_until<t or game.mode!="walk" or trail.size()<20 or i>3: return null
	return trail[maxi(0,trail.size()-22-i*7)]+Vector2(0,6)

func step(kind):
	step_n+=1
	if kind=="wet":
		throw("drop",game.state.pos,3,.45)
		if step_n%9==0:
			say("찰박!",game.state.pos+Vector2(34,-26),24,"cfe9f5")
			game.audio.hit("splash",-4)
	elif kind=="soil" and step_n%6==0: throw("leaf",game.state.pos,2,.4)

# ------------------------------------------------ 정해진 순서 없이 저절로 노는 동네
var play_at=5.0
var mug_at=6.0
const MUGS=[1,2,3,4,5,6,14,16,17,18,MELT,LOVE,DIZZY,BLANK,SMIRK,ROAR,WAVE,SULK,BLUSH,DANCE,DANCE+1,DANCE+2,DANCE+3]
const ANSWERS=[1,2,4,16,17,BLUSH,BLANK,SMIRK,LOVE,SULK,DANCE+1]
func play_around(_dt):
	if game.mode!="walk" or dance>0 or skit>=0: return
	var calm=game.quiet>2.
	# 화면 안의 아무 이웃이나 물건이 아무 때나 장난을 친다.
	if t>play_at:
		play_at=t+(rng.randf_range(.7,2.4) if calm else rng.randf_range(3.5,7.))
		var near_by=[]
		for o in game.obstacles+things+game.folks+game.traffic+game.birds:
			var d=o.position-game.camera
			if o.visible and absf(d.x)<game.screen.x/game.world_scale*.46 and d.y> -game.screen.y/game.world_scale*.5 and d.y<game.screen.y/game.world_scale*.34 and not springs.has(o): near_by.append(o)
		if near_by.size()>0:
			var o=near_by[rng.randi()%near_by.size()]
			respond(key_of(o),o,o.position+Vector2(rng.randf_range(-12,12),-minf(box_of(o).y*.55,150)),true)
	# 주인공과 짝꿍의 얼굴 놀이: 표정도 몸짓도 순서도 매번 다르다.
	if calm and t>mug_at and t>game.react_until:
		mug_at=t+rng.randf_range(1.8,4.6)
		var face=MUGS[rng.randi()%MUGS.size()]
		if rng.randf()<.2 and face in [14,16,17,DIZZY,LOVE,SMIRK,ROAR]: take(face,rng.randf_range(1.2,2.))
		else:
			game.feel(face,rng.randf_range(1.1,2.2))
			body(["jelly","jelly","long","flat"][rng.randi()%4] if face!=MELT else "jelly")
			game.audio.hit(["pop","boing","slip","giggle","tap"][rng.randi()%5],-12,rng.randf_range(.85,1.25))
		if rng.randf()<.7:
			after(rng.randf_range(.3,.9),func():
				buddy.mood=ANSWERS[rng.randi()%ANSWERS.size()]
				buddy_until=t+rng.randf_range(.9,1.8)
				if rng.randf()<.5: throw(["heart","star","note","drop","petal"][rng.randi()%5],buddy.position+Vector2(0,-60),4))

# ------------------------------------------------ 저절로 벌어지는 콩트
func at(x): return skit_prev<x and skit_t>=x
func put(i,x,y,face=0,fps=11,rot=0.0,sq=Vector2.ONE):
	var a=actors[i]
	a.visible=true
	var next=stage_at+Vector2(x,y)
	if face==0: face=signf(next.x-a.position.x) if absf(next.x-a.position.x)>.05 else signf(a.scale.x)
	a.position=next
	if fps==0 and sq==Vector2.ONE and rot==0.: sq=Vector2(1.-.025*sin(t*7+i),1.+.035*sin(t*7+i))
	a.scale=Vector2(face,1)*sq
	a.rotation=rot
	a.t=t
	a.data[1]=fps>0
	a.queue_redraw()
func cast(i,row,kind="folk"): 
	# 같은 장면도 볼 때마다 다른 이웃이 나온다.
	if kind=="folk" and row in [10,11,12,15,16]: row=[10,11,12,15,16][rng.randi()%5]
	actors[i].data=[row,true,kind]
	actors[i].visible=true
func head(i,up=104): return actors[i].position+Vector2(0,-up)
func span(a,b,from,to): return lerpf(from,to,clampf((skit_t-a)/(b-a),0.,1.))
func watching(): return game.quiet>.4 and game.mode=="walk"
func hero_does(pose,secs,word="",big=false):
	if not watching(): return
	if big: take(pose,secs,word)
	else:
		game.feel(pose,secs)
		body("jelly")

func start_skit(n):
	skit=n
	skit_t=-.01
	skit_prev=-.01
	stage_at=game.state.pos+Vector2(0,30)
	# 북쪽 보도에서는 찻길로 내려가지 않게 무대를 올린다.
	if stage_at.y> -152 and game.state.pos.y< -112: stage_at.y=-152
	for a in actors:
		a.visible=false
		a.rotation=0.

func end_skit():
	skit=-1
	cloud_on=false
	skit_rest=rng.randf_range(25.,45.)
	for a in actors: a.visible=false
	cheer(6)

func run_skit(dt):
	if dance>0: return
	if skit<0:
		skit_rest=maxf(0.,skit_rest-dt)
		if game.mode!="walk" or game.indoor or game.quiet<16. or skit_rest>0: return
		if bag.is_empty():
			bag=range(SKITS)
			for i in range(SKITS-1,0,-1):
				var j=rng.randi()%(i+1)
				var keep=bag[i]
				bag[i]=bag[j]
				bag[j]=keep
		start_skit(bag.pop_back())
		return
	if game.mode=="talk" or game.state.pos.distance_to(stage_at)>760:
		end_skit()
		return
	skit_prev=skit_t
	skit_t+=dt
	match skit:
		0: play_thief()
		1: play_cloud()
		2: play_oranges()
		3: play_bus()
		4: play_sneeze()
		5: play_cats()
		6: play_belly()
		7: play_music()

# 1 붕어빵 도둑
func play_thief():
	if at(0.):
		cast(0,19,"fish")
		cast(1,18)
		cast(2,16)
	put(0,span(0,3.1,-430,440),26 if skit_t<4 else 26,1,16)
	if skit_t<2.75: put(1,span(.7,2.75,-450,90),18,1,17)
	if skit_t<2.75: put(2,span(1.4,2.75,470,128),18,-1,17)
	if at(.3): game.audio.hit("bark")
	if at(1.1):
		say("내 붕어빵!!",head(1),28,"ffb27a")
		hero_does(2,1.4)
	if at(2.75):
		game.audio.hit("thud")
		say("쾅!!",stage_at+Vector2(110,-120),46,"ff8f7d")
		throw("star",stage_at+Vector2(110,-60),14)
		throw("bread",stage_at+Vector2(120,-70),1,1.6)
		game.stage.flash=.18
		hero_does(16,2.2,"",true)
	if skit_t>=2.75 and skit_t<6.4:
		var k=clampf((skit_t-2.75)/.6,0,1)
		put(1,90-70*k,18-sin(PI*k)*60,1,0,-PI*.5*k)
		put(2,128+70*k,18-sin(PI*k)*60,-1,0,PI*.5*k)
		if at(3.6): say("어질어질…",head(1,60),20)
	if at(4.2): actors[0].data[2]="dog"
	if skit_t>4.2: put(0,span(4.2,5.2,440,60),30,-1 if skit_t<5.3 else 1,14 if skit_t<5.2 else 4)
	if at(5.4):
		say("할짝",head(0,60),22,"cfe9f5")
		game.audio.hit("slurp")
		throw("heart",stage_at+Vector2(40,-30),5)
		hero_does(LOVE,1.6)
	if skit_t>6.4:
		put(1,span(6.6,9.,20,-470),18,0 if skit_t>6.7 else 1)
		put(2,span(6.5,8.3,198,-480),18,-1,18)
		put(0,span(6.7,9.,60,-440),30,-1,14)
	if at(6.8): say("콩이야, 반만 줘~",head(1),22)
	if skit_t>9.: end_skit()

# 2 나한테만 비
func play_cloud():
	if at(0.): cast(0,15)
	var x=span(0,2.4,-430,-40)
	if skit_t>3.4: x=-40+[0,90,-80,60][mini(3,int((skit_t-3.4)/.6))]*minf(1.,fposmod(skit_t-3.4,.6)*4)
	if skit_t>5.8: x=span(5.8,7.2,-40,520)
	put(0,x,24,0 if skit_t<2.4 or skit_t>3.3 else 1,20 if skit_t>3.3 else (11 if skit_t<2.4 else 0))
	cloud_on=skit_t>1.2 and skit_t<10.4
	cloud=stage_at+Vector2(x+(1 if skit_t<5.8 else 0)*8,-190) if skit_t<6.1 else stage_at+Vector2(span(6.4,7.4,120,0),-196)
	if cloud_on and rng.randf()<.7: bits.append({"k":"rain","p":cloud+Vector2(rng.randf_range(-38,38),10),"v":Vector2(0,460),"g":10.,"life":.4,"age":0.,"r":0.,"n":0,"floor":9999.})
	if at(1.3): game.audio.hit("splash",-6)
	if at(2.6): say("…?",head(0),30)
	if at(3.4): say("왜 나만?!",head(0),28,"9fd3ea")
	if at(3.5): hero_does(16,2.)
	if at(5.6):
		game.audio.hit("thud")
		game.stage.flash=.3
		say("우르릉 쾅!",cloud+Vector2(0,-30),36,"ffe27a")
		spring(actors[0],"jump",1.6)
	if at(7.4) and watching(): say("…",game.state.pos+Vector2(0,-120),34)
	if at(7.5): hero_does(17,2.6,"",true)
	if at(8.4): game.audio.hit("cry",-4)
	if skit_t>10.6:
		cloud_on=false
		end_skit()

# 3 터진 장바구니
func play_oranges():
	if at(0.):
		cast(0,12)
		cast(1,16)
	put(0,span(0,2.6,-430,-110),22,1,11 if skit_t<2.6 else 0)
	if at(2.8):
		say("투두둑!",head(0),32,"ffb27a")
		game.audio.hit("slip")
		throw("orange",stage_at+Vector2(-80,-20),14,.9)
		hero_does(2,1.2)
	if at(3.4): say("아이고, 내 귤!",head(0),22)
	if skit_t>2.8 and skit_t<4.4: put(1,span(2.8,4.4,470,40),30,-1,19)
	if at(4.4):
		say("미끄덩~",stage_at+Vector2(20,-130),34,"ffe08a")
		game.audio.hit("fall")
		hero_does(14,1.5,"",true)
	if skit_t>=4.4 and skit_t<6.:
		var k=(skit_t-4.4)/1.6
		put(1,40-150*k,30-sin(PI*k)*210,-1,0,-TAU*2*k)
	if at(6.):
		game.audio.hit("thud")
		throw("dust",stage_at+Vector2(-110,24),12)
		say("철퍼덕",stage_at+Vector2(-110,-60),32)
	if skit_t>=6. and skit_t<7.4: put(1,-110,30,-1,0,0.,Vector2(1.5,.25))
	if skit_t>=7.4:
		put(1,span(7.6,9.4,-110,-520),30,-1,18,0.,Vector2.ONE+Vector2(-.2,.3)*exp(-5*(skit_t-7.4))*cos((skit_t-7.4)*18))
		put(0,span(7.8,10.2,-110,-470),22,-1)
	if at(7.7): say("고마워요~",head(0),22)
	if skit_t>10.: end_skit()

# 4 눈앞에서 떠난 버스
func play_bus():
	if at(0.):
		cast(0,3,"bus")
		cast(1,10)
	var bus=span(0,1.7,-560,60) if skit_t<3.6 else 60+pow(maxf(0.,skit_t-3.6),2.)*330
	put(0,bus,44,1,6,0.,Vector2.ONE+Vector2(.05,-.06)*exp(-3*absf(skit_t-1.7))*cos(skit_t*22))
	if at(1.7): game.audio.hit("bus")
	if skit_t<3.8: put(1,span(1.9,3.8,-460,-60),24,1,20)
	if at(2.2): say("잠깐만요!!",head(1),30,"ffb27a")
	if at(3.6):
		game.audio.hit("car")
		say("부웅~",stage_at+Vector2(20,-90),30)
	if skit_t>3.6 and skit_t<4.6 and rng.randf()<.5: throw("dust",stage_at+Vector2(bus-90,34),1,.3)
	if skit_t>=3.8 and skit_t<5.: put(1,-60,24,1,0)
	if at(4.1): say("…",head(1),40)
	if at(5.):
		game.audio.hit("fall")
		hero_does(15,2.4,"",true)
	if skit_t>=5. and skit_t<8.: put(1,-60,24,1,0,0.,Vector2(1.+.5*minf(1.,(skit_t-5)*3),1.-.74*minf(1.,(skit_t-5)*3)))
	if at(6.2):
		say("다음 버스: 40분 뒤",stage_at+Vector2(0,-176),24,"ffe08a")
		game.audio.hit("tap")
	if skit_t>=8.: put(1,span(8.2,10.,-60,-520),24,-1,9)
	if skit_t>10.: end_skit()

# 5 재채기 도미노
func play_sneeze():
	var rows=[10,11,12,15,18]
	if at(0.):
		for i in 5: cast(i,rows[i])
	for i in 5:
		var home=-215+i*66
		var fell=4.+i*.24
		if skit_t<fell: put(i,span(i*.12,2.3+i*.12,-560,home) if i<5 else home,24,1,11 if skit_t<2.3+i*.12 else 0)
		elif skit_t<7.2:
			var k=minf(1.,(skit_t-fell)*5)
			put(i,home+18*k,24,1,0,PI*.47*k)
		else: put(i,span(7.4+i*.1,9.8,home,560),24,1,12)
	if at(2.8): say("에…",head(0),24)
	if at(3.3): say("에에…",head(0),30)
	if at(3.9):
		say("에취이!!",head(0),46,"ff8f7d")
		game.audio.hit("boing")
		throw("dust",head(0,60),10)
	for i in 5:
		if at(4.+i*.24): game.audio.hit("thud",-8,.9+i*.12)
	if at(5.3) and watching():
		body("flat")
		game.feel(15,1.8)
		game.audio.hit("stamp")
		say("와르르르",stage_at+Vector2(0,-140),36,"ffe08a")
	if at(7.3): say("죄송합니다~",head(0),22)
	if skit_t>9.8: end_skit()

# 6 고양이 행진
func play_cats():
	if at(0.):
		for i in 5: cast(i,4,"cat")
	for i in 5:
		var x=span(i*.34,3.+i*.34,-420,40-i*48)
		if skit_t>6.: x=span(6.2+i*.2,9.2+i*.2,40-i*48,480)
		var k=Vector2.ONE*(1.15 if i==0 else .62)
		var hop=-absf(sin(t*9+i))*7 if skit_t<3.4 or skit_t>6.2 else 0.
		var rot=0.
		if i==4 and skit_t>7. and skit_t<8.: rot=TAU*(skit_t-7.)
		put(i,x,28+hop,1,8,rot,k)
	for i in 5:
		if at(3.9+i*.2):
			game.audio.hit("meow",-6,[.86,1.35,1.42,1.5,1.62][i])
			say(["야옹","냐","냐","냐","…냥!"][i],head(i,50 if i else 70),26 if i==0 else 18)
	if at(4.8): hero_does(LOVE,2.2,"",true)
	if at(7.1): say("데구르르",head(4,40),20)
	if skit_t<10. and int(skit_prev*2)!=int(skit_t*2): throw("note",head(0,60),1)
	if skit_t>10.2: end_skit()

# 7 꼬르르륵
func play_belly():
	if at(0.):
		cast(0,11)
		cast(1,12)
		cast(2,15)
	for i in 3:
		var home=[-170,-250,150][i]
		var x=span(0,2.4,-500 if i<2 else 500,home) if skit_t<7.4 else span(7.6,9.8,home,-520 if i<2 else 520)
		var jump=Vector2.ONE
		var y=22.
		if skit_t>4.2 and skit_t<5.:
			y-=sin(PI*(skit_t-4.2)/.8)*60
			jump=Vector2(.84,1.25)
		put(i,x,y,(1 if home<0 else -1) if skit_t<7.4 else (-1 if home<0 else 1),11 if skit_t<2.4 or skit_t>7.5 else 0,0.,jump)
	if at(2.8): say("(조용…)",stage_at+Vector2(0,-150),20)
	if at(4.):
		game.audio.hit("belly",2)
		say("꼬르르르르륵",stage_at+Vector2(0,-140),44,"ffb27a")
		if watching():
			game.feel(BLANK,.9)
			body("jelly")
	if at(4.4):
		for i in 3: say("!?",head(i),32,"ff8f7d")
	if at(5.2):
		hero_does(MELT,2.6)
		game.audio.hit("slip")
	if at(5.8):
		game.audio.hit("giggle")
		for i in 3: throw("star",head(i,80),4)
		say("깔깔깔!",head(0),24)
	if at(7.6): say("붕어빵 먹고 가~",head(1),22)
	if skit_t>9.8: end_skit()

# 8 춤바람
func play_music():
	if at(0.):
		for i in 4: cast(i,[18,15,11,10][i])
	for i in 4:
		var home=[-210,-130,120,200][i]
		if skit_t<2.4: put(i,span(0,2.4,-520 if i<2 else 520,home),24)
		elif skit_t<8.2:
			var b=skit_t*4.6+i*.5
			put(i,home+sin(b*.5)*22,24-absf(sin(b))*17,1 if sin(b*.5)>0 else -1,9,sin(b)*.13,Vector2(1.+.07*sin(b*2),1.-.07*sin(b*2)))
		else: put(i,span(8.3,10.4,home,520 if i<2 else -520),24)
	if at(2.5):
		say("♪ 둠칫",stage_at+Vector2(-160,-130),28,"ffe08a")
		game.audio.hit("tada",-3)
	if at(3.4): say("두둠칫 ♪",stage_at+Vector2(150,-140),28,"ffe08a")
	if skit_t>3. and skit_t<8.2:
		if watching(): game.feel(DANCE+int(skit_t*4.6/PI*2)%4,.2)
		if int(skit_prev*3)!=int(skit_t*3): throw("note",stage_at+Vector2(rng.randf_range(-220,220),-60),1)
		if int(skit_prev*2.3)!=int(skit_t*2.3): game.audio.hit("clap",-9)
	if skit_t>10.4: end_skit()

var cloud_on=false
var cloud=Vector2.ZERO

# ------------------------------------------------ 온 동네 춤
func run_dance(dt):
	if dance<=0: return
	dance-=dt
	var b=(t-beat_at)*2.4
	var hop=absf(sin(b*PI))
	for i in 6:
		skit_t=0
		var side=-1 if i%2 else 1
		put(i,side*(92+int(i/2)*74),[14,34,24][int(i/2)]-hop*18,side if int(b)%4<2 else -side,9,sin(b*PI)*.12*side,Vector2(1.+.08*sin(b*TAU),1.-.08*sin(b*TAU)))
	stage_at=game.state.pos
	if game.mode=="walk" and game.moving==0:
		game.feel(DANCE+int(b*2)%4,.2)
		buddy.mood=DANCE+int(b*2+1)%4
		buddy_until=t+.2
	for o in game.obstacles+things:
		if o.kind in ["pole","sign"] or springs.has(o) or absf(o.position.x-game.camera.x)>900 or absf(o.position.y-game.camera.y)>700: continue
		var q=sin(b*PI+o.position.x*.01)
		o.scale=Vector2(1.+.022*q,1.-.035*q)
		o.rotation=.014*sin(b*PI*.5+o.position.x) if o.kind in ["tree","lamp","shop","ladies","keeper"] else 0.
	if rng.randf()<dt*26: bits.append({"k":"confetti","p":game.camera+Vector2(rng.randf_range(-330,330),-330),"v":Vector2(rng.randf_range(-30,30),60),"g":60.,"life":5.,"age":0.,"r":rng.randf()*TAU,"n":rng.randi()%6,"floor":game.camera.y+rng.randf_range(0,250)})
	if int(b)!=int(b-dt*2.4) and int(b)%2==0: game.audio.hit("clap",-10)
	if dance<=0:
		dance=0
		joy=55.
		for a in actors: a.visible=false
		for o in game.obstacles+things:
			o.scale=Vector2.ONE
			o.rotation=0
		game.weather.afterglow=9.
		say("행복 가득!",game.state.pos+Vector2(0,-150),36,"ffe08a",2.2)
		skit_rest=6.

# ------------------------------------------------ 그리기
func _draw():
	if not game or game.mode=="select": return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	var base=game.base_px
	var k=game.world_scale
	if cloud_on:
		var q=base+cloud*k
		for e in [[-30,4,24,17],[0,-8,30,24],[30,3,26,18],[0,8,46,14]]: oval(q.x+e[0]*k,q.y+e[1]*k,(e[2]+3)*k,(e[3]+3)*k,K)
		for e in [[-30,4,24,17],[0,-8,30,24],[30,3,26,18],[0,8,46,14]]: oval(q.x+e[0]*k,q.y+e[1]*k,e[2]*k,e[3]*k,"b9c4d6")
		for s in [-1,1]: oval(q.x+s*11*k,q.y+2*k,3*k,3*k,K)
		path([q.x-6*k,q.y+13*k,q.x,q.y+9*k,q.x+6*k,q.y+13*k],K,2*k)
	# 행복할수록 나비가 는다.
	for i in int(glow*7):
		var x=fposmod(i*197.+t*(17+i*3),game.screen.x+80)-40
		var y=game.screen.y*(.3+.09*i)+sin(t*1.7+i*2)*36
		var w=absf(sin(t*11+i))*6+2
		var col=["f6a9bd","ffd257","a9d5e8","c6b3e6"][i%4]
		oval(x-w*.6,y,w,6,col)
		oval(x+w*.6,y,w,6,col)
		box(x-1,y-5,2,10,K)
	for b in bits: bit(b,base+b.p*k,k)
	for w in words:
		var q=base+w.p*k
		var a=w.age
		var pop=1.+.55*maxf(0.,1.-a*7.)
		var size=int(w.size*pop)
		var half=SIGN.get_string_size(w.s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
		var x=clampf(q.x,half+8,maxf(half+8,game.screen.x-half-8))
		var y=clampf(q.y-a*16,size+10,game.screen.y-20)
		if a>w.life-.18: y-=(a-w.life+.18)*90
		if w.talk:
			balloon(x,clampf(q.y,58,game.screen.y-20),w.s,size,q.x)
			continue
		bold(x,y,w.s,size,w.col,maxi(6,int(size*.27)))
	# 영혼 가출
	if game.hero.mood==15 and game.mode=="walk":
		var q=base+(game.state.pos+Vector2(18+sin(t*3)*5,-66-minf(34.,(t-game.react_until+1.8)*26)))*k
		var r=pose_cell(game.state.hero,39)
		draw_texture_rect_region(CAST,Rect2(q.x-26*k,q.y-50*k,52*k,60*k),Rect2(r[0]*HD,r[1]*HD,CW*HD,CH*HD),Color(1,1,1,.88))

# 꼬리 달린 말풍선
func balloon(x,y,s,size,tip):
	var w=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+24
	var h=size+17.
	tip=clampf(tip,x-w/2+16,x+w/2-16)
	box(x-w/2,y-h,w,h,"fffdf6",3,int(h*.46))
	poly([tip-7,y-5,tip+6,y-5,tip-3,y+10],"fffdf6")
	path([tip-7,y-3,tip-3,y+10,tip+6,y-3],K,2.6)
	txt(x,y-h*.5+size*.36,s,size)

func big(x,y,s,size,col): draw_string(SIGN,Vector2(x-roundf(SIGN.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c(col))

func dot(q,w,h,col,k):
	box(q.x-w*k/2-1.5,q.y-h*k/2-1.5,w*k+3,h*k+3,K)
	box(q.x-w*k/2,q.y-h*k/2,w*k,h*k,col)

const PIECE={"heart":["b_heart",15],"star":["b_star",16],"spark":["b_spark",17],"note":["b_note",19],"drop":["b_drop",13],"rain":["b_drop",12],"bubble":["b_bubble",14],"feather":["b_feather",9],"paper":["b_paper",13],"book":["b_book",15],"orange":["b_orange",16],"acorn":["b_acorn",14],"bee":["b_bee",15],"fly":["b_fly",11],"fish":["b_fish",15],"bread":["b_bread",15],"box":["b_box",17],"leek":["b_leek",26],"sock":["b_sock",19],"milk":["b_milk",20],"corn":["b_corn",10],"rice":["b_corn",9],"fire":["b_fire",22],"leaf":["b_leaf",14],"petal":["b_petal",10],"confetti":["b_conf",7],"steam":["b_puff",15],"dust":["b_puff",13]}

func bit(b,q,k):
	var f=clampf((b.life-b.age)*3.,0.,1.)
	if b.k=="zed":
		bold(q.x,q.y,"z",int((13+b.n*2)*k),"cfd8f0",5)
		return
	if b.k=="hair":
		line(q.x-4*k,q.y,q.x+4*k,q.y+2*k,"5d4c4c",2*k)
		return
	if b.k=="fluff":
		oval(q.x,q.y,3.4*k,2.8*k,"fff6e2e0")
		return
	var spec=PIECE.get(b.k,PIECE.star)
	var h=spec[1]*k
	var turn=1.
	var shade=Color.WHITE
	match b.k:
		"leaf": shade=c([["cdeb9f","a5d68c","ffd27a","ffffff"][game.weather.season],["ffc9d6","92c99a","ffb070","e8f0f8"][game.weather.season]][b.n%2])
		"petal": shade=c(["ffb3c7","ffd9e2","ffe3a0"][b.n%3])
		"confetti": shade=c(["ff7f98","ffd964","86cfa4","8fb8ec","cfa9ea","ffb070"][b.n])
		"steam","dust":
			h*=.7+b.age*.9
			shade=Color(1,1,1,f*.95) if b.k=="steam" else Color(.93,.86,.76,f*.9)
	if b.k in ["leaf","petal","confetti","paper","feather"]: turn=maxf(.25,absf(cos(b.age*5+b.r)))
	if b.k in ["heart","star","spark","bubble","note"]: h*=minf(1.,.4+b.age*5)*maxf(.2,f)
	piece(spec[0],q.x,q.y,h,shade,turn)
