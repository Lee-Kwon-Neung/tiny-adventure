extends "res://ink.gd"
# 비 반사와 눈 쌓임만 화면 전체에 입힌다. 색은 원화 그대로 납작하게 둔다.
var game
var season=2
var moisture=0.0
var afterglow=0.0
var snow=0.0
var glowing=false
var floor_pass=ShaderMaterial.new()

static func shader_for(mat,code):
	var shader=Shader.new()
	shader.code="shader_type canvas_item;\n"+code
	mat.shader=shader

func setup(host):
	game=host
	shader_for(floor_pass,"""
	uniform vec2 origin;
	uniform vec2 span;
	uniform vec2 hero;
	uniform vec2 cars[6];
	uniform vec4 regions[6];
	uniform vec2 dims[6];
	uniform sampler2D vehicles : filter_nearest;
	uniform float wet;
	uniform float clock;
	uniform float snow;
	void fragment(){
		vec2 p=UV*span-origin;
		vec3 src=texture(TEXTURE,UV).rgb;
		float asphalt=1.-smoothstep(110.,114.,abs(p.y));
		float lane=max(asphalt,1.-smoothstep(118.,132.,abs(p.x)));
		float stone=1.-smoothstep(.1,.23,abs(src.r-src.b));
		if(wet+snow>.01 && lane>.0){
			stone*=smoothstep(.86,1.1,length((p-hero+vec2(0.,29.))/vec2(27.,35.)));
			for(int i=0;i<6;i++){
				vec2 car_uv=(p-cars[i]-vec2(0.,2.2))/dims[i]+vec2(.5,1.);
				if(all(greaterThanEqual(car_uv,vec2(0.))) && all(lessThan(car_uv,vec2(1.)))){
					vec4 r=regions[i];
					stone*=1.-texture(vehicles,r.xy+r.zw*car_uv).a;
				}
			}
		}
		if(wet>.01 && asphalt>.0){
			float rip=sin(p.y*.51+clock*4.)+sin(p.x*.13+p.y*1.5-clock);
			vec2 refl=vec2(p.x+3.*rip,-156.-(p.y+114.)*.95);
			vec2 uv=(refl+origin)/span;
			float pool=smoothstep(-.55,.48,sin(p.x*.029+p.y*.093)+sin(p.y*.28)+rip*.22);
			vec3 reflected=texture(TEXTURE,clamp(uv,vec2(.002),vec2(.998))).rgb;
			float mask=asphalt*wet*stone*smoothstep(.0,.04,uv.y);
			src=mix(src,src*vec3(.57,.69,.89)+reflected*(.14+.26*pool),mask);
		}
		src=mix(src,vec3(.86,.90,1.),snow*lane*stone*(.27+.13*sin(p.y*.16)));
		COLOR=vec4(src,1.);
	}""")
	floor_pass.set_shader_parameter("vehicles",ATLAS)
	game.view.material=floor_pass

# 마을마다 다니는 차가 다르다.
func dress():
	var dims=PackedVector2Array()
	var regions=PackedVector4Array()
	var sheet=ATLAS.get_size()
	for i in 6:
		var r=Cells.AT["car%d"%game.here.cars[i]]
		dims.append(Vector2(r[2]*(1 if i%2==0 else -1),r[3])/FINE)
		regions.append(Vector4(r[0]/sheet.x,r[1]/sheet.y,r[2]/sheet.x,r[3]/sheet.y))
	floor_pass.set_shader_parameter("regions",regions)
	floor_pass.set_shader_parameter("dims",dims)

