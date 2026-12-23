extends "res://ink.gd"
const Town=preload("res://town.gd")
const HOME=Vector2(652,-157)
const PLACES=["대흥역 2번 출구","골목 붕어빵","대흥분식","별빛 편의점","종이꽃 문구"]
const TALES=[
 ["지하철이 지나간다. 발바닥까지 드르륵!","다음엔 저걸 타고 어디까지 가 볼까?"],
 ["아저씨, 꼬리부터 먹어도 돼요?","네가 산 건데, 머리부터 먹든 꼬리부터 먹든!"],
 ["떡볶이 국물에 김밥 한 번 찍어 봐.","…사장님, 여기 김밥 한 줄만 더요."],
 ["의자가 두 개네. 여기 잠깐 앉았다 갈까?","건너편 가게에 불이 하나씩 들어온다."],
 ["그림 한 장에 스티커 하나씩이야.","그럼 나도 그려 줘. 눈은 좀 크게!"]]
var spots=[Vector2(400,-180),Vector2(800,-196),Vector2(-566,-250),Vector2(-305,443),Vector2(559,443)]
var state={"hero":0,"pos":HOME,"stamps":[]}
var layer=Node2D.new()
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
const LIGHT=["626797","ffe7b5","fffef7","fff2da","ffbe98","c395a9","8586a1","626797"]
const NIGHT=[1.0,.08,0.0,0.0,.15,.51,.82,1.0]
const ANGLES=[.2,1.0,.23,-.5,-1.0,-.7,-.24,.2]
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
var audio=AudioStreamPlayer.new()
var chime=AudioStreamPlayer.new()
var chime_at=8.0
var lines=[]
var page=0
var eat_until=0.0
var elapsed=0.0
var period=-1
var night=0.0
var completion=false
var buttons={}
var redraw_acc=1.0
var bubble=""
var until=0.0

func add_item(kind,x,y,data=[]):
	var o=Town.new()
	o.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	o.kind=kind
	o.position=Vector2(x,y)
	o.data=data
	layer.add_child(o)
	if kind in ["shop","tree","station","cart","pole","detail","sign"]: obstacles.append(o)
	return o

func _ready():
	Engine.max_fps=30 # mobile perf: 12fps sheets, 30fps render is enough
	layer.show_behind_parent=true
	layer.y_sort_enabled=true
	add_child(layer)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var ground=add_item("street",0,0)
	ground.z_index=-5
	skyline=add_item("sky",0,-1017)
	skyline.z_index=-4
	add_item("boundary",0,-956).z_index=-3
	for a in [[0,-685,-226,104],[1,1035,446,74],[2,-865,194,114],[3,-945,-221,37],[3,1491,489,37],[5,1074,-209,105],[23,230,-158,96],[23,-682,208,94],[1,559,-216,55],[0,955,838,112],[2,1279,-162,111]]:
		add_item("detail",a[1],a[2],[a[0],a[3]])
	for a in [[-1088,-177,"경의선숲길"],[-118,-295,"서강대 방면"],[170,257,"대흥로"]]:
		add_item("sign",a[0],a[1],[a[2]])
	var signs=["우리세탁","봄날다방","대흥분식","미소약국","은하슈퍼","동네사진관","서울이발","한강빌라","작은책방","별빛 편의점","대흥부동산","종이꽃 문구","대흥목욕탕","달빛빵집","골목극장","필로티 빌라","교정","아파트"]
	var xs=[-1430,-1170,-826,-566,-306,306,559,819,1182,1441]
	for row in 4:
		var y=[-683,-250,443,863][row]
		for i in xs.size():
			var x=xs[i]
			var idx=(i+row*5)%signs.size()
			if row==1: idx=[0,8,1,2,3,4,5,6,7,15][i]
			elif row==2: idx=[12,6,4,7,9,10,11,13,14,3][i]
			elif row==0: idx=[17,7,16,15,8,17,12,13,7,1][i]
			else: idx=[7,0,14,7,8,15,12,13,17,1][i]
			add_item("shop",x,y,[signs[idx],idx])
			blocks.append(Rect2(x-133,y-89,284,103))
	for i in 4:
		var p=[Vector2(-385,-180),spots[0],Vector2(385,231),Vector2(-395,231)][i]
		add_item("station",p.x,p.y,[i+1])
		blocks.append(Rect2(p.x-117,p.y-47,234,53))
	add_item("cart",800,-196)
	blocks.append(Rect2(695,-243,211,53))
	for x in [-1520,-976,-200,204,980,1510]:
		for y in [-623,-163,254,704]:
			add_item("tree",x,y)
			blocks.append(Rect2(x-14,y-10,28,19))
	for y in [-566,346]:
		for i in 6: add_item("pole",i*576-1460,y,[i*576-1460])
	for i in 6:
		traffic.append(add_item("car",0,0,[i]))
		folks.append(add_item("walker",0,0,[i%3]))
	for i in 5: birds.append(add_item("bird",0,0))
	hero=add_item("hero",HOME.x,HOME.y,[0,0,1,false,false])
	add_child(chime)
	chime.stream=preload("res://bell.ogg")
	chime.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	chime.volume_db=-15
	add_child(audio)
	audio.stream=load("res://walk.ogg")
	audio.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
	audio.volume_db=-15
	audio.finished.connect(func(): 
		if sound: audio.play())
	get_window().focus_exited.connect(reset_stick)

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
	notice("산책 시작!  가까운 곳에 들러 봐.")
	if sound and not audio.playing: audio.play()

