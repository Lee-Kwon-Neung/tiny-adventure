extends SceneTree
var error=false
func _initialize():
	run.call_deferred()
# 화면에 나올 수 있는 모든 글자가 글꼴에 있는지. 없으면 게임에서 네모로 깨진다.
func glyphs():
	var fonts=[load("res://fonts/Jua.ttf"),load("res://fonts/Extra.ttf")]
	var missing={}
	for f in DirAccess.get_files_at("res://"):
		if not f.ends_with(".gd"): continue
		for row in FileAccess.get_file_as_string("res://"+f).split("\n"):
			for ch in row.split("#")[0]:
				var code=ch.unicode_at(0)
				if code>127 and not fonts[0].has_char(code) and not fonts[1].has_char(code): missing[ch]=f
	if missing.size()>0:
		print("Missing letters ",missing)
		error=true

func go(a,v):
	var diff=v-a.state.pos
	var steps=ceili(diff.length()/4.0)
	for i in steps: a.attempt(diff/steps)
	if v.distance_to(a.state.pos)>1:
		print("blocked ",v," at ",a.state.pos)
		error=true
	a._process(.01)

# 차를 타고 옆 동네에 닿을 때까지. 차 안이 5초 넘게 보이는지도 잰다.
func ride(a,to):
	var seen=0.
	var n=0
	while a.mode=="trip" and n<500:
		a._process(.05)
		if a.trip.covered(): seen+=.05
		n+=1
	if a.town!=to or a.mode!="walk" or seen<5. or a.hero.self_modulate.a<1. or a.life.buddy.self_modulate.a<1. or a.hero.z_index!=0:
		print("Trip failed ",a.town," ",a.mode," ",seen)
		error=true

# 막대를 기울인 채 계단이 끝날 때까지
func climb(a,dir,secs):
	a.stick=dir
	wait(a,secs)
	a.stick=Vector2.ZERO

# 끝까지 걸어도 옆 동네로 가지 않는다. 버스로 먹골에 가서 일곱 곳을 모두 들르고, 지하철로 두 번 오간 뒤 버스로 돌아온다.
func neighbour(a):
	a.life.play_at=1e9
	a.mode="walk"
	a.quiet=0.
	for x in [1540,-1540]:
		a.state.pos=Vector2(x,-135)
		for n in 12: a.attempt(Vector2(4*signf(x),0))
		wait(a,.5)
		if a.mode!="walk" or a.town!=0 or absf(a.state.pos.x)>1552: error=true
	a.state.pos=Vector2(1040,-570)
	climb(a,Vector2(0,-1),4.5)
	if a.climb.kind!="hill" or a.climb.s<1.: error=true
	climb(a,Vector2(0,1),4.5)
	if a.climb.kind!="" or a.state.pos.y< -592 or a.hero.lift!=0.:
		print("Hill stairs ",a.climb.kind," ",a.state.pos)
		error=true
	a.state.pos=Vector2(1216,130)
	wait(a,.1)
	if a.offer!="버스 타기": error=true
	a.take_offer()
	ride(a,1)
	a.state.pos=Vector2(-1500,-135)
	for v in [Vector2(-1500,-135),Vector2(306,-135),Vector2(306,-160),Vector2(306,-135),Vector2(819,-135),Vector2(819,-150),Vector2(819,-135),Vector2(0,-135),Vector2(0,250),Vector2(-395,250),Vector2(0,250),Vector2(0,430),Vector2(0,520),Vector2(-826,520),Vector2(0,520),Vector2(0,745),Vector2(-760,745),Vector2(0,745),Vector2(0,800),Vector2(430,800),Vector2(430,880),Vector2(430,950)]:
		go(a,v)
		if a.near>=0 and not a.near in a.state.stamps:
			a.visit()
			for n in 4:
				a._process(.05)
				a.advance()
			for n in 5:
				if a.mode=="talk": a.advance()
	print("mokgol stamps ",a.state.stamps," ",a.mode)
	if a.state.stamps.size()!=7 or a.mode!="album": error=true
	a.mode="walk"
	for o in a.obstacles+a.life.things+a.folks+a.traffic:
		for n in 3: a.life.respond(a.life.key_of(o),o,o.position+Vector2(0,-20))
		if a.life.key_of(o)!="shop" and not a.life.REACT.has(a.life.key_of(o)):
			print("No reaction ",a.life.key_of(o))
			error=true
	# 주민이 1분 동안 한 번도 멈추지 않는지
	var last=[]
	for f in a.folks: last.append(f.position.x)
	for n in 1200:
		a.quiet=0.
		a._process(.05)
		for i in a.folks.size():
			if absf(a.folks[i].position.x-last[i])<.5:
				print("Walker stopped ",i)
				error=true
			last[i]=a.folks[i].position.x
	under(a)
	a.state.pos=Vector2(-1080,-135)
	wait(a,.1)
	a.take_offer()
	ride(a,0)
	if a.state.stamps.size()!=a.spots.size(): error=true
	print("Neighbour town ","FAIL" if error else "OK")

