extends "res://view/nature_engine.gd"
const Terrain=preload("res://sim/terrain.gd")
var moisture:=.36
var sway:=1.
func _init():
	# Coverage, leaf tone and bending response.
	super({"coast":[1.,Vector3(1.,1.,1.),1.],
		"spring":[1.52,Vector3(.93,1.19,1.07),1.16],
		"dry":[.55,Vector3(1.24,.97,.73),.76]})

func advance(delta:float,power:float,rain:float,heat:float):
	time+=delta
	var goal=clampf(.36+.64*rain-.31*heat,0.,1.)
	moisture=move_toward(moisture,goal,delta*.11)
	sway=lerpf(sway,float(profiles[preset][2])*(.85+.41*power),1.-exp(-delta*2.8))

func apply(mat:ShaderMaterial,active:bool):
	mat.set_shader_parameter("plant_clock",time if active else -1.)
	mat.set_shader_parameter("plant_debug",active and debug)
	mat.set_shader_parameter("plant_sway",sway if active else 1.)
	var tint:Vector3=profiles[preset][1]
	tint*=Vector3(1.09,.92,.77).lerp(Vector3(.88,1.12,1.16),moisture)
	mat.set_shader_parameter("plant_tone",tint if active else Vector3.ONE)

func coverage()->float:
	return float(profiles[preset][0])

func size_factor(p:Vector2)->float:
	var moisture_zone=1.-smoothstep(4.,8.,p.distance_to(Vector2(12.5,9.5)))
	return (.88+coverage()*.12)*(1.+.06*moisture_zone+.065*sin(p.x*1.9+p.y*.58))

func plant(x:int,y:int,kind:int,pick:int,normal:Array)->Array:
	if kind!=Terrain.PLAIN: return normal
	var p=Vector2(x+.5,y+.5)
	var r=int(float(pick%100)/coverage())
	var pocket=sin(.37*p.x+.61*p.y+seed_value*.031)+cos(.73*p.x-.26*p.y)
	r-=int(6.*pocket)
	var pond=p.distance_to(Vector2(12.5,9.5))
	var shore=(22.5+5.0*sin(x/9.0))*(1.+.323*smoothstep(2.,8.,absf(x-66.)))-p.y
	if p.x>60. and p.y<26.:
		var bank_distance=-River.shore(p)
		if bank_distance<.47: return []
		if bank_distance<2.9:
			if r<8: return ["palm" if pick%3==0 else "tamarisk"]
			if r<25: return ["oleander" if pick%2==0 else "burnet"]
			if r<34: return ["sage"]
			return []
	if pond<6.6 and pond>3.65:
		if Vector2i(x,y) in [Vector2i(8,10),Vector2i(9,12),Vector2i(12,14),Vector2i(15,6),Vector2i(14,5),Vector2i(7,9)]: return ["palm"]
		if r<8: return ["tamarisk"]
		if preset=="spring" and r<19: return ["oleander","sage"]
		if r<33: return ["oleander","sage"] if r%3==0 else ["burnet"]
		return []
	var bank=absf(p.x-27.-2.3*sin(p.y*.32)-.9*sin(p.y*.64))
	if bank>.65 and bank<2.1 and shore>2. and p.y<23.:
		if r<6: return ["acacia"]
		if r<28: return ["oleander","sage"] if r%4==0 else ["burnet"]
	var grove=minf(p.distance_to(Vector2(33,16)),p.distance_to(Vector2(55,12)))
	if grove<3.6 and shore>2.5:
		if r<12: return ["acacia"]
		if r<22: return ["tamarisk"]
		if r<37: return ["sage" if r%2 else "burnet"]
	if shore>2.6 and shore<5.4 and (sin(.54*x)+sin(.21*x))>.46:
		if r<8: return ["tamarisk"]
		if r<22: return ["burnet"]
	if preset=="spring" and shore>3. and pocket>1.15 and r<12: return ["broom" if r%2==0 else "sage"]
	return normal

const River=preload("res://view/east_river.gd")
func humidity(p:Vector2)->float:
	if p.x>60. and p.y<26.: return .14+.84*(1.-smoothstep(.05,2.9,absf(River.shore(p))))
	var pond=1.-smoothstep(4.,6.65,p.distance_to(Vector2(12.5,9.5)))
	var bank=1.-smoothstep(.8,2.15,absf(p.x-27.-2.3*sin(p.y*.32)-.9*sin(p.y*.64)))
	return clampf(.13+.87*pond+.54*bank+.11*sin(p.x*2.4+p.y*1.4)+.046*cos(p.y*4.),0.,1.)

