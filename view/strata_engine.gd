extends "res://view/nature_engine.gd"
## Height, bed spacing, erosion and colour of the exposed rock.
func _init():
	super({"mixed":[.95,1.12,.48,Vector3(1.04,1.08,1.09)],
		"limestone":[.95,1.12,.48,Vector3(1.04,1.08,1.09)],
		"sandstone":[1.22,1.39,.83,Vector3(1.05,.90,.82)],
		"red":[1.72,1.52,.94,Vector3(1.115,.818,.738)],
		"weathered":[.73,.89,.22,Vector3(.95,.98,1.02)]})

# Keep the outcrop geometry and material on the same meandering contact.
func iron(g:Vector2)->float:
	var offset=g.x+2.4*sin(.36*g.y+.12*g.x)+1.1*sin(.71*g.x-.48*g.y)+.57*(g.y-9.)
	return 1.-smoothstep(33.,46.,offset)

var wetness:=0.0
func advance(delta:float,rain:float,heat:float):
	time+=delta
	var rate=.45 if rain>wetness else .042+.13*heat
	wetness=move_toward(wetness,rain,delta*rate)

func apply(mat:ShaderMaterial,active:bool):
	mat.set_shader_parameter("mixed_cliffs",active and preset=="mixed")
	mat.set_shader_parameter("red_cliffs",active and preset=="red")
	mat.set_shader_parameter("rock_debug",active and debug)
	mat.set_shader_parameter("rock_palette",profiles[preset][3] if active else Vector3.ONE)
	mat.set_shader_parameter("rock_wet",wetness if active else 0.)
	mat.set_shader_parameter("rock_spacing",profiles[preset][1])

func height_at(g:Vector2,inner:float,talus:float,_massif:FastNoiseLite,_crags:FastNoiseLite)->float:
	var params:Array=profiles[preset]
	var blend=iron(g) if preset=="mixed" else (1. if preset=="red" else 0.)
	var height_gain=lerpf(params[0],profiles.red[0],blend)
	var spacing=lerpf(params[1],profiles.red[1],blend)
	var erosion=lerpf(params[2],profiles.red[2],blend)
	var drift=Vector2(seed_value%43,seed_value%67)*.091
	# Broad rounded shelves separated by short, eroded risers.
	var fold=_massif.get_noise_2dv(g*.68+drift)
	var head=1.-exp(-inner*2.1)
	var cut=_crags.get_noise_2dv(g*.67+drift) if quality>0 else 0.
	var rise=(.97*head+1.42*minf(inner,4.))*(.93+.38*fold+.145*cut)*height_gain
	if blend>0.:
		# Preserve the sandy apron and lift the interior in broad stepped crowns.
		rise*=lerpf(1.,lerpf(.61,1.13,smoothstep(.03,1.38,inner)),blend)
		rise+=blend*.53*head*smoothstep(.14,.63,fold+.34*cut)
	if quality==2:
		var groove=1.-smoothstep(.02,.28,absf(_crags.get_noise_2dv(g*Vector2(.91,.48)+drift)))
		rise-=.23*groove*head*minf(inner,1.)
	var tilt=.29*sin(.62*g.x+.46*g.y)+.28*fold+.08*sin(g.y*1.44)
	var bed=rise/spacing+tilt
	var ledge=floorf(bed)+smoothstep(.245,.76,bed-floorf(bed))
	var worn=smoothstep(-.32,.38,_massif.get_noise_2d(g.x*.83-11.,g.y*.83+8.))
	var shelf=(ledge-bed)*lerpf(.28,1.,worn)*erosion*head
	var height=maxf(0.,talus*.72+rise+shelf*.35)
	# Keep the test stand's exact water boundary. Break up the straight quay
	# and the square island core into separate, wind-worn outcrops.
	if g.y>32. and g.x<24.:
		var ledges=0.
		for slab in [Vector4(20.68,26.86,1.49,.63),Vector4(21.33,28.09,1.22,.31),Vector4(20.86,30.28,.62,.18),Vector4(20.75,32.24,1.7,.52),Vector4(21.29,33.10,.81,.83),Vector4(20.8,34.62,.74,.25)]:
			var local=(g-Vector2(slab.x,slab.y+9.)).rotated((slab.y-31.)*.18)
			var edge=Vector2(local.x/.83,local.y/slab.z).length()+fold*.27
			ledges=maxf(ledges,(1.-smoothstep(.49,1.06,edge))*slab.w)
		height=minf(height,.045+ledges*(1.98+.3*fold))
	elif g.y>38.:
		var peak=1.-smoothstep(.42,1.67,g.distance_to(Vector2(43.99,44.21)))
		var second=1.-smoothstep(.23,1.26,g.distance_to(Vector2(45.32,44.83)))
		height=minf(height,.04+.94*peak+.58*second+.22*head)
	return height


