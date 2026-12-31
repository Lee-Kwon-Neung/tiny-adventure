extends "res://ink.gd"
# HUD를 제외한 거리 화면의 색, 초점, 대기와 강수 효과.
var game
var season=2
var moisture=0.0
var afterglow=0.0
var snow=0.0
var glowing=false
var floor_pass=ShaderMaterial.new()

var plain=ShaderMaterial.new()
# 시간마다 다른 색: 채도와 대비, 그림자 쪽 색, 밝은 쪽 색, 구름 그림자. [시, 채도, 대비, 그림자 색, 밝은 색, 구름 그림자]
const TONES=[[0.,1.04,1.02,"16205a","20180a",0.],[4.6,.94,.97,"202a5c","1c2034",0.],[6.4,.96,.96,"2a3060","341a14",.2],[8.5,1.05,1.0,"14203a","201808",.6],[12.,1.13,1.05,"060c1c","0e0c04",1.],[15.,1.11,1.04,"0c0c20","181004",.9],[16.8,1.14,1.03,"24123a","331a02",.6],[18.,1.2,1.03,"341444","3c1400",.2],[19.3,1.12,1.01,"281650","2c0c14",0.],[21.5,1.04,1.02,"16205a","20180a",0.],[24.,1.04,1.02,"16205a","20180a",0.]]
const GRADE="""
	uniform vec2 origin;
	uniform vec2 span;
	uniform float sat=1.;
	uniform float con=1.;
	uniform vec3 low;
	uniform vec3 high;
	uniform float clouds;
	uniform float drift;
	uniform float lens;
	uniform float amber;
	uniform float mirage;
	float hash(vec2 v){return fract(sin(dot(v,vec2(41.3,289.1)))*4575.85);}
	float noise(vec2 v){vec2 i=floor(v);vec2 f=fract(v);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
	vec3 grade(vec3 c,vec2 p){
		// 구름 그림자가 동네 위로 천천히 지나간다
		if(clouds>.01){
			float n=noise(p*vec2(.0021,.0034)+vec2(-drift,drift*.2))*.7+noise(p*vec2(.006,.0095)+vec2(-drift*2.4,0.))*.3;
			c*=mix(vec3(1.),vec3(.86,.89,.97),smoothstep(.56,.66,n)*clouds);
		}
		float l=dot(c,vec3(.3,.59,.11));
		c=mix(vec3(l),c,sat);
		c=(c-.55)*con+.55;
		return c+low*(1.-l)*(1.-l)+high*l*l*(1.-l)*2.2;
	}"""
func tone(hour):
	hour=fposmod(hour,24.)
	var i=0
	while i<TONES.size()-2 and hour>TONES[i+1][0]: i+=1
	var a=TONES[i]
	var b=TONES[i+1]
	var k=smoothstep(a[0],b[0],hour)
	var calm=1.-.8*maxf(moisture,snow)
	var low=Color(a[3]).lerp(Color(b[3]),k)
	var high=Color(a[4]).lerp(Color(b[4]),k)
	for m in [plain,floor_pass]:
		m.set_shader_parameter("origin",game.base_px/game.world_scale)
		m.set_shader_parameter("span",Vector2(game.scene_pixels.size)/game.layer.scale)
		m.set_shader_parameter("sat",lerpf(a[1],b[1],k)-.1*moisture)
		m.set_shader_parameter("con",lerpf(a[2],b[2],k))
		m.set_shader_parameter("low",Vector3(low.r,low.g,low.b)*.55)
		m.set_shader_parameter("high",Vector3(high.r,high.g,high.b)*calm)
		m.set_shader_parameter("clouds",lerpf(a[5],b[5],k)*calm*.8*float(game.fine!=1))
		m.set_shader_parameter("drift",t*.012)
		var heat=clampf(1.-absf(hour-13.)/5.,0.,1.) if season==1 and game.fine!=1 else 0.
		m.set_shader_parameter("mirage",heat*maxf(0.,1.-moisture-snow))
		m.set_shader_parameter("lens",float(game.fine!=1))
		m.set_shader_parameter("amber",maxf(game.night,clampf(1.-absf(hour-17.5)/3.,0.,1.))*calm)

