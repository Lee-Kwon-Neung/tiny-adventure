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
	uniform vec4 pools[10];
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
			vec2 refl=vec2(p.x+1.6*rip,-156.-(p.y+114.)*.95);
			vec2 uv=(refl+origin)/span;
			float pool=smoothstep(-.55,.48,sin(p.x*.029+p.y*.093)+sin(p.y*.28)+rip*.22);
			vec3 reflected=texture(TEXTURE,clamp(uv,vec2(.002),vec2(.998))).rgb;
			float mask=asphalt*wet*stone*smoothstep(.0,.04,uv.y);
			src=mix(src,src*vec3(.70,.77,.90)+reflected*(.08+.24*pool),mask*.9);
		}
		// 물웅덩이: 바닥 층(draw_puddles)이 투명도를 낮춰 표시해 둔 곳에만 비친다. 위에 선 사람은 가려지지 않는다.
		float a=texture(TEXTURE,UV).a;
		if(a<.9){
			for(int i=0;i<10;i++){
				vec4 q=pools[i];
				vec2 d=(p-q.xy)/max(q.zw,vec2(1.));
				if(dot(d,d)<1.35){
					float top=q.y-q.w*sqrt(max(0.,1.-min(1.,d.x*d.x)))-3.;
					float ring=sin(length(d*vec2(1.,1.))*22.-clock*7.)*wet;
					vec2 m=vec2(p.x+sin(p.y*.9+clock*2.2)*(.7+wet*1.6)+ring*1.6,top-(p.y-top)*2.6-6.);
					vec3 up=texture(TEXTURE,clamp((m+origin)/span,vec2(.002),vec2(.998))).rgb;
					float rim=smoothstep(.62,1.,dot(d,d));
					src=mix(src,up*vec3(.80,.90,1.02)+vec3(.02,.03,.06),(1.-a)*1.45*(1.-.55*rim));
					src+=vec3(.10)*smoothstep(.93,1.,sin(p.x*.16+p.y*.9+clock*.8))*(1.-rim);
					break;
				}
			}
		}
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
	wetten(dt)
	# 맑은 날에는 화면 전체 처리를 건너뛰어 가볍게 한다.
	game.view.material=floor_pass if (moisture>.01 or wetland[2].visible) and not game.indoor else null
	queue_redraw()
	if game.night>.05 or glowing:
		glowing=game.night>.05
		game.lamps.queue_redraw()

# ------------------------------------------------ 젖은 땅과 눈 덮인 땅
var wetland=[]
var soak=0.0        # 비가 그쳐도 한동안 남는 물
var cover=0.0       # 쌓인 눈
var puddles=[]      # [가운데, 가로, 세로]
var prints=[]       # [자리, 기울기, 0 신발 1 강아지, 남긴 때]
var steps={}        # 누가 마지막으로 어디를 밟았나
var tracks_at=0.0
const POOL="""shader_type canvas_item;
render_mode blend_disabled;
uniform vec3 tone;
varying vec2 q;
void vertex(){q=UV*2.-1.;}
void fragment(){
	float a=atan(q.y,q.x);
	float edge=.86+.07*sin(a*3.+COLOR.r*40.)+.05*sin(a*5.-COLOR.r*23.);
	float d=length(q);
	if(d>edge) discard;
	// 투명도 .35가 '여기는 물'이라는 표시다. 비침은 floor_pass가 그린다.
	COLOR=vec4(mix(tone,vec3(.86,.93,1.),smoothstep(edge-.12,edge-.02,d)*step(q.y,.25)),mix(.35,.62,smoothstep(edge-.14,edge,d)));
}"""
const SNOWY="""shader_type canvas_item;
uniform float cover;
varying vec2 p;
float h(vec2 v){return fract(sin(dot(v,vec2(41.3,289.1)))*45758.5);}
float n(vec2 v){vec2 i=floor(v);vec2 f=fract(v);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.,1.)),f.x),f.y);}
void vertex(){p=VERTEX+vec2(0.,-1000.);}
void fragment(){
	vec2 w=p+vec2(n(p*.031+7.)-.5,n(p*.027+31.)-.5)*46.;
	vec2 u=mat2(vec2(.8,.6),vec2(-.6,.8))*w;
	float k=n(w*vec2(.014,.027))*.5+n(u*vec2(.041,.06))*.32+n(w*.13)*.18;
	float road=1.-smoothstep(104.,122.,abs(p.y));
	// 차가 지나는 바퀴 자리는 덜 쌓인다.
	float rut=road*(smoothstep(.55,.95,cos((abs(p.y)-61.)*.115)));
	float deep=smoothstep(1.02-cover*1.15,1.22-cover*1.02,k+.1);
	float a=deep*(.86-.2*road-.42*rut);
	vec3 col=mix(vec3(.84,.89,.98),vec3(.975,.985,1.),smoothstep(.3,.62,k));
	COLOR=vec4(col,a)*vec4(COLOR.rgb,1.);
}"""

