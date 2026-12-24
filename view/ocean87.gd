extends RefCounted
const N=192
const LEN=16*N*N
const MAP=LEN+32
const A=9216
const PACK=MAP+A*5
const SAVE=6000000
var packet=PackedFloat32Array()
var result=PackedFloat32Array()
var previous=PackedFloat32Array()
var texture:ImageTexture
var elapsed=0.
var blend=0.
var mode=0

func reset(h):
	h.w.shore89=PackedFloat32Array()
	h.w.change89=PackedFloat32Array()
	h.land.relief.offsets89=PackedFloat32Array()
	if h.fleet.pilot.field!=null: h.fleet.pilot.build(h)
	packet.resize(PACK)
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

var pixels_task=-1
var pixels_ready:Image
func prepare_pixels(current,old):
	var bytes=current.slice(0,LEN).to_byte_array()
	bytes.append_array(old.slice(0,4*N*N).to_byte_array())
	pixels_ready=Image.create_from_data(N,5*N,false,Image.FORMAT_RGBAF,bytes)

func finish_pixels():
	if pixels_task<0: return
	WorkerThreadPool.wait_for_task_completion(pixels_task)
	pixels_task=-1
	texture.update(pixels_ready)
	pixels_ready=null

func step(h,dt):
	finish_pixels()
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
			publish89(h)
			pixels_task=WorkerThreadPool.add_task(prepare_pixels.bind(result,previous),true,"Ocean87")
			h.game.wind.return88=result[LEN+6]
			h.game.wind.moist88=result[LEN+7]
			h.land._land_mat.set_shader_parameter("coast88",true)
			blend=elapsed*20.
	h.land._sea_mats[h.land._sea_low].set_shader_parameter("blend87",1. if pixels_task>=0 else blend)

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

func publish89(h):
	h.land.relief.offsets89=result.slice(MAP,MAP+A)
	h.w.shore89=result.slice(MAP+2*A,MAP+3*A)
	h.w.change89=result.slice(MAP+3*A,MAP+4*A)
	h.fleet.pilot.update89(h,result.slice(MAP+A,MAP+2*A),h.w.shore89,h.w.change89,result.slice(MAP+4*A,PACK))

func install89(h,data):
	result=data.slice(0,PACK)
	previous=result
	blend=1.
	publish89(h)
	var pixels=result.slice(0,LEN).to_byte_array()
	pixels.append_array(result.slice(0,4*N*N).to_byte_array())
	texture.update(Image.create_from_data(N,5*N,false,Image.FORMAT_RGBAF,pixels))
	h.land._land_mat.set_shader_parameter("coast88",true)
	h.game.wind.return88=result[LEN+6]
	h.game.wind.moist88=result[LEN+7]

const SEA_KEYS=["time","amp","rough","foam","wind_ms","sun","heading","heading_to","turn","cycles81","gust81","preset","active","_aimed"]
const AIR_KEYS=["angle","power","fixed_power","fixed_angle","flow","run","_t","marine81","sand81"]
const SKY_KEYS=["force","_t","_rain","_dust","sea_event","sea_age","sea_before","soil_wet","sea_phase"]
func properties89(obj,keys):
	var props={}
	for key in keys: props[key]=obj.get(key)
	return props

func snapshot89(h):
	h.fleet.hydro.complete()
	var command=PackedFloat32Array()
	command.resize(SAVE)
	command[0]=-89.
	var data=ClassDB.class_call_static("EretzBasin85","solve",command)
	if data[0]!=89.: return {}
	var raw=data.slice(0,int(data[5])).to_byte_array()
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	var check=ctx.finish()
	packet[1]=0.
	install89(h,ClassDB.class_call_static("EretzBasin85","solve",packet))
	return {version=89,raw_size=raw.size(),check=check,body=raw.compress(FileAccess.COMPRESSION_ZSTD),elapsed=elapsed,sea=properties89(h.land.sea,SEA_KEYS),air=properties89(h.game.wind,AIR_KEYS),sky=properties89(h.game.weather,SKY_KEYS),live=h.fleet.hydro.live,rate=h.rate,closed=h.port.closed81,blocked=h.port.blocked89,wind_index=h.game.wind_mode_index}

func decode89(saved):
	if not saved is Dictionary or saved.get("version")!=89: return null
	if not saved.get("body") is PackedByteArray: return null
	var size=saved.get("raw_size",0)
	if size<PACK*4 or size>SAVE*4 or size%4!=0: return null
	var raw=saved.body.decompress(size,FileAccess.COMPRESSION_ZSTD)
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	if raw.size()!=size or ctx.finish()!=saved.get("check"): return null
	var data=raw.to_float32_array()
	if data[0]!=89. or data[1]!=89. or data[5]*4!=size: return null
	data.resize(SAVE)
	data[0]=-90.
	return data

func restore89(h,saved,data):
	h.fleet.hydro.complete()
	var restored=ClassDB.class_call_static("EretzBasin85","solve",data)
	if restored[0]==-1. and restored[1]==89.: return false
	for pair in [[h.land.sea,SEA_KEYS,saved.sea],[h.game.wind,AIR_KEYS,saved.air],[h.game.weather,SKY_KEYS,saved.sky]]:
		for k in pair[1]: pair[0].set(k,pair[2][k])
	elapsed=saved.elapsed
	h.rate=saved.rate
	h.port.closed81=saved.get("closed",h.land.sea.amp>=1.38)
	h.port.blocked89=saved.get("blocked",[false,false])
	h.game.wind_mode_index=saved.get("wind_index",0)
	install89(h,restored)
	var hydro=h.fleet.hydro
	hydro.live=saved.live
	hydro.buffer[0]=0.
	hydro.buffer[1]=0.
	hydro.field=ClassDB.class_call_static("EretzBasin85","solve",hydro.buffer)
	hydro.texture.update(Image.create_from_data(576,576,false,Image.FORMAT_RF,hydro.field.to_byte_array()))
	return true
