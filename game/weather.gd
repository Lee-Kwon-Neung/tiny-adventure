extends "res://ink.gd"
# The final pass samples a 16³ lookup table of the closest 64 ink colours.
const SWATCHES=[
"211931","35243c","49304e","624264","795a7c","a07d99","ccabc1","f6e3e9",
"222448","383365","504880","685f98","8078ae","a6a0d1","cdc4e7","f4f1ff",
"223550","314d69","446787","5a89ad","74b2cd","9bd4e1","c0ebec","e6ffff",
"1b393e","255555","317469","4d9678","7ab984","acd780","cfe892","eff6be",
"481e3e","71304e","a6415b","ce546b","ed7787","fc9ca4","ffbcc5","ffdfcf",
"54283b","803a42","a84e45","d25b3d","f17a3e","ff9b52","ffc070","ffe197",
"594044","815254","ac6d60","c48071","e29a79","efb588","ffd69e","fff3d3",
"393044","514057","66546a","77617a","927b88","b2979d","dcbbb0","fffcf0"]
var game
var season=2
var moisture=0.0
var afterglow=0.0
var snow=0.0
var floor_pass=ShaderMaterial.new()
var foliage=ShaderMaterial.new()

static func shader_for(mat,code):
	var shader=Shader.new()
	shader.code="shader_type canvas_item;\n"+code
	mat.shader=shader

func setup(host):
	game=host
	var colors=SWATCHES.map(func(hex): return Color(hex))
	var lut=Image.create(256,16,false,Image.FORMAT_RGB8)
	for i in 4096:
		var a=Color((i%16)/15.,(i>>8)/15.,((i>>4)%16)/15.)
		var best=9.0
		var match_color=colors[0]
		for b in colors:
			var d=a-b
			var error=d.r*d.r+1.35*d.g*d.g+d.b*d.b
			if error<best:
				best=error
				match_color=b
		lut.set_pixel(i%256,i>>8,match_color)
	shader_for(floor_pass,"""
	uniform sampler2D inks : filter_nearest,repeat_disable;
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
				vec2 car_uv=(p-cars[i]-vec2(0.,.9))/dims[i]+vec2(.5,1.);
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
			src=mix(src,src*vec3(.57,.69,.89)+reflected*(.16+.48*pool),mask);
		}
		src=mix(src,vec3(.86,.90,1.),snow*lane*stone*(.27+.13*sin(p.y*.16)));
		vec2 grid=mod(floor(UV/TEXTURE_PIXEL_SIZE),2.);
		float bayer=(grid.x+grid.y-2.*grid.x*grid.y)*.5+grid.y*.25-.375;
		vec3 q=floor(clamp(src+bayer*.039,vec3(0.),vec3(1.))*15.+.5);
		COLOR=vec4(texture(inks,(vec2(q.x+16.*q.z,q.y)+.5)/vec2(256.,16.)).rgb,1.);
	}""")
	floor_pass.set_shader_parameter("inks",ImageTexture.create_from_image(lut))
	var dims=PackedVector2Array()
	var regions=PackedVector4Array()
	var sheet=game.Town.CARS.get_size()
	for i in 6:
		var r=game.Town.CAR_CELLS[i]
		var h=game.Town.CAR_H[i]*.9
		dims.append(Vector2(h*r[2]/r[3]*(1 if i%2==0 else -1),h))
		regions.append(Vector4(r[0]/sheet.x,r[1]/sheet.y,r[2]/sheet.x,r[3]/sheet.y))
	floor_pass.set_shader_parameter("vehicles",game.Town.CARS)
	floor_pass.set_shader_parameter("regions",regions)
	floor_pass.set_shader_parameter("dims",dims)
	game.view.material=floor_pass
	shader_for(foliage,"""
	uniform int season;
	uniform float frost;
	varying vec4 tint;
	void vertex(){tint=COLOR;}
	void fragment(){
		vec4 tex=texture(TEXTURE,UV);
		float y=dot(tex.rgb,vec3(.35,.53,.12));
		vec3 leaf=tex.rgb;
		if(season==0) leaf=mix(vec3(.33,.11,.28),vec3(1.,.83,.88),y*1.17);
		if(season==1) leaf=mix(vec3(.06,.19,.28),vec3(.68,.92,.32),y);
		if(season==3) leaf=mix(vec3(.2,.19,.36),vec3(.94,.99,1.),y+frost*.15);
		float mask=smoothstep(.15,.43,y);
		COLOR=vec4(mix(tex.rgb,leaf,mask)*tint.rgb,tint.a*tex.a);
	}""")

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
	foliage.set_shader_parameter("season",season)
	foliage.set_shader_parameter("frost",snow)
	queue_redraw()

