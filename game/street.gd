extends "res://ink.gd"
const Town=preload("res://town.gd")
const HOME=Vector2(652,-157)
const Towns=preload("res://towns.gd")
# 지금 있는 마을. 0 대흥, 1 먹골. 마을마다 다른 것은 towns.gd에 있다.
var town=0
var here=Towns.LIST[0]
var spots=here.spots
var book=[[],[]]
var placed=[]
var ground
var base_floor
var base_copy
var border
var furnishing=false
var strollers=[]
var arches=[]
var walkers=[]
# 마을을 오가는 전철 장면
var trip_at=-9.0
var trip_to=0
var trip_dir=1
var told_edge=-99.0
var state={"hero":0,"pos":HOME,"stamps":book[0]}
var layer=Node2D.new()
var lights=ShaderMaterial.new()
var scene_pixels=SubViewport.new()
var view=Sprite2D.new()
var floor_view=SubViewport.new()
var base_px=Vector2.ZERO
var hero
var traffic=[]
var folks=[]
var birds=[]
var blocks=[]
var skyline
var lighting_tick=-1
var hue=Color.WHITE
var hour=11.0
var breeze=0.0
const HOURS=[2,7,11,15,17,19,22,26]
const LIGHT=["5a66a6","ffe6d6","ffffff","fffefa","fff6ea","fbdacd","6a76b4","5a66a6"]
const NIGHT=[1.0,.08,0.0,0.0,.15,.51,.82,1.0]
const ANGLES=[.2,1.0,.23,-.5,-1.0,-.7,-.24,.2]
# 불빛은 더하기 합성으로 따로 그려 밤에도 맑게 보인다.
var lamps=Node2D.new()
var weather=preload("res://weather.gd").new()
var season_pick=-1
var weather_pick=-1
var quiet=0.0
var obstacles=[]
var mode="select"
var camera=HOME
var screen=Vector2.ZERO
var factor=1.0
var world_scale=1.0
var near=-1
var face=1
var back=false
var moving=0.0
var joy=-2
var origin=Vector2.ZERO
var stick=Vector2.ZERO
var sound=true
var audio=preload("res://sound.gd").new()
var chime_at=8.0
var lines=[]
var page=0
var eat_until=0.0
var elapsed=0.0
var period=-1
var night=0.0
var completion=false
# 만화 연출: 잠깐 바뀌는 표정, 화면 효과, 시작 줌인, 릴스 화면
var react=-1
var react_until=0.0
var fx=""
var fx_until=0.0
var horn_at=0.0
var scares=0
var intro=0.0
var reels=false
var greens=[]
var talk_at=0.0
var speaking=false
# 거리 화면의 촘촘함. 느린 기기에서는 2에서 1로 한 번만 내려간다.
var fine=2
var lag=.016
var lag_for=0.0
var stage=Node2D.new()
var comic=preload("res://comic.gd").new()
var life=preload("res://life.gd").new()
var pencil=ShaderMaterial.new()
var tap_at=-9.0
var tap_from=Vector2.ZERO
const SOUNDS=["","하하!","헉!","흥!","삐질…","쿨쿨","반짝!","호호~","덜덜덜!","싸늘…","우하하!","엉엉!"]
var buttons={}
var bubble=""
var until=0.0

func add_item(kind,x,y,data=[]):
	var o=Town.new()
	if kind in ["shop","station","cart","boundary","car","thing","stairs","lamp","gate"]: o.material=lights
	if kind in ["hero","walker","ladies","keeper","cat","npc","actor"]: o.material=pencil
	if kind in ["thing","gate"]: life.things.append(o)
	if furnishing: placed.append(o)
	o.kind=kind
	o.position=Vector2(x,y)
	o.data=data
	layer.add_child(o)
	if kind in ["shop","tree","station","cart","pole","detail","sign","ladies","keeper","cat","post","npc","stairs","lamp"]: obstacles.append(o)
	return o

func _ready():
	# Let golden window pixels keep their warmth as the street darkens.
	var lit=Shader.new()
	lit.code="""shader_type canvas_item;
	uniform float dusk;
	varying vec4 tint;
	void vertex(){tint = COLOR;}
	void fragment(){
		vec4 src=texture(TEXTURE,UV);
		// 알파 250은 불 켜진 창과 간판. 밤이 되어도 제 색으로 빛난다.
		float glow=step(.965,src.a)*step(src.a,.992);
		vec3 lamp=src.rgb*vec3(1.03,.98,.86);
		COLOR=vec4(mix(src.rgb*tint.rgb,lamp,glow*dusk),(glow>.5?1.:src.a)*tint.a);
	}"""
	lights.shader=lit
	# 손으로 그린 만화처럼 인물의 선이 초당 다섯 번 살짝 떨린다.
	var hand=Shader.new()
	hand.code="""shader_type canvas_item;
	varying vec4 tint;
	void vertex(){tint=COLOR;}
	void fragment(){
		vec2 px=UV/TEXTURE_PIXEL_SIZE;
		float beat=floor(TIME*5.)*2.4;
		vec2 o=vec2(sin(px.y*.21+beat),sin(px.x*.19+beat*1.7));
		COLOR=texture(TEXTURE,UV+TEXTURE_PIXEL_SIZE*o*.85)*tint;
	}"""
	pencil.shader=hand
	# 주아체에 없는 기호(… ♪ — → 등)를 보태는 글꼴. 없으면 글자가 네모로 깨진다.
	var jua:Font=FONT
	var more:Array[Font]=[preload("res://fonts/Extra.ttf")]
	jua.fallbacks=more
	make_cels()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	scene_pixels.disable_3d=true
	scene_pixels.snap_2d_transforms_to_pixel=true
	scene_pixels.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	scene_pixels.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(scene_pixels)
	layer.y_sort_enabled=true
	layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	scene_pixels.add_child(layer)
	view.centered=false
	view.show_behind_parent=true
	view.texture=scene_pixels.get_texture()
	add_child(view)
	weather.show_behind_parent=true
	add_child(weather)
	lamps.show_behind_parent=true
	lamps.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var shine=CanvasItemMaterial.new()
	shine.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	lamps.material=shine
	lamps.draw.connect(weather.draw_lamps.bind(lamps))
	add_child(lamps)
	life.show_behind_parent=true
	life.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(life)
	stage.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	stage.set_script(preload("res://stage.gd"))
	stage.game=self
	add_child(stage)
	comic.game=self
	add_child(comic)
	weather.setup(self)
	# 바닥은 시작할 때 한 번만 그려 두고 이후에는 그림 한 장으로 쓴다.
	var land=Rect2(-2205,-1024,4410,2730.0)
	floor_view.size=Vector2i(land.size*GRID)
	floor_view.disable_3d=true
	floor_view.transparent_bg=true
	floor_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(floor_view)
	base_floor=add_item("base",0,0)
	base_floor.z_index=-6
	# 느린 기기용: 살아 있는 바닥도 함께 구워 한 장으로 쓴다.
	base_copy=Town.new()
	base_copy.kind="base"
	base_copy.visible=false
	base_copy.scale=Vector2.ONE*GRID
	base_copy.position=-land.position*GRID
	floor_view.add_child(base_copy)
	ground=Town.new()
	ground.kind="street"
	ground.scale=Vector2.ONE*GRID
	ground.position=-land.position*GRID
	floor_view.add_child(ground)
	var carpet=Sprite2D.new()
	carpet.centered=false
	carpet.texture=floor_view.get_texture()
	carpet.position=land.position
	carpet.scale=Vector2.ONE/GRID
	carpet.z_index=-5
	var film=CanvasItemMaterial.new()
	film.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	carpet.material=film
	layer.add_child(carpet)
	greens.append(add_item("grove",0,0))
	greens[0].z_index=-4
	skyline=add_item("sky",0,-1017)
	skyline.z_index=-4
	border=add_item("boundary",0,-956)
	border.z_index=-3
	for i in 6: traffic.append(add_item("car",0,0,[i]))
	for i in here.folks.size():
		var f=add_item("walker",i*367-1650.,0,[0])
		folks.append(f)
		walkers.append({"go":0.,"x":i*367-1650.,"side":0.})
	for i in 5: birds.append(add_item("bird",0,0))
	hero=add_item("hero",HOME.x,HOME.y,[0,0,1,false,false])
	furnish()
	life.setup(self)
	audio.game=self
	add_child(audio)
	get_window().focus_exited.connect(reset_stick)

