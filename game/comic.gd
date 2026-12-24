extends "res://ink.gd"
# 이야기 끝에 나오는 네 컷 만화. 칸마다 잘리는 창(Control)을 하나씩 두고 그 안에 그린다.
# 칸: bg 배경, e 표정(ink.gd의 컷인 번호), text 말풍선, word 효과 글자, fx 덧그림, hit 효과음, mate 짝꿍이 나온다
const GAGS=[
 [{"bg":"room","e":6,"text":"온다, 온다!","hit":"train"},{"bg":"wind","e":8,"word":"휘이잉!","hit":"whoosh"},{"bg":"gloom","e":9,"text":"…머리 다 망가졌어","hit":"boing"},{"bg":"burst","e":10,"text":"한 번 더!","hit":"tada"}],
 [{"bg":"food","e":7,"text":"앙!","hit":"crunch"},{"bg":"burst","e":8,"word":"앗 뜨거!","fx":"fire","hit":"fire"},{"bg":"gloom","e":11,"word":"호— 호—","fx":"steam","hit":"cry"},{"bg":"warm","e":10,"text":"그래도 하나 더!","hit":"tada"}],
 [{"bg":"room","e":0,"text":"이 정도는 하나도 안 매워","hit":"slurp"},{"bg":"warm","e":4,"text":"…어?","hit":"pop"},{"bg":"burst","e":8,"word":"매워어어!","fx":"fire","hit":"fire"},{"bg":"gloom","e":9,"text":"물… 아니, 김밥…","hit":"boing"}],
 [{"bg":"food","e":6,"text":"딱 3분만 기다리자!","hit":"sparkle"},{"bg":"warm","e":5,"text":"이제… 1분…","hit":"pop"},{"bg":"night","e":5,"word":"쿨… 쿨…","hit":"cricket"},{"bg":"burst","e":11,"word":"퉁퉁 불었어!","fx":"noodle","hit":"cry"}],
 [{"bg":"room","e":6,"text":"나, 멋지게 그려 줘!","hit":"sparkle"},{"bg":"warm","e":3,"word":"쓱쓱 싹싹","mate":true,"hit":"page"},{"bg":"food","e":-1,"word":"완성!","hit":"tada"},{"bg":"burst","e":8,"text":"눈이 너무 작잖아!","hit":"gasp"}],
 [{"bg":"room","e":1,"text":"가을 냄새 좋다~","hit":"chirp"},{"bg":"wind","e":4,"text":"어, 콧등에 낙엽이…","hit":"whoosh"},{"bg":"warm","e":5,"word":"에… 에…","hit":"pop"},{"bg":"burst","e":8,"word":"에취이!","fx":"leaves","hit":"boing"}],
 [{"bg":"room","e":6,"text":"이 정도 계단쯤이야!","hit":"sparkle"},{"bg":"warm","e":4,"text":"헉… 헉…","hit":"pop"},{"bg":"gloom","e":9,"text":"아직… 반이나 남았어?","hit":"boing"},{"bg":"food","e":6,"text":"그래도 서울이 다 보여!","hit":"tada"}]]
const GAP=.95
var game
var frames=[]
var begun=0.0
var open=false
var rung=0
var skip=false

class Cel extends "res://ink.gd":
	var host
	var n=0
	func _draw(): host.paint(self,n)

func _ready():
	for i in 4:
		var f=Control.new()
		f.clip_contents=true
		f.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var cel=Cel.new()
		cel.host=self
		cel.n=i
		cel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		f.add_child(cel)
		add_child(f)
		frames.append(f)
	visible=false

func start():
	begun=game.t
	open=true
	visible=true
	rung=0
	skip=false

func age(i): return 9. if skip else game.t-begun-i*GAP
# 다 나오기 전에 누르면 한꺼번에 보여 주고, 그다음에 누르면 닫는다.
func tap():
	if age(3)<.3:
		skip=true
		return false
	open=false
	visible=false
	return true

