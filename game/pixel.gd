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

# 납작한 색의 반복 바닥: 보도블록은 대흥역 길처럼 회색 섞인 긴 돌, 도로는 드문 점
static func terrain(stone):
	var img=Image.create(144,96,false,Image.FORMAT_RGBA8)
	var rng=RandomNumberGenerator.new()
	rng.seed=934
	img.fill(Color("a19c9c" if stone else "b9ab98"))
	if stone:
		for n in 34: img.fill_rect(Rect2i(rng.randi_range(0,140),rng.randi_range(0,95),rng.randi_range(1,4),1),Color(["aca7a6","958f90"][n%2]))
	else:
		for y in 8:
			for x in range(-1,6):
				var u=x*24+12*(y%2)
				var tone=["d8cdb9","d8cdb9","d8cdb9","d8cdb9","e0d6c3","cbbfab","b5ab9b"][rng.randi_range(0,6)] if u>=0 and u<120 else "d8cdb9"
				img.fill_rect(Rect2i(u,12*y,23,11),Color(tone))
	return ImageTexture.create_from_image(img)