func visit():
	if near<0: return
	mode="talk"
	reset_stick()
	page=0
	lines=TALES[near].duplicate()
	if near==1: lines[0]="팥 하나, 슈크림 하나요!" if state.hero==0 else "저, 귀 모양으로도 구워 주세요?"
	if near==1 and state.hero==1: lines[1]="그럼 붕어가 토끼가 되잖니!"
	if sound:
		chime.pitch_scale=1.0+near*.08
		chime.play()
	if not near in state.stamps:
		state.stamps.append(near)
		if state.stamps.size()==5: completion=true
	if near==1: eat_until=t+7

func advance():
	page+=1
	if page>=lines.size():
		mode="album" if completion else "walk"
		completion=false

func press(p,id):
	if mode=="talk":
		advance()
		return
	for k in buttons:
		if buttons[k].has_point(p):
			reset_stick()
			match k:
				"lion": choose(0)
				"bun": choose(1)
				"act": visit()
				"book": mode="album"
				"close": mode="walk"
				"switch": mode="select"
				"time": period=(period+2)%4-1
				"music":
					sound=not sound
					if sound: audio.play()
					else:
						audio.stop()
						chime.stop()
			return
	if mode=="walk" and joy==-2:
		joy=id
		origin=p
		if p.distance_to(Vector2(87,screen.y-89))<78:
			origin=Vector2(87,screen.y-89)
			stick=((p-origin)/47).limit_length()

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if mode=="select" and e.keycode in [KEY_1,KEY_2]: choose(int(e.keycode==KEY_2))
		elif e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER]:
			if mode=="talk": advance()
			elif mode=="walk": visit()
		elif e.keycode==KEY_ESCAPE and mode!="select":
			mode="walk"
			reset_stick()
		elif e.keycode==KEY_M and mode=="walk": mode="album"
	if e is InputEventScreenTouch:
		if e.pressed: press(e.position/factor,e.index)
		elif e.index==joy: reset_stick()
	elif e is InputEventScreenDrag and joy==e.index:
		stick=((e.position/factor-origin)/47).limit_length()
	elif e is InputEventMouseButton and e.button_index==1 and e.device!=-1:
		if e.pressed: press(e.position/factor,-1)
		elif joy==-1: reset_stick()
	elif e is InputEventMouseMotion and joy==-1: stick=((e.position/factor-origin)/47).limit_length()

func attempt(v):
	var p=state.pos+v
	if abs(p.x)>1550 or abs(p.y)>922: return
	for b in blocks:
		if b.has_point(p): return
	state.pos=p

