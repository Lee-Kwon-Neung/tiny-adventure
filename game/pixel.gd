extends RefCounted
# Original 40 x 44 pixel cels. X origin is the spine, Y=42 is the sole.
const INK="39243f"
const CREAM="fff2d3"
const PINK="ff8985"
const GOLD="ffbd53"
const PALE="ffda79"
const JAM="dd4358"
const BLUE="38345b"
var sheet: Image
var ox=0
var oy=0

func stamp(x,y,w,h,color):
	sheet.fill_rect(Rect2i(ox+x,oy+y,w,h),Color(color))

func bean(x,y,w,h,color,cut=1):
	stamp(x+cut,y,w-cut*2,h,color)
	stamp(x,y+cut,w,h-cut*2,color)
	if cut>1: stamp(x+1,y+1,w-2,h-2,color)

func patch(x,y,w,h,color,cut=2):
	bean(x,y,w,h,INK,cut)
	bean(x+1,y+1,w-2,h-2,color,maxi(1,cut-1))

func mane(x,y,back):
	var petals=[[-14,-7],[-11,-12],[-6,-14],[0,-14],[6,-12],[9,-7],[10,-2],[8,3],[4,6],[-2,7],[-8,6],[-13,3],[-15,-2]]
	for d in petals: bean(x+d[0],y+d[1],7,7,INK,2)
	for d in petals:
		bean(x+d[0]+1,y+d[1]+1,5,5,"ad4342" if d[1]>=1 else "f57738",1)
		if d[1]<-6: stamp(x+d[0]+2,y+d[1]+1,3,1,"ffaf41")
	bean(x-11,y-10,24,20,"f57738",3)
	stamp(x-6,y-12,3,1,"ffc05c")
	stamp(x+1,y-12,4,1,"ffad49")
	if back:
		bean(x-9,y+5,21,6,"d75234",2)
		stamp(x-8,y-6,3,1,"ff9840")
		stamp(x-5,y-7,2,1,"ff9840")

func head(bunny,row,y,step,blink):
	var profile=row==1
	var rear=row==2
	var shift=4 if profile else 0
	if bunny:
		for d in [-1,1]:
			var x=d*5-3
			var lag=(-2-int(step==2)) if profile else d
			var h=12+int(d==1)+int(step==2 and d<0)
			patch(x+lag,y-h-5,7,h+3,CREAM,2)
			stamp(x+lag+2,y-h-2,3,h-1,"f19090" if not rear else "efcaba")
			patch(x,y-10,7,7,CREAM,1)
			stamp(x+2,y-11,3,5,"f19090" if not rear else CREAM)
		patch(-11,y-7,24,18,"e5b5ad",3)
		bean(-10,y-6,22,14,CREAM,3)
		stamp(-9,y-5,19,2,"fff9e7")
		if rear: return
		for i in ([8] if profile else [-4,5]):
			stamp(i,y+1,2,1 if blink else 3,INK)
			stamp(i-2 if profile or i<0 else i+1,y+4,3,1,PINK)
	else:
		mane(-1 if profile else 0,y,rear)
		if rear: return
		for i in ([-3] if profile else [-8,7]):
			patch(i-2,y-10,6,6,GOLD)
			stamp(i,y-8,2,2,"ad4342")
		patch(-10+shift,y-7,22,17,GOLD,4)
		bean(-9+shift,y-6,20,13,PALE,3)
		stamp(-5+shift,y-6,10,1,"ffed9f")
		stamp(-6+shift,y,17,2,INK)
		for i in ([8] if profile else [-4,6]):
			bean(i-4,y-2,8,7,INK,2)
			stamp(i-2,y-1,3,1,"a094ac")
			stamp(i-3,y,2,1,"fff1bd" if blink else "78637d")
			stamp(i-3,y+5,3,1,"ff8967")
	var nose=11 if profile else 1
	stamp(nose-1,y+4,2,1,INK)
	stamp(nose,y+5,1,1,INK)
	if not profile:
		for i in [-1,1]: stamp(nose+i,y+6,1,1,INK)

func body(bunny,row,step):
	var side=row==1
	var rear=row==2
	var swing=[1,0,-1,0,0][step]
	var top=27+abs(swing)
	var skin=CREAM if bunny else PALE
	if not bunny and not rear:
		var tail=-1 if side else 1
		stamp(7*tail-1 if tail>0 else -13,36,8,2,INK)
		patch(12*tail-2,32+swing,6,6,"fa7a32")
	for d in [-1,1]:
		var x=d*(3+abs(swing)*3) if side else d*4
		var y=38-abs(swing) if side else 38+min(0,d*swing*3)
		patch(x-3,y,7,5,skin,1)
		stamp(x-2,y+3,5,1,"c57d60")
	patch(-7,top,16,40-top,BLUE if not bunny else JAM,3)
	bean(-6,top+1,14,8,"65b595" if bunny else "fff0d8",2)
	if bunny:
		for d in [-3,4]:
			stamp(d-1,top+1,3,7,"f65c65")
			stamp(d,top+5,1,1,PALE)
		stamp(-5,top+6,12,4,"fb6966")
		if rear: patch(-2,33,6,6,CREAM)
	else:
		for dy in [2,6]: stamp(-6,top+dy,14,2,JAM)
		if rear:
			stamp(0,36,2,5,INK)
			patch(-2,38,6,5,"ed7838",1)
	for d in ([0] if side else [-1,1]):
		var x=swing*4 if side else d*8
		var y=top+3+(d*swing*2 if not side else 0)
		patch(x-2,y,5,7,skin,1)
		stamp(x-1,y+1,3,2,"75cbae" if bunny else JAM)
	head(bunny,row,top-7,step,step==4)

func bake(bunny):
	sheet=Image.create(200,132,false,Image.FORMAT_RGBA8)
	for row in 3:
		for step in 5:
			ox=step*40+19
			oy=row*44
			body(bunny,row,step)
	return ImageTexture.create_from_image(sheet)

static func terrain(stone):
	var img=Image.create(128,96,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=934
	img.fill(Color("6c617a" if stone else "b57970"))
	if not stone:
		for y in 12:
			for x in 9:
				var u=x*16-8*(y%2)
				img.fill_rect(Rect2i(u,8*y,15,7),Color(["edae83","f1b78c","dea17d","f7c594","e9a783"][rng.randi_range(0,4)]))
				img.fill_rect(Rect2i(u+1,8*y,13,1),Color("ffcd9f"))
				img.fill_rect(Rect2i(u+1,8*y+6,13,1),Color("d49279"))
	for n in 370:
		var col=["806e87","645975","746880","5f566e"] if stone else ["ffcc94","cc9170","f1b78c"]
		img.fill_rect(Rect2i(rng.randi_range(0,125),rng.randi_range(0,95),rng.randi_range(1,3),1),Color(col[rng.randi_range(0,col.size()-1)]))
	return ImageTexture.create_from_image(img)