func wait(a,secs):
	for n in int(secs/.05): a._process(.05)

# 출구로 걸어 들어가 개찰구를 지나 승강장까지 내려가고, 전철로 옆 동네에 갔다가 돌아와 밖으로 나온다.
func under(a):
	for trip in 2:
		var exit=a.obstacles.filter(func(o): return o.kind=="station")[1]
		a.state.pos=exit.position+Vector2(0,30)
		for n in 12: a.attempt(Vector2(0,-4))
		wait(a,6.)
		if a.climb.kind!="" or not a.indoor or a.obstacles.size()>12:
			print("Did not enter station ",a.town)
			error=true
		a.audio.party=0.
		if a.audio.pick()!="metro": error=true
		for o in a.life.things+a.obstacles:
			for n in 2: a.life.respond(a.life.key_of(o),o,o.position)
			if not a.life.REACT.has(a.life.key_of(o)):
				print("No reaction ",a.life.key_of(o))
				error=true
		for v in [Vector2(-420,20),Vector2(-300,20),Vector2(384,20)]: go(a,v)
		climb(a,Vector2(1,0),4.)
		if a.climb.kind!="" or a.state.pos.y<370:
			print("Stairs down ",a.climb.kind," ",a.state.pos)
			error=true
		for v in [Vector2(730,410),Vector2(108,410),Vector2(108,340)]: go(a,v)
		var from=a.town
		var n=0
		while a.mode=="walk" and n<400:
			a._process(.05)
			a.attempt(Vector2(0,-4))
			n+=1
		if a.mode!="trip":
			print("Could not board ",a.state.pos)
			error=true
		ride(a,1-from)
		if not a.indoor: error=true
		for v in [Vector2(108,410),Vector2(740,410),Vector2(740,380)]: go(a,v)
		climb(a,Vector2(-1,0),4.)
		if a.climb.kind!="" or a.state.pos.y>60:
			print("Stairs up ",a.climb.kind," ",a.state.pos)
			error=true
		for v in [Vector2(-300,20),Vector2(-600,20)]: go(a,v)
		climb(a,Vector2(-1,0),3.)
		wait(a,2.5)
		if a.indoor or a.mode!="walk" or a.climb.kind!="":
			print("Did not leave station")
			error=true
	print("Subway ","FAIL" if error else "OK")

# 우리 집: 물건을 모두 얻어 놓고, 모든 물건으로 모든 놀이를 끝까지 해 본다.
func act(n,name,args):
	n.token+=1
	n.busy=true
	n.using.clear()
	n.flying=null
	for g in n.two: n.calm(g)
	var my=n.token
	var over=[false]
	var play=func():
		await n.callv(name,args+[my])
		over[0]=true
	play.call()
	var steps=0
	while not over[0] and steps<1400:
		n.game._process(.05)
		steps+=1
		for g in n.two:
			if g.x<20. or g.x>400. or g.y<0. or g.y>132.:
				print("Left the room ",name," ",args," ",g.x," ",g.y)
				error=true
				return
	if not over[0]:
		print("Play never ends ",name," ",args)
		error=true