# Godot의 기본 TEXTURE는 fragment 안에서 직접 읽는다. 맑은 날과 빗길이 같은 마지막 단계를 쓴다.
const FINISH="""
		// 노을과 밤에만 밝은 창과 등 둘레가 살짝 번진다. 낮에는 원화 그대로 두어 빠르고 또렷하다.
		if(lens>.5 && amber>.05){
			vec2 o=TEXTURE_PIXEL_SIZE*2.6;
			vec3 light_max=max(max(texture(TEXTURE,UV+o).rgb,texture(TEXTURE,UV-o).rgb),max(texture(TEXTURE,UV+vec2(-o.x,o.y)).rgb,texture(TEXTURE,UV+vec2(o.x,-o.y)).rgb));
			float bright=smoothstep(.80,.99,dot(light_max,vec3(.46,.45,.09)));
			src+=bright*vec3(1.,.71,.43)*amber*.082*(1.-src*.75);
		}
		COLOR=vec4(grade(src,p),1.);
	}"""

static func shader_for(mat,code):
	var shader=Shader.new()
	shader.code="shader_type canvas_item;\n"+code
	mat.shader=shader

func setup(host):
	game=host
	shader_for(plain,GRADE+"""
	void fragment(){
		vec2 p=UV*span-origin;
		vec2 asphalt=UV;
		if(mirage>.01 && abs(p.y)<103.){
			float strength=(1.-smoothstep(66.,103.,abs(p.y)))*mirage;
			float w=sin(p.y*.24+TIME*4.+sin(p.x*.048))+sin(p.x*.062+TIME*3.);
			asphalt.x+=TEXTURE_PIXEL_SIZE.x*w*.74*strength;
		}
		vec3 src=texture(TEXTURE,asphalt).rgb;
	"""+FINISH)
	shader_for(floor_pass,GRADE+"""
	uniform float wet;
	uniform float clearing;
	uniform float clock;
	uniform vec4 pools[10];
	void fragment(){
		vec2 p=UV*span-origin;
		vec4 here=texture(TEXTURE,UV);
		vec3 src=here.rgb;
		float a=here.a;
		float road=1.-smoothstep(110.,115.,abs(p.y));
		if(a<.985 && road>.0){
			// 젖은 아스팔트: 어둡게 가라앉고, 건너편 간판과 불빛이 세로로 길게 번진다.
			float show=clamp((1.-a)*5.,0.,1.)*wet*road;
			float rough=noise(p*vec2(.05,.16)+vec2(0.,clock*.05));
			float film=smoothstep(.2,.78,noise(p*vec2(.011,.034)+3.7)*.7+rough*.3);
			float bend=(noise(vec2(p.x*.035,p.y*.3-clock*.8))-.5)*(6.+(p.y+114.)*.05);
			vec3 sum=vec3(0.);
			float all=0.;
			float deep=(p.y+114.);
			for(int i=0;i<6;i++){
				float k=float(i);
				vec2 m=vec2(p.x+bend*(.6+k*.22),-150.-deep*.62-k*(9.+deep*.10));
				vec3 q=texture(TEXTURE,clamp((m+origin)/span,vec2(.002),vec2(.998))).rgb;
				float hot=.35+2.2*max(0.,max(q.r,q.g)-.52);
				sum+=q*hot;
				all+=hot;
			}
			vec3 up=sum/all;
			up=mix(vec3(dot(up,vec3(.3,.59,.11))),up,1.5);
			vec3 dark_=src*vec3(.60,.64,.74);
			float line=smoothstep(.72,.86,min(src.r,src.g));
			vec3 mirror=dark_+up*(.10+.46*film)*(1.-.85*dot(dark_,vec3(.33)));
			// 낮은 구름 사이 저녁빛과 가로등의 긴 색띠
			float streak=smoothstep(.52,.86,max(up.r,up.g))*smoothstep(.19,.87,film);
			mirror+=streak*vec3(.24,.15,.07)*(1.-line);
			mirror=mix(mirror,vec3(1.,.56,.53),clearing*(.14+.34*film)*smoothstep(15.,150.,deep));
			mirror+=vec3(.07,.08,.10)*smoothstep(.66,.8,rough)*film;
			src=mix(src,mix(mirror,src*.86,line*.6),show*.94);
			// 빗방울이 만드는 동그란 물결
			vec2 cell=floor(p/vec2(38.,20.));
			float born=hash(cell+floor(clock*1.3+hash(cell)*7.));
			vec2 c=(fract(p/vec2(38.,20.))-.5)*vec2(38.,20.)-vec2(born-.5,hash(cell+4.)-.5)*vec2(20.,8.);
			float life_=fract(clock*1.3+hash(cell)*7.);
			float ring=abs(length(c*vec2(1.,2.1))-life_*12.);
			src+=vec3(.20,.22,.26)*(1.-smoothstep(.0,1.3,ring))*(1.-life_)*step(.45,born)*show;
		}
		// 물웅덩이: 바닥 층(draw_puddles)이 투명도를 낮춰 표시해 둔 곳에만 비친다. 위에 선 사람은 가려지지 않는다.
		if(a<.9 && road<.5){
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
	"""+FINISH)
	game.view.material=plain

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
	tone(game.hour)
	var clear_light=sin(PI*afterglow/9.)*(1.-game.night)
	floor_pass.set_shader_parameter("clearing",clear_light)
	floor_pass.set_shader_parameter("wet",maxf(moisture,.44*clear_light))
	floor_pass.set_shader_parameter("clock",t)
	wetten(dt)
	# 맑은 날에는 색만 만지는 가벼운 쪽을 쓴다.
	game.view.material=null if game.indoor or game.mode=="select" else (floor_pass if moisture>.01 or wetland[2].visible else plain)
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
# 찻길은 색을 그대로 두고 투명도만 .8로 곱한다(wetroad). 위에 그린 차와 사람은 다시 불투명해진다.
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
	var film=CanvasItemMaterial.new()
	film.blend_mode=CanvasItemMaterial.BLEND_MODE_MUL
	list[3].material=film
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
	var litter=wetland[4]
	litter.visible=cover<.35 and not game.indoor
	litter.modulate.a=1.-cover*2.6
	if littered!=season*10+game.town:
		littered=season*10+game.town
		litter.queue_redraw()
	var wet=soak>.02 and rich
	wetland[2].visible=wet
	wetland[3].visible=moisture>.01 and not game.indoor
	# 투명도를 '여기는 물' 표시로 쓴다. 돌려놓지 않으면 맑은 날에도 화면 뒤가 비친다.
	var marked=wet or wetland[3].visible
	if marked!=game.scene_pixels.transparent_bg: game.scene_pixels.transparent_bg=marked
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
		step_on("me",game.state.pos,2+game.state.hero)
		if game.life.buddy.visible: step_on("mate",game.life.buddy.position,3-game.state.hero)
		if game.toby.item.visible: step_on("toby",game.toby.pos,1)
		for i in game.folks.size():
			if absf(game.folks[i].position.x-game.camera.x)<900.: step_on(i,game.folks[i].position,0)
		if t>tracks_at:
			tracks_at=t+.16
			prints=prints.filter(func(q): return t-q[3]<48.)
			wetland[1].queue_redraw()