func _process(_dt):
	if not open: return
	if game.mode!="talk":
		open=false
		visible=false
		return
	t=game.t
	while rung<4 and age(rung)>=0.:
		if not skip: game.audio.hit(GAGS[game.near][rung].hit,-2)
		rung+=1
	var u=game.screen.x
	var v=game.screen.y
	var tall=v>u*1.05
	var w=minf(u-28,460.) if tall else minf((u-44)/2,(v-104)*.98)
	var h=(v-112-24)/4. if tall else (v-104)/2.
	if tall: h=minf(h,w*.62)
	var x0=(u-w)/2 if tall else u/2-w-6
	var y0=(v-34-(h*4+24))/2+6 if tall else 40.
	for i in 4:
		var a=age(i)
		var f=frames[i]
		f.visible=a>=0.
		if a<0.: continue
		var pop=1.-pow(1.-clampf(a*4.5,0.,1.),3.)
		var x=x0 if tall else x0+(i%2)*(w+12)
		var y=y0+i*(h+8) if tall else y0+int(i/2)*(h+10)
		x+=(1.-pop)*u*(1 if i%2 else -1)
		f.position=Vector2(x,y)*game.factor
		f.size=Vector2(w,h)*game.factor
		f.get_child(0).queue_redraw()
	queue_redraw()

func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	draw_rect(Rect2(0,0,game.screen.x,game.screen.y),Color(.13,.09,.14,.72))
	if age(3)>.5: txt(game.screen.x/2,game.screen.y-14,"누르면 도장 쾅!",16,W)

func outlined(on,x,y,s,size,col):
	for d in [Vector2(-3,0),Vector2(3,0),Vector2(0,-3),Vector2(0,4),Vector2(-2,-2),Vector2(2,-2),Vector2(-2,3),Vector2(2,3)]: on.txt(x+d.x,y+d.y,s,size,K)
	on.txt(x,y,s,size,col)

func rays(on,w,h,one,two,spin):
	on.draw_rect(Rect2(0,0,w,h),c(one))
	var mid=Vector2(w*.5,h*.62)
	for i in 14:
		var a=i*TAU/14+spin
		on.draw_colored_polygon(PackedVector2Array([mid,mid+Vector2.from_angle(a)*w,mid+Vector2.from_angle(a+.22)*w]),c(two))

