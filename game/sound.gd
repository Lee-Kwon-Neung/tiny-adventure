extends Node
# 배경음 여섯 곡의 부드러운 전환과 효과음. 어떤 곡을 틀지는 거리의 상태만 보고 정한다.
const Index=preload("res://sfx.gd")
var bank=preload("res://sound/sfx.wav")
var game
var tunes={}
var layers
var clips={}
var decks=[]
var deck=0
var playing=""
var wish=""
var wish_for=0.0
var resume={}
var pool=[]
var turn=0
var drizzle=AudioStreamPlayer.new()
var insects=AudioStreamPlayer.new()
var party=0.0
var last_step=0
var next_life=6.0
var said=0
var log=[]
const LEVEL={"title":-9.,"day":-11.,"night":-10.,"rain":-11.,"shop":-12.,"finish":-7.}

func _ready():
	for n in LEVEL:
		tunes[n]=load("res://sound/bgm_%s.ogg"%n)
		tunes[n].loop=n!="finish"
	# 낮 음악은 세 층. 행복이 번질수록 종과 손뼉, 현악이 차례로 더해진다.
	layers=AudioStreamSynchronized.new()
	layers.stream_count=3
	for i in 3:
		var part=load("res://sound/bgm_day%s.ogg"%["","1","2"][i])
		part.loop=true
		layers.set_sync_stream(i,part)
		layers.set_sync_stream_volume(i,0. if i==0 else -60.)
	tunes.day=layers
	for i in 2:
		var p=AudioStreamPlayer.new()
		p.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		p.volume_db=-60
		add_child(p)
		decks.append(p)
	for i in 10:
		var p=AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for pair in [[drizzle,"rain"],[insects,"cricket"]]:
		var s=clip(pair[1])
		s.loop_mode=AudioStreamWAV.LOOP_FORWARD
		s.loop_end=Index.AT[pair[1]][1]
		pair[0].stream=s
		pair[0].volume_db=-60
		add_child(pair[0])

func clip(n):
	if not clips.has(n):
		var cut=Index.AT[n]
		var s=AudioStreamWAV.new()
		s.format=AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate=bank.mix_rate
		s.data=bank.data.slice(cut[0]*2,(cut[0]+cut[1])*2)
		clips[n]=s
	return clips[n]

func hit(n,db=0.0,pitch=1.0):
	if not game.sound: return
	log.append(n)
	if log.size()>60: log.pop_front()
	var p=pool[turn]
	turn=(turn+1)%pool.size()
	p.stream=clip(n)
	p.volume_db=db-4
	p.pitch_scale=pitch
	p.play()

func pick():
	if game.mode=="select": return "title"
	if party>0: return "finish"
	if game.mode=="talk" and game.near>=game.here.shops[0] and game.near<=game.here.shops[1]: return "shop"
	if game.weather.moisture>.55: return "rain"
	return "night" if game.night>.6 else "day"

func celebrate():
	party=17.0
	resume.erase("finish")

func silence():
	for p in decks+pool+[drizzle,insects]: p.stop()
	playing=""

func update(dt):
	var glad=game.life.glow
	for i in 2: layers.set_sync_stream_volume(i+1,linear_to_db(maxf(.001,smoothstep([.12,.45][i],[.4,.8][i],glad))))
	party=maxf(0.,party-dt)
	if not game.sound:
		if playing!="": silence()
		return
	var next=pick()
	if next!=wish:
		wish=next
		wish_for=0.
	wish_for+=dt
	# 해가 지거나 비가 오락가락할 때 곡이 자꾸 바뀌지 않게 잠깐 기다린다.
	if wish!=playing and (wish_for>1.4 or wish in ["title","shop","finish"] or playing in ["","title","shop"]):
		if playing!="": resume[playing]=decks[deck].get_playback_position()
		deck=1-deck
		playing=wish
		decks[deck].stream=tunes[playing]
		decks[deck].volume_db=-40
		decks[deck].play(resume.get(playing,0.) if playing in ["day","night","rain"] else 0.)
	for i in 2:
		if not decks[i].playing: continue
		var loud=db_to_linear(decks[i].volume_db)
		var goal=db_to_linear(LEVEL[playing]) if i==deck else 0.
		loud=move_toward(loud,goal,dt*(.32 if i==deck else .22))
		decks[i].volume_db=linear_to_db(maxf(loud,.0008))
		if i!=deck and loud<=.001: decks[i].stop()
	fade(drizzle,game.weather.moisture*.3 if game.mode!="select" else 0.,dt)
	fade(insects,.5*game.night if game.weather.season in [1,2] and game.weather.moisture<.1 and game.mode!="select" else 0.,dt)
	if game.mode=="walk": life(dt)

func fade(p,goal,dt):
	var loud=move_toward(db_to_linear(p.volume_db),goal,dt*.3)
	p.volume_db=linear_to_db(maxf(loud,.0008))
	if loud>.002 and not p.playing: p.play()
	elif loud<=.001 and p.playing: p.stop()

func ground():
	var p=game.state.pos
	if game.weather.moisture>.4: return "wet"
	if game.on_soil(p): return "soil"
	return "stone" if absf(p.y)<330 and absf(p.y)>112 else "alley"

func walk(stride):
	var n=int(stride*1.35/4.0)
	if n==last_step: return
	last_step=n
	game.life.step(ground())
	hit("step_%s%d"%[ground(),1+n%2],-5,randf_range(.94,1.07))

# 거리에서 가끔 들리는 소리: 새, 고양이, 신호등, 지나가는 차
func life(dt):
	next_life-=dt
	if next_life>0: return
	next_life=randf_range(3.5,7.5)
	var p=game.state.pos
	for o in game.obstacles:
		if o.kind=="cat" and o.position.distance_to(p)<230 and randf()<.6:
			hit("meow",-8,randf_range(.92,1.12))
			return
	if absf(p.y)<190 and absf(p.x)<300 and randf()<.6: hit("signal",-9)
	elif absf(p.y)<200 and randf()<.55: hit("car",-7,randf_range(.85,1.15))
	elif game.night<.4 and game.weather.moisture<.1: hit("chirp",-7,randf_range(.9,1.1))

# 말소리: 글자가 두 개 나올 때마다 한 번
func talk(count,line,voice):
	if count<said: said=0
	if count<said+2: return
	said=count
	var ch=line.substr(count-1,1)
	if ch in [" ",".",",","!","?","…"]: return
	hit("voice_"+voice,-3,1.0+.05*((ch.unicode_at(0)*7)%5-2))
