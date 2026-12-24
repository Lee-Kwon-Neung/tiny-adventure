extends RefCounted
# 실행할 때 한 번 만드는 작은 무늬. 인물과 건물 원화는 tools/art.py가 굽는다.

static func disc():
	var img=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128: img.set_pixel(x,y,Color(1,1,1,clampf(63.5-Vector2(x-63.5,y-63.5).length(),0.,1.)))
	return ImageTexture.create_from_image(img)

# 부드럽게 번지는 불빛
static func halo():
	var img=Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d=Vector2(x-31.5,y-31.5).length()/32.
			var a=pow(maxf(0.,1.-d),1.6)
			img.set_pixel(x,y,Color(1,1,1,a))
	return ImageTexture.create_from_image(img)