func on_soil(p): return p.y>704 and absf(p.x)>151

# 지금 마을의 가게, 소품, 이웃을 새로 놓는다.
func furnish():
	for o in placed: o.queue_free()
	for list in [obstacles,blocks,strollers,life.things]: list.clear()
	placed.clear()
	life.forget()
	here=Towns.LIST[town]
	spots=here.spots
	state.stamps=book[town]
	Town.place=town
	furnishing=true
	if town==0: lay_daeheung()
	else: lay_mokgol()
	for side in [-1,1]: add_item("gate",side*1488,-176,[Towns.LIST[1-town].name,side])
	furnishing=false
	arches=life.things.filter(func(o): return str(o.data[0]).begins_with("rosearch") or str(o.data[0]).begins_with("tunnel"))
	strollers=placed.filter(func(o): return o.kind=="npc" or (o.kind=="thing" and str(o.data[0]).begins_with("duck")))
	for o in strollers: o.set_meta("home",o.position)
	for i in folks.size():
		var way=here.folks[i]
		folks[i].data=[way[0]]
		folks[i].bow=-9.
		folks[i].rotation=0.
		walkers[i].side=0.
	for i in 6:
		traffic[i].data=[here.cars[i]]
	weather.dress()
	for o in [ground,base_floor,base_copy,border]+greens: o.queue_redraw()
	floor_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func travel(dir):
	if mode!="walk": return
	mode="trip"
	trip_at=t
	trip_to=1-town
	trip_dir=dir
	reset_stick()
	audio.hit("train",-3)

func arrive():
	town=trip_to
	state.pos=Vector2(-1500*trip_dir,-157 if state.pos.y<0 else 170)
	face=trip_dir
	camera=state.pos
	furnish()
	life.follow_here()
	audio.hit("arrive")

func ride():
	if mode!="trip": return
	if town!=trip_to and t-trip_at>.6: arrive()
	if t-trip_at>3.1:
		mode="walk"
		notice("어서 와요, 여기는 %s!"%here.name)
		feel(6,1.6)

func lay_daeheung():
	for a in [[0,-685,-226,104],[1,1035,446,74],[2,-865,194,114],[3,-945,-221,37],[3,1491,489,37],[5,1074,-209,105],[23,-682,208,94],[1,559,-216,55],[0,955,838,112],[2,1279,-162,111]]:
		add_item("detail",a[1],a[2],[a[0],a[3]])
	for a in [[-1218,-177,"서강대 방면"],[-118,-295,"이대역 방면"],[170,257,"대흥로"],[1290,-177,"공덕 방면"],[190,722,"경의선숲길"]]:
		add_item("sign",a[0],a[1],[a[2]])
	var signs=["우리세탁","봄날다방","대흥분식","미소약국","은하슈퍼","동네사진관","서울이발","한강빌라","작은책방","별빛 편의점","대흥부동산","종이꽃 문구","대흥목욕탕","달빛빵집","골목극장","필로티 빌라","교정","아파트","골목식당","한빛빌라","백범빌딩"]
	var xs=[-1960,-1700,-1430,-1170,-826,-566,-306,306,559,819,1182,1441,1700,1960]
	for row in 4:
		var y=[-683,-250,443,1262][row]
		for i in xs.size():
			var x=xs[i]+(82 if row==0 and i in [10,11,12,13] else 0)
			var idx=(i+row*5)%signs.size()
			if row==1: idx=[19,17,0,8,1,2,3,4,5,6,19,18,15,17][i]
			elif row==2: idx=[17,15,17,15,18,20,9,10,11,13,14,3,19,7][i]
			elif row==0: idx=[17,15,17,17,15,17,15,16,12,13,7,8,7,19][i]
			else: idx=[19,7,15,7,0,14,7,8,15,12,13,17,1,7][i]
			add_item("shop",x,y,[signs[idx],idx])
			blocks.append(Rect2(x-133,y-89,284,103))
	for i in 4:
		var p=[Vector2(-385,-180),spots[0],Vector2(385,231),Vector2(-395,231)][i]
		add_item("station",p.x,p.y,[i+1])
		blocks.append(Rect2(p.x-117,p.y-47,234,53))
	add_item("cart",800,-196)
	add_item("bank",0,1064)
	# 북동쪽 언덕 골목으로 오르는 계단
	add_item("stairs",1040,-602)
	blocks.append(Rect2(953,-700,174,100))
	blocks.append(Rect2(-2400,1000,4800,60))
	# 산울타리, 난간, 신호등, 볼라드 같은 대흥역 소품. 길을 막지 않는 그림이다.
	for a in [["hedge",-1460,-124],["hedge",-1350,-124],["hedge",-1240,-124],["hedge",-880,-124],["hedge",-770,-124],["hedge",-660,-124],["hedge",1300,-124],["hedge",1410,-124],["hedge",1520,-124],
		["rail",-1420,152],["rail",-1306,152],["rail",-1192,152],["rail",-860,152],["rail",-746,152],["rail",-632,152],["rail",640,152],["rail",754,152],["rail",868,152],["rail",1240,152],["rail",1354,152],["rail",1468,152],
		["signal",-206,-148],["signal",206,170],["bollard",168,-150],["bollard",-168,-150],["bollard",168,162],["bollard",-168,162],["bollard",968,-128],["bollard",1112,-128],
		["bike",1222,-226],["bike",-700,-214],["stall",700,500],["stall",-1290,506],["trash",930,-222],["trash",-950,476],["bed",-440,-226],["bed",430,474],["bed",-690,476],
		["shelter",-1080,-146],["shelter",1216,172],["bench",-430,796],["bench",470,796],["bench",-1010,800],["bench",1010,800],["stone",-222,772],["pampas",-590,770],["pampas",-880,766],["pampas",390,768],["pampas",590,766],["pampas",1090,768],["pampas",-1180,768],["bike",620,786]]:
		add_item("thing",a[1],a[2],[a[0]])
	for a in [["ladies",282,-148],["ladies",-470,505],["keeper",606,-237],["cat",512,-132],["post",1150,-196],["cat",1184,-176],["cat",-214,512],["cat",560,872]]: add_item(a[0],a[1],a[2])
	blocks.append(Rect2(695,-243,211,53))
	add_item("npc",-520,792,[5])
	add_item("npc",1086,-584,[4])
	for x in [-300,300,-800,800,-1300,1300]: add_item("lamp",x,792)
	for p in [[-700,768],[225,768],[700,764],[-960,766],[1190,768],[-1420,766],[1450,766]]:
		add_item("tree",p[0],p[1])
		blocks.append(Rect2(p[0]-14,p[1]-10,28,19))
	for x in [-1520,-976,-200,204,980,1510]:
		for y in [-623,-163,254]:
			if y==-163 and absf(x)>1400: continue      # 옆 동네 안내판 자리
			add_item("tree",x,y)
			blocks.append(Rect2(x-14,y-10,28,19))
	for y in [-566,346]:
		for i in 6: add_item("pole",i*576-1460,y,[i*576-1460])