func paint(on,i):
	var g=GAGS[game.near][i]
	var a=maxf(0.,age(i))
	var w=frames[i].size.x/game.factor
	var h=frames[i].size.y/game.factor
	if h<20: return
	on.t=t
	on.draw_set_transform(Vector2.ZERO,0,Vector2.ONE*game.factor)
	match g.bg:
		"room":
			var span=maxf(w,h*480/118.)
			on.draw_texture_rect_region(ROOMS,Rect2((w-span)/2,0,span,span*118/480),Rect2(0,game.near*124*HD,480*HD,118*HD))
			on.draw_rect(Rect2(0,0,w,h),Color(1,.95,.82,.2))
		"food":
			var fh=w*124/168
			on.draw_texture_rect_region(FOOD,Rect2(0,(h-fh)*.5,w,fh),Rect2(maxi(0,game.near-1)*168*HD,0,168*HD,124*HD))
		"burst": rays(on,w,h,"ffd76e","fff0b8",floorf(t*6)*.09)
		"warm":
			on.draw_rect(Rect2(0,0,w,h),c("f6c9a8"))
			for q in int(w/16)+1:
				for r in 4: on.oval(q*16+8*(r%2),h-6-r*13,5-r,5-r,"fbe6cf")
		"gloom","night":
			on.draw_rect(Rect2(0,0,w,h),c("8d97bd" if g.bg=="gloom" else "4d5584"))
			if g.bg=="gloom":
				for q in int(w/12)+1: on.line(q*12,0,q*12,h*(.35+.2*sin(q*2.3)),"6f7aa4",3)
			else:
				for q in 9: on.box(fposmod(q*71.,w),fposmod(q*37.,h*.6),3,3,"ffe9b0")
		"wind":
			on.draw_rect(Rect2(0,0,w,h),c("bfe0e2"))
			for q in 16:
				var x=fposmod(q*97.-t*900,w+160)-160
				on.box(x,fposmod(q*41.,h),110+q%4*20,3+q%3,"ffffffb0")
	# 인물: 칸마다 좌우를 바꿔 선다
	var left=i%2==0
	var k=game.state.hero if not g.has("mate") else 1-game.state.hero
	var e=g.e
	# 크게 무너지는 얼굴은 점눈으로 한 박자 쉬었다가 터진다.
	var hush=e in [8,10,11] and a<.42
	if hush: e=14
	if e>=0:
		var size=h*(1.2 if e in [8,10] else 1.1)*(1.+.3*maxf(0.,1.-(a-.42)*6.) if g.e in [8,10,11] and not hush else 1.)
		var shake=Vector2(roundf(sin(t*46)*3),0) if e in [8,9] else Vector2(0,-roundf(absf(sin(t*7))*5) if e in [1,6,10] else 0.)
		if g.bg=="wind": shake.x+=8
		var say=1 if g.has("text") and a<1.1 and int(t*9)%2 else 0
		var bx=w*(.3 if left else .7)-size*BW/BH/2
		on.draw_texture_rect_region(BUST,Rect2(Vector2(bx,h-size+6)+shake,Vector2(size*BW/BH,size)),Rect2(e*BW,(k+3*say)*BH,BW,BH))
		if g.has("fx") and not hush: extra(on,g.fx,bx+size*BW/BH/2,h-size*([.46,.27][k] if g.fx=="fire" else .36),w,h,left)
	var tx=w*(.7 if left else .3)
	if g.has("text"):
		var lines=split(g.text)
		var bw=0.
		for s in lines: bw=maxf(bw,FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)
		tx=clampf(tx,bw/2+22,w-bw/2-22)
		var bh=lines.size()*25+16
		var by=h*.14
		on.box(tx-bw/2-12,by,bw+24,bh,"fffaf0",3,14)
		on.poly([tx-(10 if left else -10),by+bh-4,tx+(4 if left else -4),by+bh-4,tx-(22 if left else -22),by+bh+13],"fffaf0")
		on.path([tx-(10 if left else -10),by+bh-2,tx-(22 if left else -22),by+bh+13,tx+(4 if left else -4),by+bh-2],K,3)
		for n in lines.size(): on.txt(tx,by+27+n*25,lines[n],19)
	if g.has("word") and not hush:
		var size=int(minf(h*.26,46.)*(1.+maxf(0.,1.-a*5.)*.6))
		while size>18 and SIGN.get_string_size(g.word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w*.62: size-=2
		var half=SIGN.get_string_size(g.word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
		outlined(on,clampf(tx,half+14,w-half-14)+roundf(sin(t*40)*1.5),h*(.36 if g.e>=0 else .24),g.word,size,"ffe08a" if g.bg!="burst" else "ff7f6a")
	for q in [[0,0,w,4],[0,h-4,w,4],[0,0,4,h],[w-4,0,4,h]]: on.box(q[0],q[1],q[2],q[3],K)

func split(s):
	if s.length()<9: return [s]
	var best=-1
	for n in s.length():
		if s[n]==" " and (best<0 or absf(n-s.length()*.5)<absf(best-s.length()*.5)): best=n
	return [s] if best<0 else [s.left(best),s.substr(best+1)]

func extra(on,kind,x,y,w,h,left):
	var d=1. if left else -1.
	match kind:
		"fire":                                                # 입에서 뿜는 불
			for layer in 3:
				var col=["e0523e","f59a3e","ffe27a"][layer]
				for n in 11:
					var p=fposmod(n/11.+t*1.9,1.)
					var r=h*(.05+.17*sin(p*PI*.8))*(1.-layer*.29)
					on.oval(x+d*(10+p*w*.52),y+sin(n*4.+t*11)*h*.09*p-p*h*.06,r*1.15,r,col)
		"leaves":                                              # 재채기에 날아가는 낙엽
			for n in 16:
				var p=fposmod(n/16.+t*1.3,1.)
				var q=Vector2(x+d*(14+p*w*.7),y+sin(n*3.7)*h*.42*p)
				on.poly([q.x-9,q.y,q.x,q.y-6,q.x+9,q.y,q.x,q.y+6],["e8925a","f0c04f","d9584e"][n%3],1.5)
		"steam":
			for n in 5:
				var p=fposmod(n/5.+t*.9,1.)
				on.oval(x+d*(20+p*70),y-p*34,7+p*12,6+p*9,"fffdf4c0")
		"noodle":                                              # 칸 아래를 가득 메운 면
			for n in 9:
				var pts=[]
				for q in 24:
					pts.append(q*w/23.)
					pts.append(h-8-n*h*.045+sin(q*1.1+n*2.+t*2)*7)
				on.path(pts,"c9963f",11)
				on.path(pts,"ffe9a8",7)