func fail(what):
	print("Home check: ",what)
	error=true

# 토비: 부르기 다섯 가지, 혼자 놀기 전부, 만지기, 산책 나가서 드러눕고 다시 집에 오기
func toby(a):
	var n=a.nest
	var b=a.toby
	for k in b.LINES:
		if b.LINES[k].is_empty(): fail("toby line "+k)
	for k in ["snack","ball","bath","brush"]:
		b.command(k)
		wait(a,26.)
		if b.washing or b.brushing or b.ball!=null: fail("toby stuck "+k)
	for k in ["wander","talk","tail","sock","belly_","doze","door","bow_","window","between","sing","chew","follow","beg_","sofa_"]:
		var my=b.start()
		var over=[false]
		var play=func():
			await b.call(k,my)
			over[0]=true
		play.call()
		wait(a,40.)
		if not over[0]: fail("toby never ends "+k)
		b.rest(b.token)
		if b.x<20 or b.x>n.RW-20 or b.y<0 or b.y>n.FD: fail("toby outside "+k)
	for p in [-44.,-30.,-8.]:
		b.touch(b.here_()*n.hs+Vector2(0,p*n.hs))
		wait(a,1.)
	# 놀아 주는 도중에 다른 단추를 연달아 눌러도 멈추지 않는다
	for k in ["bath","snack","ball","brush","bath","brush"]:
		b.command(k)
		wait(a,rand_range_(.2,3.))
	wait(a,20.)
	if b.washing or b.brushing: fail("toby stuck after mashing")
	n.busy=false
	b.command("walk")
	wait(a,9.)
	if a.mode!="walk" or not b.out or not b.item.visible: fail("toby walk")
	for k in 60:
		var way=Vector2(3 if k%20<10 else -3,0)
		for i in 10:
			a.attempt(way)
			a._process(.05)
		if b.pos.distance_to(a.state.pos)>300.: fail("toby lost")
	for k in ["flop","sniff","beg","pee"]:
		b.act(k,1.)
		wait(a,1.5)
	b.poke()
	wait(a,3.)
	a.state.pos=a.PORCH
	b.pos=a.PORCH
	b.refused=false
	n.enter()
	if n.on: fail("toby should refuse once")
	wait(a,8.)
	if not n.on or b.out: fail("toby home again")
	if a.worn!="": fail("indoor clothes")
	wait(a,4.)
	# 비, 눈, 더위와 콩이 수다
	n.tapped("out")
	wait(a,4.)
	b.begin_walk()
	b.pos=a.state.pos
	a.season_pick=2
	a.weather_pick=1
	quick(a,9.)
	var pools=a.weather.wetland[2].get_meta("near",[])
	if pools.is_empty() or a.weather.depth_at(pools[0][0])<.8 or a.weather.depth_at(Vector2(9000,9000))!=0.: fail("pool edges")
	if a.hero.damp_fur<.95: fail("rain on coat")
	if a.weather.soak<.8 or not a.weather.wetland[2].visible or b.dressed("walk")!="coat_walk": fail("rain")
	a.weather_pick=0
	quick(a,5.)
	if a.weather.soak<.3 or not a.scene_pixels.transparent_bg: fail("puddle stays")
	# 느린 휴대폰에서는 물웅덩이와 앞쪽 가지가 저절로 꺼진다
	a.fine=1
	a._process(.05)
	if a.weather.wetland[2].visible or a.scene_pixels.transparent_bg: fail("slow phone")
	a.season_pick=3
	a.weather_pick=2
	wait(a,16.)
	for i in 180:
		a.attempt(Vector2(-3 if i%90<45 else 3,0))
		a._process(.05)
	if a.hero.snow_cap<.95 or a.hero.damp_fur>.01: fail("snow on coat")
	if a.weather.cover<.8 or a.weather.prints.size()<6 or not a.weather.prints.any(func(q): return q[2]==1): fail("snow prints")
	# 겨울에는 겨울옷, 여름에는 여름옷으로 갈아입고 그림 크기는 같아야 한다
	if a.worn!="_w" or a.CAST.get_size()!=load("res://toon/cast.png").get_size() or a.MOVE.get_size()!=load("res://toon/move.png").get_size() or a.BUST.get_size()!=load("res://toon/bust.png").get_size(): fail("winter clothes")
	a.weather_pick=0
	a.season_pick=1
	wait(a,60.)
	if a.worn!="_s" or a.hero.snow_cap>.01: fail("summer clothes")
	# 가게마다 유리창 자리가 건물 안에 있다
	for j in a.Cells.PANES:
		var p=a.Cells.PANES[j]
		var s=a.Cells.AT["shop%d"%j]
		if p[2]<60. or p[3]<30. or absf(p[0])*2.>s[2]/a.FINE+4. or -p[1]>s[3]/a.FINE: fail("pane %d"%j)
	if a.weather.cover>0. or a.weather.soak>0. or a.scene_pixels.transparent_bg or a.view.material!=a.weather.plain: fail("dry again")
	for f in a.obstacles:
		if f.kind=="npc" and f.data[0]==5:
			a.state.pos=f.position+Vector2(-70,20)
			b.pos=a.state.pos
			b.doing=""
			b.gossip(f)
			wait(a,2.)
			if b.doing!="chat": fail("chat")
			wait(a,14.)
	a.season_pick=-1
	a.weather_pick=-1
	b.refused=true
	a.state.pos=a.PORCH
	n.enter()
	wait(a,6.)
	# 두고 나가기
	n.tapped("out")
	wait(a,4.)
	if a.mode!="walk" or b.item.visible: fail("toby left at home")
	print("Toby OK")