# 먹골. 지도에서 남북으로 뻗은 동일로를 화면에서는 가로로 눕혔다. 위가 동쪽, 아래가 중랑천이 있는 서쪽이다.
# 왼쪽 위로 공릉로가 갈라지고, 7번 출구에서 아래로 장미 거리가 이어져 중랑천 둑길과 만난다.
func lay_mokgol():
	for a in [[0,-690,-226,104],[1,1035,446,74],[2,-865,194,114],[3,-945,-221,37],[3,1491,489,37],[23,-682,208,94],[1,150,-216,55],[2,1279,-162,111]]:
		add_item("detail",a[1],a[2],[a[0],a[3]])
	for a in [[-1218,-177,"태릉입구 방면"],[-400,-300,"공릉로"],[190,257,"장미꽃빛거리"],[1330,-177,"중화역 방면"],[190,700,"중랑천"]]:
		add_item("sign",a[0],a[1],[a[2]])
	var xs=[-1960,-1700,-1430,-1170,-826,-566,-306,306,559,819,1182,1441,1700,1960]
	var rows=[[29,30,28,-1,-1,29,30,28,30,29,19,30,17,29],[30,29,27,25,3,-1,26,21,28,22,5,24,17,30],[17,30,29,18,23,28,27,24,25,13,30,29,17,30],[]]
	for row in 3:
		for i in xs.size():
			var j=rows[row][i]
			if j<0: continue
			var x=xs[i]+(82 if row==0 and i>=10 else 0)
			var y=[-683,-250,443][row]
			add_item("shop",x,y,["",j])
			blocks.append(Rect2(x-133,y-89,284,103))
	for q in [[Vector2(-385,-180),1],[Vector2(400,-180),2],[Vector2(385,231),6],[spots[0],7]]:
		add_item("station",q[0].x,q[0].y,[q[1]])
		blocks.append(Rect2(q[0].x-117,q[0].y-47,234,53))
	add_item("bank",0,1064)
	# 중랑천. 징검다리와 다리만 건널 수 있다.
	for r in [Rect2(-2400,866,2249,150),Rect2(151,866,242,150),Rect2(467,866,1950,150)]: blocks.append(r)
	for a in [["rosearch",0,236],["rosearch2",0,470],["rosearch",0,690],["wallpaint",1040,-560],["parasol",486,-222],
		["signal",-206,-148],["signal",206,170],["bollard",168,-150],["bollard",-168,-150],["bollard",168,162],["bollard",-168,162],["bollard",968,-128],["bollard",1112,-128],
		["shelter",-1080,-146],["shelter",1216,172],["trash",940,-222],["bike",1290,-226],["bike",-1240,-222],["bike",690,496],["stall",980,-196],
		["rosebed",-980,-124],["rosebed",-660,-124],["rosebed",660,-124],["rosebed",780,-124],["rosebed",-560,476],["rosebed",-1040,500],["rosebed",240,476],["rosebed",820,482],["rosebed",1230,500],
		["bench",-320,790],["bench",620,790],["bench",1090,790],["heron",760,944],["heron",-980,934],["duck0",560,926],["duck1",620,950],["duck0",300,952],["duck1",-520,930],["duck0",-600,956]]:
		add_item("thing",a[1],a[2],[a[0]])
	for x in [-1240,-880,-540,640,1010,1360]: add_item("thing",x,152,["rail"])
	for i in 12: add_item("thing",(-1400+i*106 if i<11 else 1500),862,["canola"])
	for i in 9: add_item("thing",560+i*108,862,["canola"])
	for i in 7:
		add_item("thing",-1330+i*176,708,["tunnel_b"])
		add_item("thing",-1330+i*176,784,["tunnel_f"])
	for a in [["ladies",560,-148],["ladies",-300,505],["keeper",1010,474],["cat",430,-150],["post",1150,-196],["cat",-690,-150],["cat",680,836]]: add_item(a[0],a[1],a[2])
	for x in [300,800,1300]: add_item("lamp",x,790)
	for x in [-1400,-976,-760,-520,520,740,1130,1390]:
		for y in [-163,254]:
			if y<0 and (x==-520 or absf(x)>1380): continue
			add_item("tree",x,y,[0])
			blocks.append(Rect2(x-14,y-10,28,19))
	for y in [-566,346]:
		for i in 6: add_item("pole",i*576-1460,y,[i*576-1460])

func reset_stick():
	joy=-2
	stick=Vector2.ZERO

func notice(s):
	bubble=s
	until=t+2.6

func choose(k):
	if k!=state.hero:
		state.hero=k
		state.pos=HOME
		camera=HOME
		face=1
		back=false
		hero.side=false
	mode="walk"
	intro=3.0
	feel(6,3.4)
	notice("뭐든 톡톡 눌러 보세요!")
	audio.hit("sparkle")

func feel(face_id,secs):
	react=face_id
	react_until=t+secs

func burst(word,secs):
	fx=word
	fx_until=t+secs

func start_reels():
	mode="walk"
	reels=true
	quiet=6.
	intro=3.0
	if period==-1: period=1