func _process(dt):
	dt=min(dt,.08)
	t+=dt
	var res=get_viewport_rect().size
	factor=clamp(min(res.x/410.0,res.y/650.0),.68,1.65)
	screen=res/factor
	world_scale=clamp(min(screen.x/690.0,screen.y/625.0),.79 if screen.y>screen.x else .62,1.09)
	moving=0
	if mode=="walk":
		elapsed+=dt
		if elapsed>chime_at and sound and abs(state.pos.y)<280:
			chime_at=elapsed+38
			chime.pitch_scale=.64
			chime.play()
		var v=stick
		if v.length()<.12:
			v=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
		if v.length()>.08:
			moving=1
			hero.side=abs(v.x)>abs(v.y)
			hero.stride+=dt*12*v.length()
			if abs(v.x)>.15: face=sign(v.x)
			back=v.y<-.6 and not hero.side
			attempt(Vector2(v.x,0)*dt*218)
			attempt(Vector2(0,v.y)*dt*168)
	near=-1
	for i in spots.size():
		if state.pos.distance_to(spots[i])<162 and state.pos.y>=spots[i].y-8: near=i
	var cam_goal=state.pos if mode!="select" else Vector2(611,-149)
	camera=camera.lerp(cam_goal,1-exp(-dt*9))
	layer.scale=Vector2.ONE*world_scale*factor
	layer.position=(screen*Vector2(.5,.63)-camera*world_scale)*factor
	hero.visible=mode!="select"
	hero.position=state.pos
	for o in obstacles:
		var d=o.position-state.pos
		var width={"shop":162,"tree":98,"station":129,"cart":119,"pole":24,"detail":41,"sign":65}[o.kind]
		var h={"shop":375,"tree":235,"station":204,"cart":243,"pole":281,"detail":110,"sign":114}[o.kind]
		var obscure=mode!="select" and d.y>0 and d.y<h and abs(d.x)<width
		o.modulate.a=move_toward(o.modulate.a,.22 if obscure else 1.0,dt*7)
	hero.coast=move_toward(hero.coast,moving,dt*6.5)
	hero.data=[state.hero,moving,face,back,eat_until>t]
	hero.t=t
	# Mobile perf: animation sheets run at 12fps, so cap canvas redraws at 30fps
	# and skip off-screen ambient actors entirely.
	redraw_acc+=dt
	var redraw=redraw_acc>=1.0/30.0
	if redraw: redraw_acc=0.0
	if redraw: hero.queue_redraw()
	var view_half=screen/world_scale*.5+Vector2(260,260)
	for i in 6:
		var a=1 if i%2==0 else -1
		var car=traffic[i]
		car.position=Vector2(a*(fposmod(t*154+i*611,3666)-1833),a*61)
		car.scale.x=a
		car.dark=night
		if redraw and abs(car.position.x-camera.x)<view_half.x and abs(car.position.y-camera.y)<view_half.y+220: car.queue_redraw()
		car.modulate.a=.44 if (car.position-state.pos).length()<88 else 1.0
		var f=folks[i]
		f.position=Vector2(a*(fposmod(t*48+i*593,3558)-1779),[-147,164,-495,562,-157,155][i])
		f.scale.x=a
		f.modulate.a=move_toward(f.modulate.a,.34 if (f.position-state.pos).length()<58 else 1.0,dt*6)
		f.t=t
		if redraw and abs(f.position.x-camera.x)<view_half.x and abs(f.position.y-camera.y)<view_half.y+220: f.queue_redraw()
	for i in birds.size():
		var bird=birds[i]
		var home=Vector2(122+i*35,311+sin(i*9)*20)
		var target=home+Vector2(sin(t+i)*12,0)
		if home.distance_to(state.pos)<123: target=home+Vector2(80,-125)
		bird.position=bird.position.lerp(target,min(1,dt*5))
	skyline.position=Vector2(camera.x*.59,-1017)
	if redraw:
		# Hide off-screen static items so the canvas skips drawing them.
		for o in layer.get_children():
			if o.kind in ["street","sky","boundary","hero","car","walker","bird"]: continue
			o.visible=abs(o.position.x-camera.x)<view_half.x+180 and abs(o.position.y-camera.y)<view_half.y+260
	update_light(dt)
	if redraw: queue_redraw()

func update_light(dt):
	hour=fposmod(9+elapsed/10,24)+2 if period==-1 else [11.0,17.0,22.0][period]
	var i=0
	while i<6 and hour>HOURS[i+1]: i+=1
	var blend=smoothstep(HOURS[i],HOURS[i+1],hour)
	var k=min(1.0,dt*4)
	var target=Color(LIGHT[i]).lerp(Color(LIGHT[i+1]),blend)
	hue=hue.lerp(target,k)
	layer.modulate=hue
	night=lerpf(night,lerpf(NIGHT[i],NIGHT[i+1],blend),k)
	breeze=lerpf(breeze,lerpf(ANGLES[i],ANGLES[i+1],blend),k)
	hero.modulate=Color.WHITE.lerp(Color(1.52,1.48,1.23),night)
	var tick=int(t*3)
	if tick==lighting_tick: return
	lighting_tick=tick
	for o in obstacles:
		var d=o.position-camera
		if abs(d.x)>screen.x/world_scale*.5+340 or d.y< -screen.y/world_scale*.64-60 or d.y>screen.y/world_scale*.38+200: continue
		o.dark=night
		o.sun=breeze
		o.evening=clampf(1-abs(hour-17)/2.0,0,1)
		o.late=clampf(1-min(abs(hour-2),abs(hour-26))/4,0,1)
		o.t=t
		if o.kind=="pole": o.position.x=o.data[0]+(camera.x-o.data[0])*.014
		o.queue_redraw()