func mask_actors():
	if moisture+snow<.01: return
	var cars=PackedVector2Array()
	for car in game.traffic: cars.append(car.position)
	floor_pass.set_shader_parameter("cars",cars)
	floor_pass.set_shader_parameter("hero",game.state.pos)

func star(x,y,z,col):
	box(x-z,y-3*z,z*2,z*6,col)
	box(x-3*z,y-z,z*6,z*2,col)
	box(x-z,y-z,z*2,z*2,W)

func _draw():
	if not game or game.mode=="select": return
	var u=game.screen.x
	var v=game.screen.y
	var base=game.base_px
	var world_scale=game.world_scale
	var night=game.night
	var obstacles=game.obstacles
	var spots=game.spots
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	if night>.05:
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
						var h=game.Town.FACADES[j][3]
						lamps=[[53 if j%2==0 else -53,-h*.68,42],[0,-h*.44,89]]
						if j==9: lamps.append([0,-40,92])
			for lamp in lamps:
				var at=p+Vector2(lamp[0],lamp[1])*world_scale
				var energy=min(1.0,night*1.25)*o.modulate.a
				if o.kind=="shop" and o.data[1]!=9: energy*=1-o.late
				for n in range(1,10):
					draw_circle(at,lamp[2]*world_scale*.11*n,Color(1,.74,.29,energy*.032))
				if o.kind in ["cart","pole"]:
					draw_circle(at,4*world_scale,Color(1,.95,.67,energy))
	for i in 4:
		var q=base+(spots[1]+Vector2((-61 if i<2 else 34)+16*(i%2)+sin(t*2+i)*6,-96-fposmod(t*19+i*13,47)))*world_scale
		box(q.x,q.y,5+2*i,5+2*i,"fff1cf65")
	for i in 11:
		var sparkle=fposmod(t*.9+i*.61,4.0)
		if sparkle<.65:
			var pos=base+Vector2(715+i*17,-346+sin(i*56)*34)*world_scale
			star(pos.x,pos.y-sparkle*16,1.0+sin(sparkle*4),"ffde77")
	if moisture>.01:
		draw_rect(Rect2(0,0,u,v),Color(.19,.23,.46,.15*moisture))
		for i in int(u*v/2450):
			var speed=360+(i%7)*47
			var y=fposmod(i*79.71+t*speed,v+24)-12
			var x=fposmod(i*141.5-t*speed*.21,u)
			draw_line(Vector2(x,y),Vector2(x-2,y+7+i%6),Color(.78,.88,1.,(.22+.08*(i%4))*moisture),1.4)
		for i in 70:
			var a=fposmod(t*2+i*.732,1.)
			var at=base+Vector2(fposmod(i*217.21,3460)-1730,sin(i*41)*104)*world_scale
			if a<.64: draw_arc(at,1+a*9,0,PI,9,Color(.8,.9,1.,(.64-a)*moisture),1.)
	if afterglow>0:
		var arc=[Color("ff8a81"),Color("ffae6b"),Color("ffe791"),Color("94db91"),Color("93d4eb"),Color("bca9f4")]
		for i in arc.size():
			draw_arc(Vector2(u*.63,u*.38+v*.07),u*.37-i*4,PI,TAU,70,Color(arc[i],min(.64,afterglow*.32,(9-afterglow)*.5)),5.)
	for i in (96 if snow>.01 else 20):
		var x=fposmod(i*157+t*19+sin(t+i)*16,u)
		var y=fposmod(i*87+t*(33+i%21),v)
		if snow>.01:
			draw_rect(Rect2(x,y,2+i%3,2+i%3),Color(.98,.98,1.,snow))
		elif season==1:
			if game.night>.15: draw_circle(Vector2(x,v*.5+sin(t*.6+i)*v*.31),2.,Color(1.,1.,.56,.5+.5*sin(t*2+i)))
		elif season!=3:
			box(x,y,4,3,"ffc6dd" if season==0 else "ffaf58")
			box(x+sin(t*3+i)*3,y-2,3,2,"fff0ee" if season==0 else "e88242")
	if season==2:
		for i in 8:
			var x=fposmod(t*42+i*175,u)
			var y=base.y+(-136-abs(sin(t*4+i))*10)*world_scale
			box(x,y,6,3,"ed843d")
			box(x+3,y-3,3,3,"ffce62")