func visit():
	if near<0: return
	intro=0.
	mode="talk"
	talk_at=t
	reset_stick()
	page=0
	lines=here.tales[near].duplicate()
	if town==0 and near==1: lines[0]="팥 하나, 슈크림 하나요!" if state.hero==0 else "저, 귀 모양으로도 구워 주세요?"
	if town==0 and near==1 and state.hero==1: lines[1]="그럼 붕어가 토끼가 되잖니!"
	audio.said=0
	audio.hit("arrive" if near==0 else "whoosh",-2)
	if not near in state.stamps:
		state.stamps.append(near)
		burst("두둥!",1.1)
		if state.stamps.size()==spots.size(): completion=true
	if town==0 and near==1: eat_until=t+7

func advance():
	if page>=lines.size():
		if not comic.tap(): return
	page+=1
	if page==lines.size():
		speaking=false
		comic.start()
		return
	audio.said=0
	talk_at=t-.12
	if page<lines.size() and near>=1: audio.hit(here.sounds[near-1])
	if page>lines.size():
		mode="album" if completion else "walk"
		feel(17 if completion else here.after[maxi(near,0)],2.2 if completion else 1.6)
		audio.hit("stamp")
		life.cheer(8)
		if completion:
			burst("완주!",1.8)
			audio.celebrate()
		completion=false

func press(p,id):
	var hidden=quiet>3.8 and mode=="walk"
	quiet=0.
	intro=0.
	reels=false
	if hidden: buttons.clear()
	if mode=="talk":
		advance()
		return
	for k in buttons:
		if buttons[k].has_point(p):
			reset_stick()
			if k not in ["lion","bun","act"]: audio.hit({"book":"page","close":"close"}.get(k,"tap"))
			match k:
				"lion": choose(0)
				"bun": choose(1)
				"act": visit()
				"book": mode="album"
				"close": mode="walk"
				"switch": mode="select"
				"time": period=(period+2)%5-1
				"season": season_pick=(season_pick+2)%5-1
				"weather": weather_pick=(weather_pick+2)%4-1
				"reels": start_reels()
				"photo":
					mode="walk"
					quiet=6.
				"music":
					sound=not sound
					if not sound: audio.silence()
			return
	if mode=="walk" and joy==-2:
		joy=id
		origin=p
		tap_at=t
		tap_from=p
		if p.distance_to(Vector2(87,screen.y-89))<78:
			origin=Vector2(87,screen.y-89)
			stick=((p-origin)/47).limit_length()

# 짧게 톡 누르면 그 자리에 있는 것을 건드린다. 끌면 걷기.
func release(p):
	if mode=="walk" and t-tap_at<.35 and p.distance_to(tap_from)<12 and p.distance_to(Vector2(87,screen.y-89))>78:
		life.poke((p-base_px)/world_scale)
	tap_at=-9.
	reset_stick()

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_H and mode=="walk":
			quiet=0. if quiet>3.8 else 6.
			return
		if e.keycode==KEY_R and mode=="walk":
			start_reels()
			return
		quiet=0.
		intro=0.
		reels=false
		if mode=="select" and e.keycode in [KEY_1,KEY_2]: choose(int(e.keycode==KEY_2))
		elif e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER]:
			if mode=="talk": advance()
			elif mode=="walk": visit()
		elif e.keycode==KEY_ESCAPE and mode!="select":
			mode="walk"
			reset_stick()
		elif e.keycode==KEY_F and mode=="walk": life.poke(state.pos+Vector2(face*52,-14))
		elif e.keycode==KEY_M and mode=="walk": mode="album"
	if e is InputEventScreenTouch:
		if e.pressed: press(e.position/factor,e.index)
		elif e.index==joy: release(e.position/factor)
	elif e is InputEventScreenDrag and joy==e.index:
		stick=((e.position/factor-origin)/47).limit_length()
	elif e is InputEventMouseButton and e.button_index==1 and e.device!=-1:
		if e.pressed: press(e.position/factor,-1)
		elif joy==-1: release(e.position/factor)
	elif e is InputEventMouseMotion and joy==-1: stick=((e.position/factor-origin)/47).limit_length()

func attempt(v):
	var p=state.pos+v
	if p.y<-922 or p.y>here.south: return
	if abs(p.x)>1550:
		# 동네 끝까지 걸어가면 전철을 타고 옆 마을로 간다.
		if absf(p.y)<700: travel(signf(p.x))
		return
	for b in blocks:
		if b.has_point(p): return
	state.pos=p