# 계절마다 길에 쌓이는 것: 봄 꽃잎, 가을 낙엽. 턱과 건물 밑에 모이고, 비와 눈에는 가라앉는다.
var littered=-1
func draw_litter(on):
	if season not in [0,2]: return
	var dice=RandomNumberGenerator.new()
	dice.seed=5+season
	var down=-on.position.y
	for n in 46:
		var y=[-119.,121.,-206.,-524.,-640.,632.,196.][n%7]
		var x=dice.randf_range(-1560.,1560.)
		if absf(x)<175.: continue
		var wide=dice.randf_range(26.,70.)
		var many=int(wide*.3)
		for i in many:
			var k=dice.randf_range(-1.,1.)
			var p=Vector2(x+k*wide,y+down+dice.randf_range(-6.,6.)*(1.2-absf(k)))
			if season==0: on.oval(p.x,p.y,3.1,1.9,["ffc9d6","ffdfe6","f9b0c4","fff0f3"][i%4])
			else: on.piece("b_leaf",p.x,p.y,9.+i%3*2.,c(["ffd257","f0a83c","e8925a","d9774a"][i%4]),[.9,-.8,.6,-1.][i%4])

func step_on(who,p,kind):
	var last=steps.get(who)
	var gap=[17.,11.,18.,14.][kind]
	if last==null or last[0].distance_to(p)>140.:
		steps[who]=[p,1]
		return
	if last[0].distance_to(p)<gap: return
	var way=(p-last[0]).normalized()
	var side_=-last[1]
	steps[who]=[p,side_]
	if absf(p.y)<112.: return       # 찻길은 차가 금방 지운다
	prints.append([p+Vector2(-way.y,way.x*.6)*side_*(4.6 if kind!=1 else 3.),way,kind,t])
	if prints.size()>260: prints.pop_front()

