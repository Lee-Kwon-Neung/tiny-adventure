extends "res://ink.gd"
# 화면 맨 위 만화 효과: 집중선, 효과 글자, 감정 표시, 릴스 자막 여백
var game
var seen=false

func _process(_dt):
	var busy=game.fx_until>game.t or game.reels or game.react_until>game.t or game.intro>0
	if busy or seen: queue_redraw()
	seen=busy

func outlined(x,y,s,size,col):
	for d in [Vector2(-3,0),Vector2(3,0),Vector2(0,-3),Vector2(0,4),Vector2(-2,-2),Vector2(2,-2),Vector2(-2,3),Vector2(2,3)]: txt(x+d.x,y+d.y,s,size,K)
	txt(x,y,s,size,col)

func focus_lines(u,v,at,power):
	# 네 박자마다 자리를 바꾸는 삼각형 집중선. 한 번에 묶어 그린다.
	var rng=RandomNumberGenerator.new()
	rng.seed=int(game.t*12)
	var far=Vector2(u,v).length()
	var pts=PackedVector2Array()
	var cols=PackedColorArray()
	for i in 34:
		var a=TAU*i/34.+rng.randf_range(-.06,.06)
		var wide=rng.randf_range(.012,.034)
		var near_r=minf(u,v)*rng.randf_range(.42,.56)
		var dir=Vector2.from_angle(a)
		pts.append_array([at+dir*near_r,at+Vector2.from_angle(a-wide)*far,at+Vector2.from_angle(a+wide)*far])
		for n in 3: cols.append(Color(1,.98,.92,power))
	var idx=PackedInt32Array(range(pts.size()))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),idx,pts,cols)

func _draw():
	if not game or game.mode=="select": return
	t=game.t
	var u=game.screen.x
	var v=game.screen.y
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	var head=Vector2(u*.5,v*.63-62*game.world_scale)
	if game.reels:
		# 위 14%, 아래 20%는 자막과 버튼이 겹치는 자리라 비워 둔다.
		draw_rect(Rect2(0,0,u,v*.14),Color("191316"))
		draw_rect(Rect2(0,v*.8,u,v*.2),Color("191316"))
	var left=game.fx_until-t
	if left>0:
		if game.mode!="talk": focus_lines(u,v,head,minf(.85,left*2.2))
		var pop=1.+maxf(0.,1.-(t-(game.fx_until-1.1))*7.)*.5 if game.fx=="두둥!" else 1.
		var y=v*.2 if game.mode=="talk" else head.y-90
		outlined(u*.5+roundf(sin(t*50)*2),y,game.fx,int(54*pop),"ffe08a" if game.fx!="빵!" else "ff8f7d")
	if game.react_until>t and game.mode=="walk" and game.intro<=0:
		var p=head+Vector2(38,-14)*game.world_scale
		match game.react:
			2,14,15:
				for i in 2: outlined(p.x+i*13,p.y,"!",30,"ff8f7d")
			4:
				oval(p.x,p.y,7,9,K)
				oval(p.x,p.y,5,7,"bfe6f2")
			6,1,16,17:
				for i in 3:
					var a=t*2.4+i*TAU/3
					var q=head+Vector2(cos(a)*52,sin(a)*30-8)*game.world_scale
					box(q.x-2,q.y-7,4,14,"ffe08a")
					box(q.x-7,q.y-2,14,4,"ffe08a")
			3:
				for i in 4:
					var d=Vector2.from_angle(i*PI/2+PI/4)
					line(p.x+d.x*4,p.y+d.y*4,p.x+d.x*11,p.y+d.y*11,"e0524e",4)
