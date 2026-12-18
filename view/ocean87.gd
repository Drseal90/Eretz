extends RefCounted
const N=192
const LEN=16*N*N
var packet=PackedFloat32Array()
var result=PackedFloat32Array()
var previous=PackedFloat32Array()
var texture:ImageTexture
var elapsed=0.
var blend=0.
var mode=0

func reset(h):
	packet.resize(LEN+32)
	packet.fill(0.)
	packet[0]=-88.
	elapsed=0.
	result=packet.duplicate()
	result[0]=0.
	previous=result
	texture=ImageTexture.create_from_image(Image.create(N,5*N,false,Image.FORMAT_RGBAF))
	h.land._land_mat.set_shader_parameter("shore88",texture)
	h.land._land_mat.set_shader_parameter("coast88",false)
	h.game.wind.return88=0.
	h.game.wind.moist88=0.
	for mat in h.land._sea_mats.values():
		mat.set_shader_parameter("ocean87",texture)
		mat.set_shader_parameter("active87",true)
		mat.set_shader_parameter("view87",mode)

func cycle(h,button):
	mode=(mode+1)%7
	button.text=["Течения","У поверхности","На глубине","Температура","Солёность","Взвесь","Затопление"][mode]
	for mat in h.land._sea_mats.values(): mat.set_shader_parameter("view87",mode)

func step(h,dt):
	elapsed+=dt
	blend=minf(1.,blend+dt*20.)
	if elapsed>=.05:
		var sea=h.land.sea
		var wind=h.game.wind.dir()*sea.wind_ms/12.
		packet[1]=floorf(elapsed*20.)*.05
		elapsed-=packet[1]
		packet[2]=wind.x
		packet[3]=wind.y
		packet[4]=sea.amp
		packet[5]=sea.time
		packet[6]=h.game.weather.rain()
		packet[7]=sea.sun
		var data=ClassDB.class_call_static("EretzBasin85","solve",packet)
		if data[LEN]!=result[LEN]:
			previous=result
			result=data
			var bytes=result.slice(0,LEN).to_byte_array()
			bytes.append_array(previous.slice(0,4*N*N).to_byte_array())
			h.game.wind.return88=result[LEN+6]
			h.game.wind.moist88=result[LEN+7]
			h.land._land_mat.set_shader_parameter("coast88",true)
			texture.update(Image.create_from_data(N,5*N,false,Image.FORMAT_RGBAF,bytes))
			blend=elapsed*20.
	h.land._sea_mats[h.land._sea_low].set_shader_parameter("blend87",blend)

func value(p:Vector2,c:int)->float:
	if result.is_empty(): return 0.
	var q=(p*2.-Vector2(.5,.5)).clamp(Vector2.ZERO,Vector2(190.999,190.999))
	var a=(int(q.x)+N*int(q.y))*4+c
	var b=a+N*4
	var t=q.x-floorf(q.x)
	var r=q.y-floorf(q.y)
	var old=lerpf(lerpf(previous[a],previous[a+4],t),lerpf(previous[b],previous[b+4],t),r)
	var now=lerpf(lerpf(result[a],result[a+4],t),lerpf(result[b],result[b+4],t),r)
	return lerpf(old,now,blend)

func flow(p):
	return Vector2(value(p,0),value(p,1)).limit_length(.55)