func draw_tracks(on):
	var shift=-on.position
	for q in prints:
		var p=q[0]+shift
		if absf(q[0].x-game.camera.x)>900.: continue
		var a=clampf(cover*1.6-.1,0.,1.)*clampf((48.-(t-q[3]))/10.,0.,1.)*.8
		var col=Color(.56,.65,.84,a)
		var w=q[1]
		if q[2]>=2:
			var side_v=Vector2(-w.y,w.x)
			var size=1. if q[2]==2 else .8
			var heel=p-w*3.*size
			on.draw_line(heel,p+w*3.5*size,col,6.*size,true)
			on.draw_line(heel+side_v*3.,p+w*4.+side_v*3.,Color(.99,.99,1.,a),1.4,true)
			for i in [-1.,1.]:
				var at=p+w*i*2.4
				on.draw_line(at-side_v*2.,at+side_v*2.,Color(.4,.52,.72,a),1.4,true)
		elif q[2]==0:
			on.draw_texture_rect(DISC,Rect2(p+w*2.6-Vector2(3.8,2.5),Vector2(7.6,5.)),false,col)
			on.draw_texture_rect(DISC,Rect2(p-w*2.8-Vector2(2.8,1.9),Vector2(5.6,3.8)),false,col)
		else:
			on.draw_texture_rect(DISC,Rect2(p-Vector2(2.3,1.7),Vector2(4.6,3.4)),false,col)
			for i in [-1,0,1]: on.draw_texture_rect(DISC,Rect2(p+w*3.+Vector2(-w.y,w.x)*i*2.-Vector2(.9,.8),Vector2(1.8,1.6)),false,col)

# 반사 셰이더에 넘긴 웅덩이와 같은 중심과 반지름을 쓴다.
func depth_at(p):
	if game.indoor or soak<=.02 or wetland.is_empty() or not wetland[2].visible: return 0.
	var size=sqrt(soak*(1.-.98*cover))
	for pool in wetland[2].get_meta("near",[]):
		var d=(p-pool[0])/Vector2(pool[1],pool[2])
		if d.length_squared()<size*size: return size
	return 0.

func on_coat(actor,dt):
	var outside=not game.indoor and game.mode=="walk"
	actor.litter=season if outside and season in [0,2] and moisture+snow<.1 and absf(actor.position.y)>112. and game.fine!=1 else -1
	actor.hot_day=outside and season==1 and game.hour>=10. and game.hour<17.5 and moisture+snow<.1
	actor.damp_fur=move_toward(actor.damp_fur,moisture if outside else 0.,dt*(1. if outside else 6.))
	actor.snow_cap=move_toward(actor.snow_cap,snow if outside else 0.,dt*(.52 if outside else 6.))
	actor.pool_depth=depth_at(actor.position) if outside else 0.

