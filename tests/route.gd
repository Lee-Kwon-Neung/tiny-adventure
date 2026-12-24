extends SceneTree
var error=false
func _initialize():
	run.call_deferred()
func run():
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
			var atlas=a.ACTORS[sheet].get_image()
			for cell in a.FRAMES[sheet]:
				var area=Rect2(cell[0]*a.HD,cell[1]*a.HD,cell[2]*a.HD,cell[3]*a.HD)
				if atlas.get_region(Rect2i(area)).is_invisible(): error=true
				if not Rect2(Vector2.ZERO,a.ACTORS[sheet].get_size()).encloses(area): error=true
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
		a.free()
		print("Lighting, atlas, direction and stop checks ", "FAIL" if error else "OK")
	quit(1 if error else 0)