func toby_home(a):
	if not a.nest.on:
		a.state.pos=a.PORCH
		a.nest.enter()
		wait(a,5.)
	toby(a)

# 빠른 기기처럼 초당 50장으로 돌린다
func quick(a,secs):
	a.fine=2
	a.lag=0.
	for n in int(secs/.02): a._process(.02)

func rand_range_(p,q): return randf_range(p,q)

func home(a):
	var n=a.nest
	a.mode="walk"
	a.state.pos=a.PORCH
	wait(a,1.2)
	if a.offer!="우리 집 들어가기":
		print("No door ",a.offer)
		error=true
	a.take_offer()
	wait(a,6.)
	if a.mode!="home" or not n.on or a.view.visible: fail('a.mode!="home"')
	for id in n.ITEMS:
		if not n.USE.has(id): fail("not n.USE.has(id)")
		if not n.owned.has(id): n.gain(id)
		if n.owned[id]==null: n.auto_place(id)
		if n.owned[id]==null or not a.audio.Index.AT.has(n.USE[id][5]): fail("n.owned[id]==null")
	# 물건을 얻는 길이 모두 있는지
	var ways=n.START.keys()+n.GIFT[0]+n.GIFT[1]+n.FIND.values()+["disco"]
	for id in n.ITEMS:
		if ways.count(id)!=1:
			print("No single way to get ",id)
			error=true
	var A=n.two[0]
	var B=n.two[1]
	for id in n.ITEMS:
		for style in ["style_together","style_grab","style_prank","style_boast","style_doze","style_late"]: act(n,style,[A,B,id] if style!="style_late" else [B,A,id])
		if n.has_method("own_"+id):
			for q in 2: act(n,"own_"+id,[A,B,id] if q else [B,A,id])
	for name in ["free_janken","free_roll","free_tag","free_stare","free_dance"]: act(n,name,[A,B])
	n.token+=1
	n.busy=false
	wait(a,60.)
	# 불 끄고 자기, 몰래 먹기
	n.tapped("dark")
	wait(a,30.)
	if not n.dark or a.audio.pick()!="night": fail("not n.dark")
	act(n,"snack",[])
	n.tapped("dark")
	n.busy=false
	wait(a,3.)
	# 들었다 놓기
	var g=n.two[0]
	# 점프하는 높이를 따르고 토비와 사람이 겹칠 때는 가리지 않은 곳을 누른다.
	var p=n.spot(g.r,g.x,g.y-g.up-30.)*n.hs
	for h in [30.,66.,81.,12.]:
		var point=n.spot(g.r,g.x,g.y-g.up-h)*n.hs
		if not a.toby.hit(point) and n.who_at(point)!=null:
			p=point
			break
	n.down(p)
	if n.grab!=null: g=n.grab      # 둘이 겹쳐 있으면 앞에 있는 쪽이 잡힌다
	n.move(p+Vector2(0,-60)*n.hs)
	wait(a,.3)
	if not g.held or g.up<20.: fail("not g.held")
	n.up(p)
	wait(a,2.)
	if g.held or g.up>25.: fail("g.held")
	# 꾸미기: 끌어서 놓고, 상자로 되돌리고, 벽지 바꾸기
	n.tapped("deco")
	for id in ["sofa","clock"]:
		var c=n.at_item(id)*n.hs+Vector2(0,-20 if id=="sofa" else 0)*n.hs
		n.drag=id
		n.press_at=-9.
		n.up(n.org[1]+Vector2(200,250 if id=="sofa" else 90)*n.hs)
		if n.owned[id]==null or n.owned[id][0]!=1 or c==Vector2.ZERO: fail("n.owned[id]==null")
	n.drag="sofa"
	n.press_at=-9.
	n.up(Vector2(a.screen.x/2,a.screen.y-60))
	if n.owned["sofa"]!=null: fail('n.owned["sofa"]!=null')
	n.tapped("wall0")
	if n.papers[0][0]!=1: fail("n.papers[0][0]!=1")
	n.tapped("done")
	wait(a,2.)
	n.leave()
	wait(a,2.)
	if a.mode!="walk" or n.on or not a.view.visible or not a.weather.visible or a.state.pos!=a.PORCH: fail('a.mode!="walk"')
	# 처음 서는 자리에서 빌라까지 걸어서 갈 수 있는지
	a.state.pos=a.HOME
	for q in [Vector2(0,-140),Vector2(0,-590),Vector2(-1430,-590),a.PORCH]: go(a,q)
	# 나온 자리에서 정말 걸을 수 있는지
	for b in a.blocks:
		if b.has_point(a.PORCH): fail("PORCH in a wall")
	for d in [Vector2(1,0),Vector2(-1,0),Vector2(0,1)]:
		a.state.pos=a.PORCH
		a.stick=d
		wait(a,.6)
		a.stick=Vector2.ZERO
		if a.state.pos.distance_to(a.PORCH)<(20. if d.x<0 else 60.): fail("stuck at the door")
	# 평소에는 걷고, Shift나 뛰기 단추로만 뛴다
	var went=[]
	for how in 3:
		a.state.pos=Vector2(-300,-110)
		a.pace=1.
		a.run_on=how==1
		var e=InputEventKey.new()
		e.keycode=KEY_SHIFT
		e.pressed=how==2
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		a.stick=Vector2(1,0)
		wait(a,2.)
		went.append(a.state.pos.x+300.)
		a.stick=Vector2.ZERO
		wait(a,.5)
	a.run_on=false
	var off=InputEventKey.new()
	off.keycode=KEY_SHIFT
	Input.parse_input_event(off)
	Input.flush_buffered_events()
	if absf(went[0]-436.)>12. or went[1]<580. or went[2]<580.:
		print(went)
		fail("walk and run")
	# 벽 안에 놓여도 빠져나온다
	a.state.pos=Vector2(505,-222)
	a.stick=Vector2(0,1)
	wait(a,1.)
	a.stick=Vector2.ZERO
	if a.state.pos.y<-160: fail("stuck in a wall")
	a.state.pos=a.PORCH
	print("Home ",n.owned.size()," things ","FAIL" if error else "OK")

