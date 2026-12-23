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
		for v in [Vector2(800,-150),Vector2(398,-150),Vector2(0,-150),Vector2(0,-110),Vector2(-566,-110),Vector2(-566,-140),Vector2(0,-140),Vector2(0,505),Vector2(-305,505),Vector2(559,505)]:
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
		print("hero ",character," stamps ",a.state.stamps," ",a.mode)
		if a.state.stamps.size()!=5 or a.mode!="album": error=true
		for i in 7:
			var hour=a.HOURS[i]
			a.elapsed=fposmod(hour-11,24)*10
			a.update_light(.25)
			if not is_equal_approx(a.hour,float(hour)) or not a.hue.is_equal_approx(Color(a.LIGHT[i])):
				print("Incorrect lighting ",hour)
				error=true
		for sheet in 2:
			for cell in a.FRAMES[sheet]:
				var area=Rect2(cell[0],cell[1],cell[2],cell[3])
				if not Rect2(Vector2.ZERO,a.ACTORS[sheet].get_size()).encloses(area): error=true
		a.mode="walk"
		a.state.pos=Vector2.ZERO
		for dir in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
			a.stick=dir
			a._process(.05)
			if a.hero.side!=(dir.x!=0) or a.back!=(dir==Vector2.UP): error=true
		a.stick=Vector2.ZERO
		for tick in 5: a._process(.05)
		if a.hero.coast!=0: error=true
		a.free()
		print("Lighting, atlas, direction and stop checks ", "FAIL" if error else "OK")
	quit(1 if error else 0)