func draw_puddles(on):
	var size=sqrt(soak*(1.-.98*cover))
	for q in on.get_meta("near",[]):
		var k=Vector2(q[1],q[2])*size/.92
		on.draw_texture_rect(DISC,Rect2(q[0]-on.position-k,k*2.),false,Color(fposmod(q[0].x*.013,1.),0,0,1))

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
		var a=Color(1.,.55,.25,.2*dusk)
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
		var glow=sin(afterglow*PI/9.)
		var peach=Color(1.,.54,.56,.23*glow)
		draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(u,0),Vector2(u,v*.7),Vector2(0,v*.7)]),PackedColorArray([peach,peach,Color(peach,0.),Color(peach,0.)]))
		for i in 5:
			var x=u*(.19+.16*i+.025*sin(i+t*.57))
			var beam=Color(1.,.98,.75,glow*(.13+.05*sin(i*4)))
			draw_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+20+i*9,0),Vector2(x-v*.24,v),Vector2(x-v*.61,v)]),PackedColorArray([beam,beam,Color(beam,0.),Color(beam,0.)]))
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
	if season==0 and game.fine!=1 and snow<.1 and moisture<.25:
		for i in 13:
			var phase=t*1.8+i*2.396
			var q=fposmod(i*.618+t*.151,1.)
			var x=u*fposmod(.19+t*.062,1.)+cos(phase)*(22.+125.*q)
			var y=v*(.77-q*.57)+sin(phase)*24.
			piece("b_petal",x,y,11.,Color(1.,.72,.8,sin(PI*q)),.44+.55*absf(cos(phase)))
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
				"pole": lamps=[[44,-169,86],[38,11,94]]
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
						on.draw_texture_rect(HALO,Rect2(pool.x-150*world_scale,pool.y-44*world_scale,300*world_scale,88*world_scale),false,Color(1,.66,.28,.46*glow))
						on.draw_texture_rect(HALO,Rect2(pool.x-86*world_scale,pool.y-30*world_scale,172*world_scale,60*world_scale),false,Color(1,.8,.45,.3*glow))
					if j==18: lamps=[[-61,-140,52],[4,-140,52],[84,-140,52],[0,-50,150]]
			for lamp in lamps:
				var at=p+Vector2(lamp[0],lamp[1])*world_scale
				var energy=min(1.0,night*1.25)*o.modulate.a
				if o.kind=="shop" and o.data[1]!=9: energy*=1-o.late
				var r=lamp[2]*world_scale
				on.draw_texture_rect(HALO,Rect2(at.x-r,at.y-r,r*2,r*2),false,Color(1,.62,.25,energy*(.14 if o.kind=="shop" else .3)))

# 거리감: 화면 위쪽 먼 곳은 공기 색으로 옅어지고, 카메라 바로 앞으로는 흐린 가지가 스친다. 느린 기기에서는 가지를 뺀다.
const NEAR=preload("res://toon/near.png")
func canopy_light(u,v,base,k):
	var energy=(1.-game.night)*(1.-moisture)*(1.-snow)
	if energy<.12 or season==3: return
	var honey=clampf(1.-absf(game.hour-17.)/3.,0.,1.)
	for tree in game.obstacles:
		if tree.kind!="tree": continue
		var foot=base+tree.position*k
		if foot.x< -240*k or foot.x>u+240*k or foot.y< -70*k or foot.y>v+210*k: continue
		for i in 3:
			var phase=tree.position.x*.13+i*7.
			var drift=sin(phase+t*.72)
			var p=foot+Vector2((i-1)*38.+3.*drift,-116.+8.*i)*k
			var d=Vector2(130.*game.Town.SUN.x+drift*6.,148.)*k
			var r=Vector2((4.+i*2.+drift)*k,0.)
			var tint=Color(1.,.96-.12*honey,.75-.24*honey,(.12+.05*drift)*energy)
			draw_polygon(PackedVector2Array([p-r,p+r,p+d+r*3,p+d-r*3]),PackedColorArray([tint,tint,Color(tint,0.),Color(tint,0.)]))
			for j in 4:
				var f=fposmod(phase+j*.257-t*.087,1.)
				var q=p+d*f+Vector2(sin(phase+t+j*2.)*13.*k,0)
				draw_circle(q,(1.+.35*cos(phase+j))*k,Color(1.,.96,.76,sin(PI*f)*energy*.88),true,-1,true)

