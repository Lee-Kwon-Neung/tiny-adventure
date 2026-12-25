extends RefCounted
# 계단. 한 칸씩 밟고 오르내린다. 네 가지: exit 길 위 출구, out 길에서 대합실, hall 대합실에서 승강장, hill 언덕 계단.
# s는 계단을 간 정도(0~1). 0은 hall·out의 위쪽, exit·hill의 길 쪽이다.
const HALL=[Vector2(392,30),Vector2(712,376)]
const OUT=[Vector2(-1010,-430),Vector2(-606,6)]
const HILL=Vector2(1040,-592)
const STEPS={"hall":20,"out":24,"exit":7,"hill":21}
const LONG={"hall":471.,"out":594.,"exit":120.,"hill":330.}
const PACE={"hall":172.,"out":205.,"exit":92.,"hill":118.}
var game
var kind=""
var s=0.0
var auto=0.0
var off=Vector2.ZERO
var way=1.0
var side=-1.0
var foot=Vector2.ZERO
var seen=false

# 계단 위 자리: [자리, 띄운 높이, 크기, 보이는 키, 그늘]
func at(k,q):
	var n=STEPS[k]
	var u=clampf(q,0.,1.)*n
	var i=minf(floorf(u),n-1.)
	var y=(i+smoothstep(0.,.5,u-i))/n
	var over=(minf(q,0.)+maxf(0.,q-1.))*LONG[k]
	if k in ["hall","out"]:
		var line=HALL if k=="hall" else OUT
		return [Vector2(lerpf(line[0].x,line[1].x,clampf(q,0.,1.))+over,lerpf(line[0].y,line[1].y,y)),0.,1.,999.,0.]
	if k=="hill": return [HILL+Vector2(-14.*smoothstep(0.,.1,q),-minf(over,0.)),272.*y,1.-.3*y,999.,0.]
	# 출구: 안쪽으로 내려갈수록 작아지고 어두워지며, 머리부터 턱 아래로 들어간다.
	var h=50.*smoothstep(.15,1.,y)
	return [Vector2(foot.x-14.*smoothstep(0.,.25,q),lerpf(foot.y+30.,foot.y+7.,minf(1.,maxf(0.,q)*4.))-minf(over,0.)),h,1.-.2*y,78.-h+70.*(1.-smoothstep(.45,.95,y)),.32*smoothstep(.2,1.,y)]

func enter(k,q,go=0.,where=Vector2.ZERO):
	kind=k
	s=q
	auto=go
	foot=where
	way=go if go!=0. else (1. if q<.5 else -1.)
	side=-way
	off=game.state.pos-at(k,q)[0]
	game.pace=1.
	game.held=0.
	game.slide=0.

# 장면이 바뀌며 계단 위에서 시작할 때
func appear(k,q,go,where=Vector2.ZERO):
	enter(k,q,go,where)
	off=Vector2.ZERO
	game.state.pos=at(k,q)[0]
	var b=game.life.buddy
	var a=beside(k,q)
	b.position=a[0]
	dress(b,a,1.)

func leave(p):
	kind=""
	auto=0.
	game.state.pos=p
	game.life.trail.clear()

func dress(o,a,k):
	o.lift=lerpf(o.lift,a[1],k)
	o.tiny=lerpf(o.tiny,a[2],k)
	o.crop=a[3]
	o.dim=a[4]

func step(v,dt):
	var go=clampf(v.x+v.y if kind in ["hall","out"] else -v.y,-1.,1.)
	if auto!=0.: go=auto
	off*=exp(-dt*9.)
	var h=game.hero
	if absf(go)>.1:
		way=signf(go)
		var ds=go*PACE[kind]*dt/LONG[kind]
		s+=ds
		# 디딤판 하나에 한 걸음
		h.stride+=absf(ds)*STEPS[kind]*2.96
		game.audio.walk(h.stride)
		game.moving=1
		h.side=kind in ["hall","out"]
		if h.side: game.face=int(way)
		game.back=not h.side and way>0.
	side=move_toward(side,-way,dt*2.6)
	match kind:
		"hall":
			if s<=0.: return leave(HALL[0]+Vector2(-4,0))
			if s>=1.: return leave(HALL[1]+Vector2(4,0))
		"out":
			if s>=1.: return leave(OUT[1]+Vector2(6,0))
			if way<0. and s<.5:
				auto=-1.
				game.go_up()
			s=maxf(s,.05)
		"exit":
			if s<=0.: return leave(foot+Vector2(0,34))
			if way>0. and s>.62: game.go_down()
			s=minf(s,1.)
		"hill":
			if s<=0.: return leave(HILL+Vector2(0,8))
			if s>=1. and not seen:
				seen=true
				game.notice("꼭대기다! 대흥동이 한눈에 보여!")
				game.feel(6,1.6)
			s=minf(s,1.)
	game.state.pos=at(kind,s)[0]+off

# 출구에서는 둘이 나란히, 긴 계단에서는 몇 칸 뒤에서
func beside(k,q):
	var a=at(k,q+side*(18. if k in ["exit","hill"] else 62.)/LONG[k])
	if k in ["exit","hill"]: a[0].x+=25.
	return a

# 짝꿍은 몇 칸 뒤에서 같은 계단을 밟는다.
func follow(b,dt):
	var a=beside(kind,s)
	var d=a[0]-b.position
	b.position+=d.limit_length(dt*330.)
	dress(b,a,1.-exp(-dt*12.))
	b.side=game.hero.side
	b.dash=false
	b.data[2]=game.face
	b.data[3]=game.back
	b.data[1]=1 if game.moving or d.length()>9. else 0
	if b.data[1]: b.stride=game.hero.stride+1.5

func dress_hero():
	var h=game.hero
	if kind!="": dress(h,at(kind,s),1.)
	elif not game.trip.busy():
		h.lift=0.
		h.tiny=1.
		h.crop=999.
		h.dim=0.

# 땅에서 계단으로 들어서는지. 들어섰으면 참.
func catch(p,v):
	var now=game.state.pos
	if game.indoor:
		if v.x>0. and p.x>388. and now.x<=392. and p.y>4. and p.y<80.: enter("hall",0.)
		elif v.x<0. and now.x>=700. and p.x<712. and p.y>334. and p.y<400.: enter("hall",1.)
		elif v.x<0. and p.x<-604. and p.y<80.: enter("out",1.)
	elif game.town==0 and v.y<0. and p.y<-596. and p.y>-610. and absf(p.x-HILL.x)<58.: enter("hill",0.)
	return kind!=""