# 3초 넘게 초당 28장 아래면 거리 화면을 절반 크기로 그린다. 탭이 숨겨져 멈춘 시간은 빼고 잰다.
func watch_speed(dt):
	if fine==1 or mode=="select" or dt>.3 or elapsed<2.: return
	lag=lerpf(lag,dt,.06)
	lag_for=lag_for+dt if lag>.035 else 0.
	if lag_for>3.:
		fine=1
		base_floor.visible=false
		base_copy.visible=true
		floor_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func _process(dt):
	watch_speed(dt)
	dt=min(dt,.08)
	t+=dt
	ride()
	var res=get_viewport_rect().size
	factor=clamp(min(res.x/410.0,res.y/650.0),.68,3.4)
	screen=res/factor
	# 세로 화면은 릴스처럼 인물 가까이, 가로 화면은 거리가 넓게 보이도록 정수 배율을 고른다.
	var pixel=maxi(1,roundi(min(res.x/405.0,res.y/720.0) if res.y>res.x else min(res.x/840.0,res.y/495.0)+.2))
	world_scale=pixel*GRID/factor
	moving=0
	if mode=="walk":
		elapsed+=dt
		if elapsed>chime_at and sound and abs(state.pos.y)<280:
			chime_at=elapsed+38
			audio.hit("train",-6)
		var v=stick
		if v.length()<.12:
			v=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
		if v.length()>.08:
			moving=1
			intro=0.
			reels=false
			hero.side=abs(v.x)>abs(v.y)
			hero.stride+=dt*12*v.length()
			audio.walk(hero.stride)
			if abs(v.x)>.15: face=sign(v.x)
			back=v.y<-.6 and not hero.side
			attempt(Vector2(v.x,0)*dt*218)
			attempt(Vector2(0,v.y)*dt*168)
	if mode=="walk" and absf(state.pos.x)>1290 and t>told_edge:
		told_edge=t+25
		notice("조금만 더 가면 %s!"%Towns.LIST[1-town].name)
	quiet=quiet+dt if mode=="walk" and not moving and joy==-2 else 0.
	if quiet<=0.: reels=false
	self_modulate.a=1.-smoothstep(3.8,5.0,quiet) if mode=="walk" else 1.
	weather.update_scene(dt)
	near=-1
	for i in spots.size():
		if state.pos.distance_to(spots[i])<162 and state.pos.y>=spots[i].y-8: near=i
	var cam_goal=state.pos if mode!="select" else Vector2(611,-149)
	camera=camera.lerp(cam_goal,1-exp(-dt*9))
	# Keep movement in world units. Present a pixel grid independently of the HUD.
	# 원화가 바닥 도트보다 두 배 촘촘하므로 거리 화면도 두 배 크기로 그려 줄인다.
	var extent=Vector2i((res/pixel).ceil())*fine
	if scene_pixels.size!=extent: scene_pixels.size=extent
	view.visible=mode!="select"
	# 시작 3초 줌인. 거리 그림과 날씨, 불빛을 주인공 중심으로 함께 키운다.
	intro=maxf(0.,intro-dt) if mode=="walk" else 0.
	var zoom=1.0+.42*smoothstep(0.,1.,(3.0-intro)/2.4)*smoothstep(0.,.35,intro) if intro>0 else 1.0
	var pivot=screen*Vector2(.5,.63)*factor-Vector2(0,38*world_scale*factor)
	view.position=pivot*(1.-zoom)
	view.scale=Vector2.ONE*pixel*zoom/fine
	view.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	for o in [weather,lamps,life]:
		o.scale=Vector2.ONE*zoom
		o.position=pivot*(1.-zoom)
	scene_pixels.render_target_update_mode=SubViewport.UPDATE_ALWAYS if view.visible else SubViewport.UPDATE_DISABLED
	layer.scale=Vector2.ONE*GRID*fine
	layer.position=((screen*Vector2(.5,.63)-camera*world_scale)*factor/pixel*fine).round()
	base_px=layer.position*pixel/fine/factor
	hero.visible=mode!="select"
	hero.position=state.pos
	for o in obstacles:
		var d=o.position-state.pos
		var width={"shop":162,"tree":98,"station":129,"cart":119,"pole":24,"detail":41,"sign":65,"ladies":70,"keeper":32,"cat":24,"post":18,"npc":32,"stairs":87,"lamp":10}[o.kind]
		var h={"shop":375,"tree":235,"station":204,"cart":243,"pole":281,"detail":110,"sign":114,"ladies":98,"keeper":98,"cat":44,"post":230,"npc":98,"stairs":330,"lamp":104}[o.kind]
		var obscure=mode!="select" and d.y>0 and d.y<h and abs(d.x)<width
		o.modulate.a=move_toward(o.modulate.a,.22 if obscure else 1.0,dt*7)
	# 장미 아치와 터널 지붕이 주인공 얼굴을 덮을 때만 비쳐 보인다.
	for o in arches:
		var d=o.position-state.pos
		var roof=o.data[0].begins_with("tunnel")
		var hide=d.y<230 and absf(d.x)<(140 if roof else 160) and (d.y>84 if roof else d.y>70)
		o.modulate.a=move_toward(o.modulate.a,.26 if hide else 1.0,dt*6)
	hero.coast=move_toward(hero.coast,moving,dt*6.5)
	hero.data=[state.hero,moving,face,back,eat_until>t or (town==0 and near==1 and quiet>=5 and fposmod(quiet,14.)<8.)]
	hero.t=t
	hero.idle=quiet
	hero.cold=weather.season==3 or weather.snow>.1
	hero.umbrella=weather.moisture>.35 and mode!="select"
	if weather.moisture>.02 and weather.moisture<.35 and mode=="walk" and react_until<t: feel(4,.2)
	# 차가 코앞을 지나가면 깜짝 놀란다.
	if mode=="walk" and t>horn_at and absf(state.pos.y)<112:
		for car in traffic:
			var gap=car.position-state.pos
			if absf(gap.y)<34 and gap.x*car.scale.x<0 and absf(gap.x)<130:
				horn_at=t+5
				scares+=1
				audio.hit("honk")
				life.say("빵빵!",car.position+Vector2(0,-84),34,"ff8f7d")
				life.take([14,38,15,26][scares%4],1.7,["헉!!","펑!","…","야아!"][scares%4])
				audio.hit(["boing","zap","fall","roar"][scares%4],-3)
				break
	# 놀란 뒤에는 잠깐 납작해졌다가 돌아온다.
	hero.mood=(react if t<react_until else (18 if react in [14,16] and t<react_until+.14 else -1)) if mode=="walk" else -1
	hero.queue_redraw()
	var beat=int(t*8)!=int((t-dt)*8)
	for i in 6:
		var a=1 if i%2==0 else -1
		var car=traffic[i]
		car.position=Vector2(a*(fposmod(t*154+i*611,3666)-1833),a*61)
		car.scale=Vector2(a,1)
		car.t=t
		car.rain=weather.moisture
		car.dark=night
		if beat: car.queue_redraw()
		car.modulate.a=.44 if (car.position-state.pos).length()<88 else 1.0
	stroll(dt)
	for i in birds.size():
		var bird=birds[i]
		var home=Vector2(122+i*35,311+sin(i*9)*20)
		var target=home+Vector2(sin(t+i)*12,0)
		if home.distance_to(state.pos)<123: target=home+Vector2(80,-125)
		if i>=3:
			var fly=fposmod(t+i*2,18.)
			var perch=Vector2(454+(i-3)*35,-767+sin(PI*(186+(i-3)*35)/576)*42)
			if i==4: perch.y+=912
			target=perch+Vector2(0,-2)
			if fly>7:
				var p=(fly-7.)/11.
				target+=Vector2(sin(p*PI)*424,sin(p*TAU)*155+sin(p*PI)*188)
			bird.flying=fly>7
		else: bird.flying=target.y<240
		var follow=life.parade(i)
		if follow!=null:
			target=follow
			bird.flying=false
		bird.t=t+i
		bird.queue_redraw()
		bird.position=bird.position.lerp(target,min(1,dt*5))
	skyline.position=Vector2(camera.x*.59,-1017)
	update_light(dt)
	life.update(dt)
	audio.update(dt)
	weather.mask_actors()
	queue_redraw()

# 주민은 멈추지 않는다. 간 거리만큼 다리가 움직이고, 앞에 주인공이 있으면 옆으로 비켜 간다.
func stroll(dt):
	for i in folks.size():
		var f=folks[i]
		var way=here.folks[i]
		var w=walkers[i]
		w.x+=way[2]*way[3]*dt
		if absf(w.x)>1800.: w.x=-1790.*signf(w.x)
		w.go+=way[2]*dt
		var gap=state.pos-Vector2(w.x,way[1])
		var close=mode!="select" and absf(gap.x)<120. and absf(gap.y)<34.
		w.side=lerpf(w.side,(-30. if gap.y>=0. else 26.) if close else 0.,1.-exp(-dt*4.))
		f.position=Vector2(w.x,way[1]+w.side)
		f.scale=Vector2(way[3],1)
		f.rain=weather.moisture
		f.t=t
		var step=int(w.go/STRIDE.get(way[0],37.)*8.)%8
		if step!=f.step or f.rain>.1:
			f.step=step
			f.queue_redraw()
	for o in strollers:
		if life.springs.has(o): continue
		var home=o.get_meta("home")
		var pace=t*.34+home.x
		var reach=[62.,96.][int(o.kind=="npc" and o.data[0]==5)]
		var x=home.x+sin(pace)*reach
		var ahead=signf(cos(pace))
		o.position=Vector2(x,home.y)
		o.scale=Vector2(ahead,1)
		var step=int(absf(x-home.x+reach)/(37. if o.kind=="npc" else 9e9)*8.)%8
		if step!=o.step:
			o.step=step
			o.queue_redraw()