# 골목식당: 두 동네 어디서든 문 앞에 서서 들어가고, 상어가 설거지하고, 밥을 먹고, 나와서 바로 걷는다.
func diner(a):
	var n=a.diner
	var doors=a.obstacles.filter(func(o): return o.kind=="shop" and int(o.data[1])==a.DINER)
	if doors.is_empty(): fail("no diner in town "+str(a.town))
	for o in doors:
		a.mode="walk"
		a.indoor=false
		a.climb.kind=""
		a.state.pos=o.position+Vector2(-31,100)
		for i in 40: a.attempt(Vector2(0,-4))
		if a.find_offer()!="골목식당 들어가기": fail("diner door "+str(o.position)+str(a.state.pos)+a.find_offer())
	a.iris_at=-9.
	a.offer="골목식당 들어가기"
	a.take_offer()
	wait(a,1.2)
	if a.mode!="diner" or not n.on: fail("diner enter")
	a.press(a.screen*Vector2(.5,.99),0)
	a.release(a.screen*Vector2(.5,.99))
	var plates=n.clean
	for i in 5: n.pile()
	if n.act!="panic": fail("plate stack")
	wait(a,4.)
	if n.nose!=2 or n.clean<=plates: fail("plates to shelf")
	var stage=[]
	for i in 700:
		wait(a,.1)
		if not n.food in stage: stage.append(n.food)
		if stage.size()==4: break
	if stage.size()!=4: fail("meal "+str(stage))
	n.dirty=0
	n.act_until=0.
	for i in 300:
		wait(a,.1)
		if n.dirty>=6: break
	if n.dirty<6: fail("no more dishes")
	n.live()
	wait(a,9.)
	var from=a.state.pos
	a.iris_at=-9.
	n.leave()
	wait(a,1.4)
	if a.mode!="walk" or n.on or n.sheet!=null: fail("diner leave")
	for d in [Vector2(20,0),Vector2(-20,0),Vector2(0,20)]:
		var p=a.state.pos
		a.attempt(d)
		if a.state.pos==p: fail("stuck at diner "+str(d))
	a.state.pos=from
	print("Diner OK")

