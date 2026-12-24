extends RefCounted
# 실행할 때 한 번 만드는 작은 무늬. 인물과 건물 원화는 tools/art.py가 굽는다.

static func disc():
	var img=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			if Vector2(x-31.5,y-31.5).length()<=32: img.set_pixel(x,y,Color.WHITE)
	return ImageTexture.create_from_image(img)

# 부드러운 번짐 대신 네 단계 띠로 끊은 불빛
static func halo():
	var img=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d=Vector2(x-31.5,y-31.5).length()/32.
			var a=0.0
			for r in [1.0,.76,.52,.3]:
				if d<r: a+=.25
			img.set_pixel(x,y,Color(1,1,1,a))
	return ImageTexture.create_from_image(img)

# 납작한 색의 반복 바닥: 보도블록은 큰 벽돌, 도로는 드문 점
static func terrain(stone):
	var img=Image.create(96,64,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=934
	img.fill(Color("77758c" if stone else "d99f78"))
	if stone:
		for n in 26: img.fill_rect(Rect2i(rng.randi_range(0,92),rng.randi_range(0,63),rng.randi_range(1,3),1),Color(["85839a","6c6a82"][n%2]))
	else:
		for y in 8:
			for x in range(-1,6):
				var u=x*16+8*(y%2)
				var tone=["f3cd9c","f3cd9c","f3cd9c","f8d8ab","ecc08d"][rng.randi_range(0,4)] if u>=0 and u<80 else "f3cd9c"
				img.fill_rect(Rect2i(u,8*y,15,7),Color(tone))
	return ImageTexture.create_from_image(img)