func lay_ground(list):
	wetland=list
	for i in [0,2]:
		var m=ShaderMaterial.new()
		var shader=Shader.new()
		shader.code=SNOWY if i==0 else POOL
		m.shader=shader
		list[i].material=m
	for o in list: o.data=[self]

# 웅덩이 자리: 마을마다 정해진 곳에 고인다. 건물과 찻길은 피한다.
func wet_spots():
	puddles.clear()
	prints.clear()
	steps.clear()
	if game.indoor: return
	var dice=RandomNumberGenerator.new()
	dice.seed=77+game.town
	for n in 420:
		if puddles.size()>=34: break
		var w=dice.randf_range(34.,66.)
		var a=[Vector2(dice.randf_range(-1500.,1500.),[-150.,150.,-560.,650.,-190.,190.,-600.][n%7]+dice.randf_range(-14.,14.)),w,w*dice.randf_range(.2,.27)]
		var ok=true
		for b in game.blocks:
			if b.grow(8.).intersects(Rect2(a[0]-Vector2(a[1],a[2]),Vector2(a[1],a[2])*2.)): ok=false
		for b in puddles:
			if absf(b[0].x-a[0].x)<150. and absf(b[0].y-a[0].y)<70.: ok=false
		if ok: puddles.append(a)

func wetten(dt):
	if wetland.is_empty(): return
	var rich=game.fine!=1 and not game.indoor
	soak=move_toward(soak,1. if moisture>.4 else 0.,dt*(.14 if moisture>.4 else .022))
	cover=move_toward(cover,1. if snow>.4 else 0.,dt*(.075 if snow>.4 else .04))
	wetland[0].visible=cover>.01 and not game.indoor
	wetland[1].visible=cover>.12 and not game.indoor
	var wet=soak>.02 and rich
	if wet!=wetland[2].visible:
		wetland[2].visible=wet
		game.scene_pixels.transparent_bg=wet
		# 돌려놓지 않으면 맑은 날에도 화면 뒤가 비친다.
	if wetland[0].visible: wetland[0].material.set_shader_parameter("cover",cover)
	if wet:
		var near_=puddles.duplicate()
		var c_=game.camera
		near_.sort_custom(func(a,b): return (a[0]-c_).length_squared()<(b[0]-c_).length_squared())
		var list=PackedVector4Array()
		var size=sqrt(soak*(1.-.98*cover))
		for i in 10: list.append(Vector4(near_[i][0].x,near_[i][0].y,near_[i][1]*size,near_[i][2]*size) if i<near_.size() else Vector4(9999,9999,1,1))
		floor_pass.set_shader_parameter("pools",list)
		wetland[2].material.set_shader_parameter("tone",Vector3(.60,.68,.78)*(1.-.45*game.night))
		wetland[2].set_meta("near",near_.slice(0,10))
		wetland[2].queue_redraw()
	if wetland[1].visible:
		step_on("me",game.state.pos,0)
		if game.life.buddy.visible: step_on("mate",game.life.buddy.position,0)
		if game.toby.item.visible: step_on("toby",game.toby.pos,1)
		for i in game.folks.size():
			if absf(game.folks[i].position.x-game.camera.x)<900.: step_on(i,game.folks[i].position,0)
		if t>tracks_at:
			tracks_at=t+.16
			prints=prints.filter(func(q): return t-q[3]<48.)
			wetland[1].queue_redraw()