# A soft footprint of actual tufts, in map coordinates. Dry and green
# margins share the same footprint so gaps keep their sand colour.
func roots(world:RefCounted,spots:Array)->ImageTexture:
	var w:int=world.width*6
	var h:int=world.height*6
	var field:=Image.create(w,h,false,Image.FORMAT_R8)
	for item in spots:
		var center:Vector2=item[0]*6.-Vector2(.5,.5)
		var r:float=1.6+1.65*item[1]
		for y in range(maxi(0,int(center.y)-3),mini(h,int(center.y)+5)):
			for x in range(maxi(0,int(center.x)-3),mini(w,int(center.x)+5)):
				var v:=1.-smoothstep(.04,r*r,Vector2(x,y).distance_squared_to(center))
				if v<=.0: continue
				var old:=field.get_pixel(x,y).r
				field.set_pixel(x,y,Color(old+(1.-old)*v*.37,0.,0.))
	field.generate_mipmaps()
	return ImageTexture.create_from_image(field)

# Grass islands around the oasis and the banks of the wadi.
func margins(world:RefCounted,spots:Array,variants:int):
	var rng=RandomNumberGenerator.new()
	rng.seed=59797+seed_value
	if world.width==River.SIZE:
		var bank_rng=RandomNumberGenerator.new()
		bank_rng.seed=seed_value+724
		for j in int(2650*coverage()):
			var z=bank_rng.randf_range(3.,25.4)
			var sign_side=1. if j%2 else -1.
			var p=Vector2(River.axis(z)+sign_side*(River.width(z)+bank_rng.randf_range(.27,1.87)),z)
			if River.shore(p)>-.28 or world.terrain_at(Vector2i(p))!=Terrain.PLAIN: continue
			if sin(z*2.7+sign_side)+cos(p.x*3.2)<-.56: continue
			spots.append([p,bank_rng.randf_range(.39,.98)*humidity(p),bank_rng.randf()*TAU,bank_rng.randi_range(0,variants-1),bank_rng.randf()])
	for i in 336:
		var pool=i<142 or i>=215
		var center=Vector2(12.5,9.5)+Vector2.from_angle(i*2.39996)*rng.randf_range(3.9,5.62)
		if not pool:
			var z=rng.randf_range(12.,21.)
			var side=1. if i%2 else -1.
			center=Vector2(27.+2.3*sin(z*.32)+.9*sin(z*.64)+side*rng.randf_range(.6,1.55),z)
		if i>=257:
			center=Vector2(12.5,9.5)+Vector2.from_angle(i*2.39996)*rng.randf_range(4.,5.1)
		elif i>=215:
			center=Vector2(12.5,9.5)+Vector2.from_angle(i*2.39996)*rng.randf_range(5.18,6.63)
		elif i>=185:
			var grove=Vector2(33.,16.) if i%2 else Vector2(55.,12.)
			center=grove+Vector2.from_angle(i*2.4)*rng.randf_range(.4,3.)
		for j in int([9,17,26][quality]*coverage()):
			var p=center+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*.72
			var growth=sin(p.x*2.06+.72*sin(p.y*3.1))+cos(1.57*p.y+.4*p.x)
			if i>=215 and i<257 and (j>4 or growth<.26): continue
			if growth<-.82 and j>(6 if pool else 3): continue
			if growth<.07 and j>(15 if pool else 10): continue
			if not world.in_bounds(Vector2i(p)): continue
			var cell=Vector2i(p)
			if world.terrain_at(cell)!=Terrain.PLAIN or world.has_road(cell) or world.has_house(cell) or world.building_at(cell)!=0: continue
			if p.distance_to(Vector2(12.5,9.5))<3.83: continue
			var strength:=clampf(.20+.68*humidity(p)+.125*growth,.08,1.)
			var height:=rng.randf_range(.52,1.)*(strength if pool else .24+.73*strength)
			spots.append([p,height,rng.randf()*TAU,rng.randi_range(0,variants-1),rng.randf()])