func update_scene(dt):
	t=game.t
	var cycle=fposmod(game.elapsed,80.)
	season=game.season_pick if game.season_pick>=0 else (2+int(game.elapsed/120))%4
	var weather=game.weather_pick+1
	if weather==0: weather=(3 if season==3 else 2) if cycle>=16 and cycle<48 else 1
	var previous=moisture
	moisture=move_toward(moisture,1.0 if weather==2 else 0.,dt*.75)
	snow=move_toward(snow,1.0 if weather==3 else 0.,dt*.7)
	if previous>0.0 and moisture==0.0 and weather==1: afterglow=9.
	afterglow=max(0.,afterglow-dt) if weather==1 else 0.
	floor_pass.set_shader_parameter("origin",game.base_px/game.world_scale)
	floor_pass.set_shader_parameter("span",Vector2(game.scene_pixels.size)/game.layer.scale)
	floor_pass.set_shader_parameter("wet",moisture)
	floor_pass.set_shader_parameter("clock",t)
	floor_pass.set_shader_parameter("snow",snow)
	# 맑은 날에는 화면 전체 처리를 건너뛰어 가볍게 한다.
	game.view.material=floor_pass if moisture+snow>.01 and not game.indoor else null
	queue_redraw()
	if game.night>.05 or glowing:
		glowing=game.night>.05
		game.lamps.queue_redraw()

func mask_actors():
	if moisture+snow<.01: return
	var cars=PackedVector2Array()
	for car in game.traffic: cars.append(car.position)
	floor_pass.set_shader_parameter("cars",cars)
	floor_pass.set_shader_parameter("hero",game.state.pos)

func star(x,y,z,col): piece("b_spark",x,y,z*8,c(col))

func _draw():
	if not game or game.mode=="select" or game.indoor: return
	var u=game.screen.x
	var v=game.screen.y
	var base=game.base_px
	var world_scale=game.world_scale
	var spots=game.spots
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	for i in 4:
		var q=base+(spots[game.here.steam]+Vector2((-61 if i<2 else 34)+16*(i%2)+sin(t*2+i)*6,-80-fposmod(t*19+i*13,47)))*world_scale
		oval(q.x,q.y,5+2*i,4+2*i,"fffaf07a")
	for i in 11:
		var sparkle=fposmod(t*.9+i*.61,4.0)
		if sparkle<.65:
			var pos=base+(spots[1]+Vector2(-85+i*17,-134+sin(i*56)*34))*world_scale
			star(pos.x,pos.y-sparkle*16,1.0+sin(sparkle*4),"ffde77")
	# 해 질 녘에는 한쪽에서 주황빛이 길게 들어온다.
	var dusk=clampf(1.-absf(game.hour-17.6)/1.7,0.,1.)*(1.-moisture)
	if dusk>.02:
		var a=Color(1.,.6,.27,.35*dusk)
		var b=Color(1.,.7,.5,.02*dusk)
		draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(u,0),Vector2(u,v),Vector2(0,v)]),PackedColorArray([Color(a,a.a*.7),b,Color(b,.05*dusk),a]))
		for i in 4:
			var x=u*(.02+.2*i)+sin(t*.2+i)*14
			draw_polygon(PackedVector2Array([Vector2(x-u*.1,-6),Vector2(x+u*.02,-6),Vector2(x+u*.34,v+6),Vector2(x+u*.1,v+6)]),PackedColorArray([Color(1,.86,.6,.12*dusk),Color(1,.86,.6,.12*dusk),Color(1,.86,.6,0),Color(1,.86,.6,0)]))
	if moisture>.01:
		draw_rect(Rect2(0,0,u,v),Color(.3,.38,.62,.12*moisture))
		for i in int(u*v/2450):
			var speed=360+(i%7)*47
			var y=fposmod(i*79.71+t*speed,v+24)-12
			var x=fposmod(i*141.5-t*speed*.21,u)
			draw_line(Vector2(x,y),Vector2(x-2,y+7+i%6),Color(.78,.88,1.,(.22+.08*(i%4))*moisture),1.4)
		for i in 70:
			var a=fposmod(t*2+i*.732,1.)
			var at=base+Vector2(fposmod(i*217.21,3460)-1730,sin(i*41)*104)*world_scale
			if a<.64: draw_arc(at,1+a*9,0,PI,9,Color(.8,.9,1.,(.64-a)*moisture),1.)
	if afterglow>0 and game.night<.4:
		var arc=[Color("ff8a81"),Color("ffae6b"),Color("ffe791"),Color("94db91"),Color("93d4eb"),Color("bca9f4")]
		for i in arc.size():
			draw_arc(Vector2(u*.63,u*.38+v*.07),u*.37-i*4,PI,TAU,70,Color(arc[i],min(.64,afterglow*.32,(9-afterglow)*.5)),5.)
	for i in (96 if snow>.01 else 20):
		var x=fposmod(i*157+t*19+sin(t+i)*16,u)
		var y=fposmod(i*87+t*(33+i%21),v)
		if snow>.01:
			oval(x,y,1.6+i%3,1.6+i%3,Color(.98,.98,1.,snow).to_html())
		elif season==1:
			if game.night>.15: draw_circle(Vector2(x,v*.5+sin(t*.6+i)*v*.31),2.,Color(1.,1.,.56,.5+.5*sin(t*2+i)))
		elif season!=3:
			piece("b_petal" if season==0 else "b_leaf",x,y,14,c("ffc9d8" if season==0 else ("ffc77a" if i%2 else "ffe08a")),maxf(.3,absf(cos(t*2.4+i))))
	if season==2:
		for i in 8:
			var x=fposmod(t*42+i*175,u)
			var y=base.y+(-136-abs(sin(t*4+i))*10)*world_scale
			piece("b_leaf",x,y,14,c("ffc77a" if i%2 else "ffb070"),maxf(.3,absf(cos(t*3+i))))