func paper(x,y,w,h,fill,outline=K):
	var pts=[x+6,y+1,x+w*.4,y-1,x+w-6,y+1,x+w,y+6,x+w-1,y+h*.54,x+w+1,y+h-6,x+w-5,y+h,x+6,y+h+1,x,y+h-6,x+1,y+5]
	poly(pts,fill,1.45,outline)

func button(id,x,y,w,h,label,bg=M,fg=W):
	buttons[id]=Rect2(x-w/2,y-h/2,w,h)
	box(x-w/2+2,y-h/2+3,w,h,"45352c66",0,8)
	paper(x-w/2,y-h/2,w,h,bg)
	txt(x,y+7,label,19,fg)
func _draw():
	buttons.clear()
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*factor)
	var u=screen.x
	var v=screen.y
	var cx=u/2
	var cy=v/2
	var base=layer.position/factor
	if night>.05 and mode!="select":
		for o in obstacles:
			if o.kind not in ["pole","cart","shop","station"]: continue
			var p=base+o.position*world_scale
			if p.x< -170 or p.x>u+170 or p.y<0 or p.y>v+310: continue
			var lamps=[]
			match o.kind:
				"pole": lamps=[[44,-169,86]]
				"cart": lamps=[[-49,-111,48],[49,-111,48]]
				"station": lamps=[[0,-66,43]]
				"shop":
					var j=o.data[1]
					if j in [0,1,2,3,4,5,6,8,9,10,11,13]:
						var h=Town.FACADES[j][3]
						lamps=[[53 if j%2==0 else -53,-h*.68,42],[0,-h*.44,89]]
						if j==9: lamps.append([0,-40,92])
			for lamp in lamps:
				var at=p+Vector2(lamp[0],lamp[1])*world_scale
				var energy=night*o.modulate.a
				if o.kind=="shop" and o.data[1]!=9: energy*=1-o.late
				for n in range(1,5):
					draw_circle(at,lamp[2]*world_scale*.25*n,Color(1,.74,.29,energy*.11))
				if o.kind in ["cart","pole"]:
					draw_circle(at,4*world_scale,Color(1,.95,.67,energy))
	for i in 4:
		var q=base+(spots[1]+Vector2((-50 if i<2 else -35)+16*(i%2)+sin(t*2+i)*6,-96-fposmod(t*19+i*13,47)))*world_scale
		draw_circle(q,(5+i)*world_scale,Color(1,1,.93,.33))
	for i in 10:
		var a=fposmod(i*157+t*19+sin(t+i)*16,u)
		var b=fposmod(i*87+t*41,v)
		poly([a,b,a-4,b-3,a+sin(i+t)*2,b-7,a+4,b-3],"edb84cad")
	if mode=="select":
		var span=max(u,v*3)
		draw_texture_rect(Town.SKY,Rect2(cx-span*.53,0,span,v),false)
		var s=min(1.15,min(u/412,v/557))
		draw_set_transform(Vector2(cx,cy)*factor,0,Vector2.ONE*factor*s)
		paper(-103,-235,206,34,"fff9e8")
		txt(0,-211,"서울 산책  01  대흥역",20)
		for i in 8: txt(cos(i*PI/4)*4,-136+sin(i*PI/4)*4,"타이니 어드벤쳐",54,W)
		txt(2,-132,"타이니 어드벤쳐",54,"844a35")
		txt(0,-136,"타이니 어드벤쳐",54,"d75036")
		paper(-125,-100,250,40,"ffda79")
		txt(0,-73,"오늘은 누구랑 걸을까?",23)
		for i in 2:
			var x=-90+i*180
			box(x-76,-26,166,213,"44353355",0,8)
			paper(x-82,-32,164,211,W)
			paper(x-73,-23,146,146,["ffdaa5","c3e4d8"][i],"bcab8d")
			poly([x-45,-44,x+44,-40,x+42,-20,x-44,-22],"f6cd84c5")
			for n in 6: line(x-35+n*14,-38,x-40+n*14,-26,"fff2bea8",2)
			animal(x,109,i,.85,0,1,false,false,Vector2(cx,cy)*factor,factor*s)
			txt(x,160,["사자","토끼"][i],30)
			buttons[["lion","bun"][i]]=Rect2(Vector2(cx,cy)+Vector2(x-82,-32)*s,Vector2(164,211)*s)
		paper(-154,206,308,35,"fff9e8")
		txt(0,230,"친구를 누르면 산책이 시작돼요",19)
		box(-30,248,60,21,"534236ac",0,7)
		txt(0,264,"v0.2",14,W)
		return
	for i in spots.size():
		var q=base+(spots[i]-Vector2(0,(186 if i==0 else 209 if i==1 else 67)+sin(t*3+i)*4))*world_scale
		if i in state.stamps: continue
		oval(q.x,q.y,13,13,"ffcf58",2)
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
		for n in 13: line(-172,-170+n*24,172,-170+n*24,"9dbcc456",1)
		line(-135,-170,-135,126,"dd8572",1.2)
		txt(0,-222,"산책 수첩    %d / 5"%state.stamps.size(),28)
		txt(0,-188,"대흥동 한 바퀴, 완주!" if state.stamps.size()==5 else "화살표를 따라 가게 앞에 서 보세요",17,"a14537")
		for i in 5:
			var y=-148+i*48
			var a=spots[i]-state.pos
			var arrow=["오른쪽","오른쪽 아래","아래","왼쪽 아래","왼쪽","왼쪽 위","위","오른쪽 위"][posmod(roundi(a.angle()*4/PI),8)]
			oval(-151,y+4,5,5,"e19672")
			if i in state.stamps:
				oval(99,y+4,29,19,"fbc9ab36",2,"c45a40")
				oval(99,y+4,26,16,"00000000",1,"c45a40")
			txt(-49,y+10,PLACES[i],19)
			txt(99,y+10,"방문" if i in state.stamps else ("도착" if near==i else arrow),18,"c45a40" if i in state.stamps else M)
		txt(0,110,"이동  WASD / 방향키 / 드래그     대화  E",15)
		txt(0,137,"지도 참고  (c) OpenStreetMap contributors",14)
		button("time",-78,175,148,39,["자동 시간","낮","노을","밤"][period+1])
		button("music",78,175,148,39,"소리 켬" if sound else "소리 끔")
		button("switch",-78,225,148,40,"캐릭터 선택","f4c760",K)
		button("close",78,225,148,40,"계속 걷기")
		for k in buttons:
			var r=buttons[k]
			buttons[k]=Rect2(Vector2(cx,cy)+r.position*s,r.size*s)
		return
	paper(15,16,156,54,W)
	oval(42,43,17,17,"a65c28")
	txt(42,51,"6",21,W)
	txt(108,51,"대흥역",25)
	if mode=="talk":
		var width=min(554,u-26)
		paper(cx-width/2,v-150,width,130,W)
		poly([cx-14,v-148,cx-19,v-168,cx+13,v-148],W)
		path([cx-14,v-150,cx-19,v-168,cx+13,v-150],K,1.5)
		var px=cx-width/2+40
		oval(px,v-137,33,33,"ffdb92",1.6)
		var k=state.hero
		var cut=FRAMES[k][1].duplicate()
		cut[3]=int(cut[3]*.665)
		image_cell(ACTORS[k],cut,px,v-115,43 if k else 56,49 if k else 42)
		if page: brush([px+16,v-165,px+17,v-173,px+23,v-170,px+28,v-174,px+30,v-168,px+23,v-160],"dd634f",1)
		txt(cx,v-114,PLACES[near],22,"b34732")
		var size=22
		while size>14 and FONT.get_string_size(lines[page],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width-24: size-=1
		txt(cx,v-72,lines[page],size)
		txt(cx,v-37,"누르면 다음 이야기" if page==0 else "도장 쾅!    닫기",15,M)
		return
	button("book",u-83,42,135,46,"    수첩   %d / 5"%state.stamps.size())
	box(u-139,31,15,21,"ffe7b5",1,2)
	for i in 3: line(u-142,35+6*i,u-136,35+6*i,"c88069",2)
	line(u-131,31,u-131,52,"c88069",1)
	if until>t:
		paper(cx-143,86,286,38,"fff6dbef")
		txt(cx,111,bubble,17)
	var p=origin if joy!=-2 else Vector2(87,v-89)
	oval(p.x,p.y,53,53,"fffcdf7a",2)
	oval(p.x+stick.x*38,p.y+stick.y*38,24,24,"fffae2",2)
	if near>=0:
		button("act",u-102,v-77,175,57,PLACES[near],"ffcd54",K)
	else:
		var i=0
		while i<5 and i in state.stamps: i+=1
		if i<5:
			var d=(spots[i]-state.pos).normalized()
			box(u-191,v-83,175,43,W,2,12)
			txt(u-116,v-55,PLACES[i],17)
			var b=Vector2(u-39,v-62)
			draw_colored_polygon(PackedVector2Array([b+d*11,b-d*8+d.orthogonal()*7,b-d*8-d.orthogonal()*7]),c("bd492c"))