func depth(u,v,base,k):
	var air=Color("dfeef6").lerp(Color("ffdcb8"),clampf(1.-absf(game.hour-17.6)/1.9,0.,1.)).lerp(Color("5a6596"),game.night)
	var top=v*.34
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(u,0),Vector2(u,top),Vector2(0,top)]),PackedColorArray([Color(air,.24),Color(air,.24),Color(air,0.),Color(air,0.)]))
	if game.fine==1: return
	canopy_light(u,v,base,k)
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

# ------------------------------------------------ 밤 불빛이 사람에게 물든다
var glows=[]
func collect_glows():
	glows.clear()
	for o in game.obstacles+game.life.things:
		match o.kind:
			"shop":
				if o.data[1]<15 or o.data[1] in [18,21,22,23,24,25,27,33,34]: glows.append([o.position+Vector2(0,22),165.,Color("ffc27a"),o])
			"cart": glows.append([o.position+Vector2(0,20),150.,Color("ffb060"),o])
			"lamp": glows.append([o.position+Vector2(0,6),130.,Color("ffd79a"),o])
			"pole": glows.append([o.position+Vector2(44,9),107.,Color("ffe4ad"),o])
			"post": glows.append([o.position+Vector2(20,6),140.,Color("ffcf90"),o])
			"station": glows.append([o.position+Vector2(0,20),130.,Color("ffe0a0"),o])
# 낮에는 해가, 밤에는 가까운 불빛이 테두리와 몸을 물들인다.
func light_people(list):
	var day=(1.-smoothstep(.3,.68,game.night))*(1.-.8*moisture)
	var sunlight=Vector2(-signf(game.Town.SUN.x+.001),-.8)
	var ground_light=Color("ffd195").lerp(Color("a6cbef"),maxf(moisture,snow))
	ground_light=ground_light.lerp(Color("96a7e9"),game.night*.7)
	var sunny=Color("fff4d2").lerp(Color("ff9a52"),clampf(1.-absf(game.hour-17.8)/2.6,0.,1.))
	for o in list:
		if not is_instance_valid(o) or absf(o.position.x-game.camera.x)>950.: continue
		var sum=Vector3.ZERO
		var dir=Vector2.ZERO
		var all=0.
		if game.night>.04:
			for g in glows:
				var d=g[0]-o.position
				if absf(d.x)>g[1] or absf(d.y)>g[1]: continue
				var k=1.-Vector2(d.x,d.y*1.25).length()/g[1]
				if k<=0.: continue
				k*=1.-(g[3].late if g[3].kind=="shop" else 0.)
				sum+=Vector3(g[2].r,g[2].g,g[2].b)*k
				dir+=d.normalized()*k
				all+=k
		var n=smoothstep(0.,1.,clampf(all*1.3,0.,1.))*game.night
		var tint=Color.WHITE
		if n>.01:
			var q=sum/maxf(all,.01)
			tint=Color.WHITE.lerp(Color(q.x*2.35,q.y*2.05,q.z*1.6),n*.9)
		if o==game.hero or o==game.life.buddy or o==game.toby.item: tint=tint.lerp(Color(1.95,1.8,1.6),game.night*.55*(1.-n))
		o.modulate=Color(tint,o.modulate.a)
		var rim=sunny.lerp(Color(tint.r*.5,tint.g*.5,tint.b*.5).lerp(Color("ffc27a"),.8),n)
		var power=maxf(day*.68,n)
		var rabbit=(o==game.hero and game.state.hero==1) or (o==game.life.buddy and game.state.hero==0)
		var sunset=clampf(1.-absf(game.hour-17.6)/1.9,0.,1.)*day
		o.set_instance_shader_parameter("ear_sun",sunset if rabbit and not game.indoor else 0.)
		rim=Color(rim.r*(1.+1.9*n),rim.g*(1.+1.5*n),rim.b*(1.+.8*n))
		var from=sunlight.lerp(dir.normalized(),n) if dir.length()>.01 else sunlight
		var bounce=ground_light.lerp(Color("ffbe83"),n)
		o.set_instance_shader_parameter("bounce",Vector4(bounce.r,bounce.g,bounce.b,.0 if game.indoor else .21+.14*n))
		o.set_instance_shader_parameter("rim",Vector4(rim.r,rim.g,rim.b,power))
		o.set_instance_shader_parameter("toward",from)