# 한 걸음 주기에 나아가는 거리. 뛰는 사람은 넓다.
const STRIDE={4:62.,6:48.,12:66.,13:84.}

func update_light(dt):
	hour=fposmod(14.5+elapsed/10,24)+2 if period==-1 else [11.0,17.0,22.0,19.0][period]
	var i=0
	while i<6 and hour>HOURS[i+1]: i+=1
	var blend=smoothstep(HOURS[i],HOURS[i+1],hour)
	var k=min(1.0,dt*4)
	var target=Color(LIGHT[i]).lerp(Color(LIGHT[i+1]),blend)
	hue=hue.lerp(target,k)
	var filters=[Color("fff8fa"),Color("fafffa"),Color("fffdf8"),Color("f2f7ff")]
	layer.modulate=hue*filters[weather.season]*Color(1.+.05*life.glow,1.+.025*life.glow,1.-.02*life.glow)
	night=lerpf(night,lerpf(NIGHT[i],NIGHT[i+1],blend),k)
	breeze=lerpf(breeze,lerpf(ANGLES[i],ANGLES[i+1],blend),k)
	hero.modulate=Color.WHITE.lerp(Color(2.0,1.9,1.62),night)
	var tick=int(t*6)
	if tick==lighting_tick: return
	lighting_tick=tick
	lights.set_shader_parameter("dusk",night)
	if greens.size()>0 and greens[0].season!=weather.season:
		for g in greens:
			g.season=weather.season
			g.queue_redraw()
	for o in obstacles:
		var d=o.position-camera
		if abs(d.x)>screen.x/world_scale*.5+605 or d.y< -screen.y/world_scale*.64 or d.y>screen.y/world_scale*.38+410: continue
		o.rain=weather.moisture
		o.season=weather.season
		o.powder=weather.snow
		o.local_hour=hour
		o.dark=night
		o.sun=breeze
		o.evening=clampf(1-abs(hour-17)/2.0,0,1)
		o.late=clampf(1-min(abs(hour-2),abs(hour-26))/4,0,1)
		o.t=t
		if o.kind=="pole": o.position.x=o.data[0]+(camera.x-o.data[0])*.014
		o.queue_redraw()

# 전체 폭을 기준으로 자리를 잡고 앞에서부터 shown 글자만 보여 준다.
func part(x,y,s,shown,size):
	var w=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(FONT,Vector2(x-roundf(w/2),y),s.substr(0,shown),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c(K))

# 손으로 그린 듯 둥근 종이. 아래쪽에 도톰한 그림자를 붙인다.
func paper(x,y,w,h,fill,outline=K):
	var r=int(minf(14,h*.42))
	box(x,y+3,w,h,"38283840",0,r)
	box(x,y,w,h,fill,3,r,outline)

func star(x,y,z,col): piece("b_spark",x,y,z*8,c(col))

func hearts(x,y,z): piece("b_heart",x,y+z*2,z*7)

func button(id,x,y,w,h,label,bg=M,fg=W):
	buttons[id]=Rect2(x-w/2,y-h/2,w,h)
	paper(x-w/2,y-h/2,w,h,bg)
	txt(x,y+7,label,19,fg)
# 만화처럼 마음이 배경에 그대로 나온다: 기쁨은 꽃과 빛살, 놀람은 번쩍이는 선, 시무룩은 어두운 줄
func mood_back(e,guest,y,h,u):
	var kind="joy"
	if guest<0: kind={2:"shock",8:"shock",3:"blue",4:"blue",5:"blue",9:"blue",11:"blue"}.get(e,"joy")
	var cols={"joy":["ffc9d6","ffe3ea"],"shock":["ffd23f","fff3b0"],"blue":["93a0c9","a9b5d8"]}[kind]
	draw_rect(Rect2(0,y,u,h),Color(cols[0]))
	if kind=="blue":
		for i in int(u/15)+1: line(i*15,y,i*15,y+h*(.36+.22*sin(i*2.3)),"7682b2",3)
		return
	var mid=Vector2(u*.5-120,y+h*.6)
	var frame=PackedVector2Array([Vector2(0,y),Vector2(u,y),Vector2(u,y+h),Vector2(0,y+h)])
	var spin=floorf(t*(9 if kind=="shock" else 4))*.07
	for i in 16:
		var a=i*TAU/16+spin
		var ray=PackedVector2Array([mid,mid+Vector2.from_angle(a)*u*1.5,mid+Vector2.from_angle(a+.2)*u*1.5])
		for part_ in Geometry2D.intersect_polygons(ray,frame): draw_colored_polygon(part_,Color(cols[1]))
	if kind=="joy":
		for i in 14:
			var q=Vector2(fposmod(i*97.+t*(14+i%4*5),u+40)-20,y+20+fposmod(i*61.,h-44)+sin(t*2+i)*5)
			for k in 5:
				var d=Vector2.from_angle(k*TAU/5+i+t*.6)*(7+i%3*2)
				oval(q.x+d.x,q.y+d.y,6+i%3*2,6+i%3*2,["ff9db4","ffffff","ffe28a"][i%3])
			oval(q.x,q.y,5,5,"ffc04a" if i%3!=2 else "ff9db4")

# 옆 마을로 가는 장면. 종이 막이 닫히고 전철이 지나가면 새 동네다.
func draw_trip(u,v):
	var a=t-trip_at
	var cover=smoothstep(0.,.5,a)*(1.-smoothstep(2.55,3.05,a))
	var next=Towns.LIST[trip_to]
	for side in 2:
		var h=v*.5*cover+1
		var y=0. if side==0 else v-h
		draw_rect(Rect2(0,y,u,h),Color("ffe3a8" if trip_to else "ffd3c2"))
		for i in int(u/34)+2:
			for j in int(h/30)+1: oval(i*34+17*(j%2),(h-12-j*30) if side==0 else y+12+j*30,5,5,"fff4d6")
		box(0,(h-3 if side==0 else y-3),u,6,K)
	if cover<.98: return
	var s=clampf(minf(u/520.,v/430.),.7,1.7)
	var mid=v*.5
	bold(u/2,mid-150*s,"다음 역은",int(26*s),"fffaf0",9)
	bold(u/2,mid-96*s,next.name+"역!",int((62+4*sin(t*9))*s),"ffe08a",18)
	var top=mid-62*s
	box(0,top-6,u,152*s+12,K)
	var span=480*1.24*s*1.0
	var slide=pow(1.-clampf((a-.55)/1.5,0.,1.),2.)*(u+span)*trip_dir
	for i in range(-1,int(u/span)+2): draw_texture_rect_region(ROOM[trip_to],Rect2(i*span,top,span,152*s),Rect2(0,7*124*HD,480*HD,122.5*HD))
	for i in range(-2,int(u/span)+3): draw_texture_rect_region(ROOM[trip_to],Rect2(i*span+slide,top+54*s,span,61*s),Rect2(0,44*HD,480*HD,49*HD))
	for k in 2:
		mood=[16,6][k]
		animal(0,0,k,1.35*s,0,1,false,false,Vector2(u/2+(k*2-1)*62*s,top+(146-absf(sin(t*9+k*1.4))*16)*s)*factor,factor)
	mood=-1
	txt(u/2,mid+128*s,"%s  →  %s"%[Towns.LIST[1-trip_to].name,next.name],int(20*s),"8a5a44")