func draw_lamps(on):
	if game.mode=="select" or game.indoor: return
	var u=game.screen.x
	var v=game.screen.y
	var base=game.base_px
	var world_scale=game.world_scale
	var night=game.night
	var obstacles=game.obstacles
	on.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	if night>.05:
		for o in obstacles+game.life.things:
			if o.kind not in ["pole","cart","shop","station","post","stairs","lamp","thing"]: continue
			var p=base+o.position*world_scale
			if p.x< -170 or p.x>u+170 or p.y<0 or p.y>v+310: continue
			var lamps=[]
			match o.kind:
				"thing":
					if str(o.data[0]).begins_with("rosearch"): lamps=[[-100,-120,70],[-50,-156,80],[0,-160,110],[50,-156,80],[100,-120,70]]
					elif o.data[0]=="tunnel_f": lamps=[[-50,-128,60],[0,-132,60],[50,-128,60]]
				"stairs": lamps=[[78,-250,60],[-52,-290,40],[60,-296,40]]
				"lamp": lamps=[[0,-106,58],[0,-20,190]]
				"post": lamps=[[0,-205,64]]
				"pole": lamps=[[44,-169,86]]
				"myhome": lamps=[[0,-39,46],[0,-14,90],[0,-196,120]]
				"cart": lamps=[[-41,-92,46],[41,-92,46]]
				"station": lamps=[[0,-66,43]]
				"shop":
					var j=o.data[1]
					var h=game.Town.FACADES[j][3]
					if j in [15,17,19,7,16,20,26,28,29,30,31,32]: lamps=[[0,-h*.55,120]]
					else: lamps=[[-14,-h*.16,150],[0,-h*.42,120]]
					if j<15 or j in [18,21,22,23,24,25,27,33,34]:
						# 가게 불빛이 길바닥까지 번진다.
						var pool=p+Vector2(-14,30)*world_scale
						var glow=night*o.modulate.a*(1.-o.late*.8)
						on.draw_texture_rect(HALO,Rect2(pool.x-150*world_scale,pool.y-44*world_scale,300*world_scale,88*world_scale),false,Color(1,.7,.32,.2*glow))
					if j==18: lamps=[[-61,-140,52],[4,-140,52],[84,-140,52],[0,-50,150]]
			for lamp in lamps:
				var at=p+Vector2(lamp[0],lamp[1])*world_scale
				var energy=min(1.0,night*1.25)*o.modulate.a
				if o.kind=="shop" and o.data[1]!=9: energy*=1-o.late
				var r=lamp[2]*world_scale
				on.draw_texture_rect(HALO,Rect2(at.x-r,at.y-r,r*2,r*2),false,Color(1,.62,.25,energy*(.1 if o.kind=="shop" else .22)))