func run():
	root.size=Vector2i(780,1688)
	glyphs()
	for character in [0,1]:
		var a=load("res://street.tscn").instantiate()
		root.add_child(a)
		a.sound=false
		a.choose(character)
		for v in [Vector2(800,-150),Vector2(398,-150),Vector2(0,-150),Vector2(0,-110),Vector2(-566,-110),Vector2(-566,-140),Vector2(0,-140),Vector2(0,505),Vector2(-305,505),Vector2(559,505),Vector2(0,505),Vector2(0,845),Vector2(-430,845),Vector2(0,845),Vector2(0,-60),Vector2(1010,-60),Vector2(1010,-526)]:
			var diff=v-a.state.pos
			var steps=ceili(diff.length()/4.0)
			for i in steps:
				a.attempt(diff/steps)
			if v.distance_to(a.state.pos)>1:
				print("blocked ",v," at ",a.state.pos)
				error=true
			a._process(.01)
			if a.near>=0:
				a.visit()
				a.advance()
				a.advance()
				a.advance()
				if a.mode!="talk": error=true
				a.advance()
		print("hero ",character," stamps ",a.state.stamps," ",a.mode)
		if a.state.stamps.size()!=a.spots.size() or a.mode!="album": error=true
		for i in 7:
			var hour=a.HOURS[i]
			a.elapsed=fposmod(hour-16.5,24)*10
			a.update_light(.25)
			if not is_equal_approx(a.hour,float(hour)) or not a.hue.is_equal_approx(Color(a.LIGHT[i])):
				print("Incorrect lighting ",hour)
				error=true
		for sheet in 2:
			if a.FRAMES[sheet].size()!=30: error=true
			var atlas=a.CAST.get_image()
			for cell in a.FRAMES[sheet]:
				var area=Rect2(cell[0]*a.HD,cell[1]*a.HD,cell[2]*a.HD,cell[3]*a.HD)
				if atlas.get_region(Rect2i(area)).is_invisible(): error=true
				if not Rect2(Vector2.ZERO,a.CAST.get_size()).encloses(area): error=true
		# 표정과 생활 동작 19컷, 주인공과 가게 주인 컷인이 비어 있지 않은지
		var poses=a.CAST.get_image()
		for i in 19:
			var p=a.pose_cell(character,i)
			if poses.get_region(Rect2i(p[0]*a.HD,p[1]*a.HD,p[2]*a.HD,p[3]*a.HD)).is_invisible(): error=true
		for i in 12:
			if a.BUST.get_image().get_region(Rect2i(i*a.BW,(character+3)*a.BH,a.BW,a.BH)).is_invisible(): error=true
		for i in 12:
			if a.BUST.get_image().get_region(Rect2i(i*a.BW,5*a.BH,a.BW,a.BH)).is_invisible(): error=true
		for i in 8:
			if a.ROOMS.get_height()<(i+1)*124*a.HD: error=true
		if a.FOOD.get_width()!=1008*a.HD: error=true
		# 장면마다 맞는 곡이 골라지고 모든 소리 파일이 열리는지
		var kept=a.mode
		a.audio.party=0.
		var place=a.near
		for scene in [["select",-1,0.,0.,"title"],["walk",-1,0.,0.,"day"],["walk",-1,1.,0.,"night"],["walk",-1,1.,1.,"rain"],["talk",2,0.,0.,"shop"],["talk",0,0.,0.,"day"]]:
			a.mode=scene[0]
			a.near=scene[1]
			a.night=scene[2]
			a.weather.moisture=scene[3]
			if a.audio.pick()!=scene[4]:
				print("Wrong music ",scene," ",a.audio.pick())
				error=true
		a.audio.party=1.
		if a.audio.pick()!="finish": error=true
		a.audio.party=0.
		a.mode=kept
		a.near=place
		a.night=0.
		a.weather.moisture=0.
		for f in a.audio.Index.AT:
			if a.audio.clip(f).get_length()<.03: error=true
		# 만질 수 있는 것을 모두 네 번씩 눌러 보고, 콩트 여덟 편과 춤을 끝까지 돌린다.
		a.mode="walk"
		var life=a.life
		var kinds={}
		for o in a.obstacles+life.things+a.folks+a.traffic+a.birds+[a.hero,life.buddy]:
			for n in 4: life.respond(life.key_of(o),o,o.position+Vector2(0,-20))
			kinds[life.key_of(o)]=1
			if life.key_of(o)!="shop" and not life.REACT.has(life.key_of(o)):
				print("No reaction ",life.key_of(o))
				error=true
		for table in life.REACT.values():
			for row in table:
				if not a.audio.Index.AT.has(row[1]): 
					print("No sound ",row[1])
					error=true
		for row in life.SHOP.values():
			for n in [1,4]:
				if not a.audio.Index.AT.has(row[n]):
					print("No sound ",row[n])
					error=true
		if kinds.size()<40: error=true
		life.play_at=1e9
		for n in 200: a._process(.05)
		if life.springs.size()>0: error=true
		for n in life.SKITS:
			life.dance=0.
			a.state.pos=a.HOME
			life.start_skit(n)
			for q in 400:
				a.quiet=7.
				a._process(.05)
				if life.skit!=n: break
			if life.skit==n:
				print("Skit never ends ",n)
				error=true
		# 저절로 노는 동네를 1분 돌린다.
		life.play_at=0.
		life.skit=-1
		life.skit_rest=99.
		a.quiet=3.
		for n in 1200:
			a.quiet=maxf(a.quiet,3.)
			a._process(.05)
		life.play_at=1e9
		life.joy=100.
		life.party()
		for n in 380: a._process(.05)
		if life.dance>0 or life.joy>60 or a.obstacles[0].scale!=Vector2.ONE: error=true
		if a.audio.layers.stream_count!=3: error=true
		print("reactions ",kinds.size()," skits ",life.SKITS)
		a.mode="walk"
		a.start_reels()
		if not a.reels or a.intro<=0: error=true
		a.press(Vector2(200,20),0)
		a.reset_stick()
		if a.reels or a.intro>0 or a.mode!="walk": error=true
		a.state.pos=Vector2.ZERO
		for dir in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
			a.stick=dir
			a._process(.05)
			if a.hero.side!=(dir.x!=0) or a.back!=(dir==Vector2.UP): error=true
		a.stick=Vector2.ZERO
		for tick in 5: a._process(.05)
		if a.hero.coast!=0: error=true
		for season in 4:
			a.season_pick=season
			a.weather.update_scene(.1)
			if a.weather.season!=season: error=true
		a.season_pick=-1
		for n in 4:
			a.elapsed=n*120+22+(n%2)*40
			a.weather.update_scene(2.)
			if a.weather.season!=(n+2)%4: error=true
			if a.weather.season==3:
				if a.weather.snow<.99: error=true
			elif a.weather.moisture<.99: error=true
		a.weather_pick=0
		for i in 40: a.weather.update_scene(.05)
		if a.weather.afterglow<=0 or a.weather.moisture>0: error=true
		a.quiet=5.1
		a._process(.02)
		if a.self_modulate.a!=0.: error=true
		a.press(Vector2(90,100),0)
		a.reset_stick()
		a._process(.02)
		if a.self_modulate.a<.99 or a.mode!="walk": error=true
		a.period=3
		a.update_light(.25)
		if a.hour!=19.: error=true
		print("Seasons, rain clearing, idle HUD, 19h ", "FAIL" if error else "OK")
		home(a)
		toby_home(a)
		diner(a)
		neighbour(a)
		for tag in ["","_s","_w"]:
			a.dress_now(tag)
			if a.MOVE.get_size()!=Vector2(a.CW*20,a.CH*24)*a.HD: fail("movement sheet "+tag)
			if a.BUST.get_height()!=12*a.BH or a.BUST2.get_height()!=4*a.BH: fail("speech sheet "+tag)
			var suit=["","_s","_w"].find(tag)
			if a.gesture_rect(1,3,11)!=[11*a.CW,(suit*8+7)*a.CH,a.CW,a.CH]: fail("gesture bounds "+tag)
		if a.ACTING.get_size()!=Vector2(1728,4032): fail("acting sheet")
		if a.Town.Places.SHEET.get_size()!=Vector2(3072,1728): fail("neighborhood sheet")
		if a.Town.StreetArt.SHEET.get_size()!=Vector2(3072,1296): fail("street life sheet")
		if a.move_rect(1,6,47)!=[19*a.CW,23*a.CH,a.CW,a.CH]: fail("last settle frame")
		var origin_phase=a.hero.step_cycle
		a.hero.step_cycle=0.
		a.hero.footstep(Vector2.ZERO)
		if a.hero.gait()!=0.: fail("feet moving against a wall")
		a.hero.footstep(Vector2(19.,0.))
		if not is_equal_approx(a.hero.gait(),.25): fail("contact phase")
		a.hero.step_cycle=0.
		a.hero.footstep(Vector2(16.5,0.),1)
		if not is_equal_approx(a.hero.gait(),.25): fail("bunny foot contact")
		a.hero.step_cycle=origin_phase
		if a.move_rect(1,5,31)!=[11*a.CW,21*a.CH,a.CW,a.CH]: fail("last diagonal")
		for i in 4:
			if a.speech_shape(" 아우이".unicode_at(i))!=i: fail("speech "+str(i))
		a.mode="walk"
		a.life.play_at=1e9
		a.state.pos=Vector2.ZERO
		for d in [Vector2(1,1),Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,0)]:
			a.stick=d.normalized()
			a._process(.04)
			if a.hero.angle_walk!=int(d.y) or a.face!=int(d.x): fail("direction "+str(d))
		# 집에서 시작된 비동기 연기가 다음 실내 프레임을 기다리는 동안 테스트 장면을 지우지 않는다.
		a.nest.token+=1
		a.toby.token+=1
		a.nest.ticked.emit()
		a.diner.token+=1
		a.diner.ticked.emit()
		a.free()
		print("Lighting, atlas, direction and stop checks ", "FAIL" if error else "OK")
	await process_frame
	quit(1 if error else 0)