func _draw():
	buttons.clear()
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
	var u=screen.x
	var v=screen.y
	var cx=u/2
	var cy=v/2
	var base=base_px
	if mode=="trip":
		draw_trip(u,v)
		return
	if mode=="walk" and (quiet>=5. or intro>0.35): return
	if mode=="select":
		var span=max(u,v*1.5)
		draw_texture_rect(Town.SKY,Rect2((u-span)*.5,(v-span/1.5)*.5,span,span/1.5),false)
		for i in 21:
			var x=fposmod(i*143.3+12,u)
			var y=fposmod(i*87.3+24,v*.62)
			if sin(t*2+i)>.25: star(x,y,1 if i%3 else 1.6,"fff6ba")
		for i in 13:
			var x=fposmod(i*87+t*15+sin(i+t)*17,u)
			var y=fposmod(i*153+t*30,v)
			piece("b_leaf",x,y,15,c("ffc77a" if i%2 else "ffe08a"),maxf(.3,absf(cos(t*2+i))))
		var s=min(1.14,min(u/406,v/556))
		draw_set_transform(Vector2(cx,cy)*factor,0,Vector2.ONE*factor*s)
		paper(-108,-244,216,34,K)
		txt(0,-220,"서울 산책   %s   %s역"%[here.number,here.name],17,"ffdf9a")
		bold(0,-140,"타이니 어드벤쳐",50,"ff9a6a",20)
		bold(0,-145,"타이니 어드벤쳐",50,"fffaf0",7,"ff9a6a")
		star(-174,-168,2,"ffd576")
		star(174,-143,2,"ffd576")
		paper(-125,-114,250,38,"412944")
		txt(0,-88,"오늘은 누구랑 걸을까?",18,W)
		for i in 2:
			var x=-89+i*178
			mood=[16,6][i] if fposmod(t+i*2.5,5.)<1.4 else -1
			animal(x,112,i,2.0,0,1,false,false,Vector2(cx,cy)*factor,factor*s)
			paper(x-66,119,132,39,K)
			txt(x,146,["사자","토끼"][i],22,W)
			buttons[["lion","bun"][i]]=Rect2(Vector2(cx,cy)+Vector2(x-82,-38)*s,Vector2(164,211)*s)
		paper(-148,201,296,39,K)
		txt(0,228,"친구를 누르면 산책이 시작돼요",17,W)
		box(-36,249,72,20,K)
		txt(0,264,"v1.8",13,"ffda8c")
		return
	for i in spots.size():
		var q=base+(spots[i]+here.marks[i]+Vector2(0,sin(t*3+i)*4))*world_scale
		if mode!="walk" or i in state.stamps or q.x<14 or q.x>u-14 or q.y<18: continue
		paper(q.x-13,q.y-15,26,30,"ffcf58")
		txt(q.x,q.y+7,"!",19)
	if mode=="album":
		box(0,0,u,v,"22192c90")
		var s=min(1.0,min(u/402,v/570))
		draw_set_transform(Vector2(cx,cy)*factor,0,Vector2.ONE*factor*s)
		paper(-189,-264,378,541,"79a494")
		paper(-186,-269,372,538,W)
		for n in 12:
			oval(-158+n*28,-254,4,5,"916d52")
			line(-159+n*28,-277,-157+n*28,-254,"554b43",4)
		for n in 8: line(-172,-168+n*35,172,-168+n*35,"9dbcc489",1)
		line(-135,-170,-135,81,"dd8572",1.2)
		txt(0,-217,("%s 완주!   "%here.name if state.stamps.size()==spots.size() else "%s 수첩   "%here.name)+"%d / %d"%[state.stamps.size(),spots.size()],25)

		for i in spots.size():
			var y=-155+i*35
			var a=spots[i]-state.pos
			var arrow=["오른쪽","오른쪽 아래","아래","왼쪽 아래","왼쪽","왼쪽 위","위","오른쪽 위"][posmod(roundi(a.angle()*4/PI),8)]
			oval(-151,y+4,5,5,"e19672")
			if i in state.stamps:
				oval(99,y+4,29,16,"fbc9ab36",2,"c45a40")
				oval(99,y+4,26,13,"00000000",1,"c45a40")
			txt(-49,y+10,here.places[i],19)
			txt(99,y+10,"방문" if i in state.stamps else ("도착" if near==i else arrow),18,"c45a40" if i in state.stamps else M)
		button("season",-78,111,148,36,["계절 자동","봄","여름","가을","겨울"][season_pick+1])
		button("weather",78,111,148,36,["날씨 자동","맑음","비","눈"][weather_pick+1])
		txt(0,-190,"(c) OpenStreetMap contributors",13,M)
		button("photo",-78,154,148,36,"풍경만 보기","574365")
		button("reels",78,154,148,36,"릴스 찍기","b34f4a")
		button("time",-78,198,148,36,["자동 시간","낮","노을","밤","저녁 7시"][period+1])
		button("music",78,198,148,36,"소리 켬" if sound else "소리 끔")
		button("switch",-78,241,148,36,"캐릭터 선택","f4c760",K)
		button("close",78,241,148,36,"계속 걷기")
		for k in buttons:
			var r=buttons[k]
			buttons[k]=Rect2(Vector2(cx,cy)+r.position*s,r.size*s)
		return
	paper(15,16,156,54,"fff2c7ee")
	paper(24,24,36,38,here.color)
	txt(42,51,here.badge,21,W)
	txt(112,51,here.name+"역",23)
	# 행복 게이지
	if mode=="walk":
		paper(15,75,156,24,"fff2c7ee")
		hearts(30,80,2)
		box(45,83,116,9,"d9c39a")
		box(45,83,116*life.glow,9,"ee5f78" if life.dance<=0 else ["ee5f78","ffd257","6fb08c"][int(t*6)%3])
	if mode=="talk" and page>=lines.size(): return
	if mode=="talk":
		var width=min(554,u-26)
		var k=state.hero
		var e=here.faces[near][mini(page,1)]
		# 대화 컷인: 단색 띠와 빗금 위에 상반신을 크게 띄운다.
		var pop=1.-pow(1.-clampf((t-talk_at)*5.,0.,1.),3.)
		var top=v-352
		var guest=int((e-100)/2) if e>=100 else -1
		var tint=[["f0b95a","e6a546"],["7dbfa4","6aaf93"]][k] if guest<0 else [["e9a7a0","dd9289"],["e0b27a","d3a066"],["8fc3cc","7cb3bd"],["c6b3d6","b7a1ca"],["bcd09a","aac088"],["f0b48c","e2a077"]][guest]
		box(0,top,u*pop,206,K)
		box(0,top+5,u*pop,196,tint[0])
		if pop>=1.:
			# 가게 안 풍경. 넓은 화면에서는 옆으로 이어 붙인다. 승강장은 빈 선로로 열차가 미끄러져 들어온다.
			var span=480*1.6
			var riding=pow(1.-clampf((t-talk_at-.2)/1.5,0.,1.),2.)*(u+span) if near==0 and page==0 else 0.
			for i in range(-1,2):
				var spot_x=cx-span/2+i*span
				draw_texture_rect_region(ROOM[town],Rect2(spot_x,top+5,span,196),Rect2(0,(7 if riding>0. else near)*124*HD,480*HD,122.5*HD))
			if riding>0.:
				for i in range(-1,3): draw_texture_rect_region(ROOM[town],Rect2(cx-span/2+i*span+riding,top+5+44*1.6,span,49*1.6),Rect2(0,44*HD,480*HD,49*HD))
			draw_rect(Rect2(0,top+5,u,196),Color(c(tint[0]),.3))
			if page==1: mood_back(e,guest,top+5,196.,u)
			for i in int(u/14)+1:
				for j in 3: oval(i*14+7*(j%2),top+190-j*11,4-j,4-j,"fff6dcb0")
		var bob=roundf(absf(sin(t*7))*5) if e in [1,6,10] or (guest>=0 and e%2==1) else (roundf(sin(t*42)*2) if e in [2,8,9] else 0.)
		var bx=cx-width/2+128
		# 말하는 동안 입을 벙긋하고 몸을 까딱인다.
		var mouth=1 if speaking and int(t*9)%2 else 0
		if speaking: bob+=roundf(absf(sin(t*11))*4)
		bx+=roundf(sin(t*5.5)*(4 if speaking else 1.5))
		var cut=Vector2(e*BW,(k+3*mouth)*BH) if guest<0 else Vector2((e-100)*BW,((2+3*mouth) if town==0 else mouth)*BH)
		draw_texture_rect_region(BUST if guest<0 or town==0 else BUST2,Rect2(bx-128-(1.-pop)*180,top+201-259+bob*.0-bob+3,255,259),Rect2(cut,Vector2(BW,BH)))
		box(0,top+201,u*pop,5,K)
		var mark=SOUNDS[e] if guest<0 else ("" if e%2==0 else here.marks2[guest])
		if guest>=0 and pop>=1.:
			paper(u-178 if u<520 else bx+110,top+150,166,32,W)
			txt((u-95) if u<520 else bx+193,top+172,here.keepers[guest],17,"8a4a3c")
		if mark and pop>=1.:
			var mx=minf(bx+178,u-62)
			bold(mx,top+76+sin(t*5)*3,mark,36,"fffaf0",10)
		# 음식과 그림 클로즈업: 둘째 줄에서 위에서 툭 떨어진다.
		if page==1 and near>=1 and v>560:
			var fall=1.-pow(1.-clampf((t-talk_at-.12)*3.4,0.,1.),3.)
			var fw=minf(u-70,300.)
			var fh=fw*124/168
			var fx0=cx-fw/2 if u<560 else cx+20
			var fy0=lerpf(-fh-40,maxf(84,top-fh-96),fall)+(roundf(sin(t*3)*3) if fall>=1 else 0.)
			box(fx0-4,fy0+2,fw+16,fh+16,"2b1c2a50",0,6)
			paper(fx0-8,fy0-8,fw+16,fh+16,"fffaf0")
			draw_texture_rect_region(MEAL[town],Rect2(fx0,fy0,fw,fh),Rect2((near-1)*168*HD,0,168*HD,124*HD))
			if fall>=1:
				var word=here.bites[near-1]
				bold(fx0+fw-46,fy0+22,word,36,"ffe08a",10)
		paper(cx-width/2,v-150,width,130,W)
		if page: hearts(cx+width/2-30,v-164,3)
		txt(cx,v-114,here.places[near],19,"b34732")
		var size=21
		var shown=clampi(int((t-talk_at-.25)*26),0,lines[page].length())
		speaking=shown<lines[page].length()
		if speaking: audio.talk(shown,lines[page],here.voices[guest] if guest>=0 else ["lion","bunny"][k])
		while size>14 and FONT.get_string_size(lines[page],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width-24: size-=1
		part(cx,v-72,lines[page],shown,size)
		txt(cx,v-37,"누르면 다음 이야기" if page==0 else "도장 쾅!    닫기",15,M)
		return
	button("book",u-85,42,142,48,"   수첩 %d/%d"%[state.stamps.size(),spots.size()],"345268e0")
	box(u-139,31,15,21,"ffe7b5",1,2)
	for i in 3: line(u-142,35+6*i,u-136,35+6*i,"c88069",2)
	line(u-131,31,u-131,52,"c88069",1)
	if until>t:
		paper(cx-148,108,296,38,"fff6dbef")
		txt(cx,135,bubble,17)
	var p=origin if joy!=-2 else Vector2(87,v-89)
	oval(p.x,p.y,56,56,"38283838")
	oval(p.x,p.y,52,52,"fffaf0b8")
	for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var tip=p+d*43
		draw_colored_polygon(PackedVector2Array([tip,tip-d*10+d.orthogonal()*8,tip-d*10-d.orthogonal()*8]),c("8a7686"))
	oval(p.x+stick.x*34,p.y+stick.y*34,24,24,K)
	oval(p.x+stick.x*34,p.y+stick.y*34,21,21,"ffd257")
	oval(p.x+stick.x*34-6,p.y+stick.y*34-7,6,5,"fff0b0")
	if near>=0:
		button("act",u-102,v-77,175,57,here.places[near],"ffcd54",K)
	else:
		var i=0
		while i<spots.size() and i in state.stamps: i+=1
		if i<spots.size():
			var d=(spots[i]-state.pos).normalized()
			paper(u-191,v-83,175,43,W)
			txt(u-116,v-55,here.places[i],17)
			var b=Vector2(u-39,v-62)
			draw_colored_polygon(PackedVector2Array([b+d*11,b-d*8+d.orthogonal()*7,b-d*8-d.orthogonal()*7]),c("bd492c"))