func step_on(who,p,kind):
	var last=steps.get(who)
	var gap=17. if kind==0 else 11.
	if last==null or last[0].distance_to(p)>140.:
		steps[who]=[p,1]
		return
	if last[0].distance_to(p)<gap: return
	var way=(p-last[0]).normalized()
	var side_=-last[1]
	steps[who]=[p,side_]
	if absf(p.y)<112.: return       # 찻길은 차가 금방 지운다
	prints.append([p+Vector2(-way.y,way.x*.6)*side_*(4.6 if kind==0 else 3.),way,kind,t])
	if prints.size()>260: prints.pop_front()

func draw_tracks(on):
	var shift=-on.position
	for q in prints:
		var p=q[0]+shift
		if absf(q[0].x-game.camera.x)>900.: continue
		var a=clampf(cover*1.6-.1,0.,1.)*clampf((48.-(t-q[3]))/10.,0.,1.)*.8
		var col=Color(.56,.65,.84,a)
		var w=q[1]
		if q[2]==0:
			on.draw_texture_rect(DISC,Rect2(p+w*2.6-Vector2(3.8,2.5),Vector2(7.6,5.)),false,col)
			on.draw_texture_rect(DISC,Rect2(p-w*2.8-Vector2(2.8,1.9),Vector2(5.6,3.8)),false,col)
		else:
			on.draw_texture_rect(DISC,Rect2(p-Vector2(2.3,1.7),Vector2(4.6,3.4)),false,col)
			for i in [-1,0,1]: on.draw_texture_rect(DISC,Rect2(p+w*3.+Vector2(-w.y,w.x)*i*2.-Vector2(.9,.8),Vector2(1.8,1.6)),false,col)

func draw_puddles(on):
	var size=sqrt(soak*(1.-.98*cover))
	for q in on.get_meta("near",[]):
		var k=Vector2(q[1],q[2])*size/.92
		on.draw_texture_rect(DISC,Rect2(q[0]-on.position-k,k*2.),false,Color(fposmod(q[0].x*.013,1.),0,0,1))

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
	depth(u,v,base,world_scale)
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

# 거리감: 화면 위쪽 먼 곳은 공기 색으로 옅어지고, 카메라 바로 앞으로는 흐린 가지가 스친다. 느린 기기에서는 가지를 뺀다.
const NEAR=preload("res://toon/near.png")
func depth(u,v,base,k):
	var air=Color("dfeef6").lerp(Color("ffdcb8"),clampf(1.-absf(game.hour-17.6)/1.9,0.,1.)).lerp(Color("5a6596"),game.night)
	var top=v*.34
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(u,0),Vector2(u,top),Vector2(0,top)]),PackedColorArray([Color(air,.36),Color(air,.36),Color(air,0.),Color(air,0.)]))
	if game.fine==1: return
	var tint=[Color("f7b9cc"),Color("8cc47c"),Color("f2a65e"),Color("e6edf5")][season].darkened(.42*game.night)
	var gust=breeze_at(game.camera.x)
	# 가지는 세상보다 1.5배 빨리 지나간다.
	for i in 2:
		var gap=u+760.
		var x=fposmod(i*gap*.3-game.camera.x*k*1.5+u*.72,gap)-430.
		var low=i==1
		var w=minf(420.,u*.62)
		var y=v-w*.26 if low else -w*.1
		var flip=Vector2(-1.,-1.) if low else Vector2.ONE
		draw_set_transform((Vector2(x+(w if low else 0.),y+(w*.54 if low else 0.)))*game.factor,gust*.035,flip*game.factor)
		draw_texture_rect(NEAR,Rect2(0,0,w,w*.54),false,Color(tint,.82))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
