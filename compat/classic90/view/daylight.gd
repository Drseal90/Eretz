extends RefCounted
# A repeating art preview. No changes to the settlement calendar.
const Look=preload("res://view/look.gd")
const Lab=preload("res://view/nature_lab.gd")
const DURATION=96.
const MANUAL=[.51,.34,.77]
const TIMES=[0.,.13,.34,.51,.77,.89,1.]
const AZIMUTH=[-2.17,-1.81,-.75,0.,1.85,2.63,TAU-2.17]
const SLOPE=[.19,.58,1.8,0.,.39,.18,.19]
const LAMP=[Color("ffbb85"),Color("ffdcaa"),Lab.SUN[0],Look.SUN_COLOR,Lab.SUN[1],Color("ebaca3"),Color("ffbb85")]
const POWER=[.56,.94,1.04,1.,.88,.15,.56]
const SKY=[Color("efb7a3"),Color("f4d4ac"),Lab.SKY[1],Lab.SKY[0],Lab.SKY[2],Color("908bb2"),Color("efb7a3")]
const SEA=[Vector3(.93,.78,.8),Vector3(1.,.98,.94),Lab.WATER_LIGHT[1],Lab.WATER_LIGHT[0],Lab.WATER_LIGHT[2],Vector3(.53,.59,.79),Vector3(.93,.78,.8)]
const AMBIENT=[Color("d5c7cc"),Color("f8dcbb"),Look.SHADE_COLOR,Look.SHADE_COLOR,Color("f6ceb0"),Color("acaece"),Color("d5c7cc")]
const BOUNCE=[.53,.65,.68,.68,.63,.43,.53]
const TONE=[Color("cfb7ab"),Color("ffeacf"),Color.WHITE,Color.WHITE,Color("f2c5a6"),Color("8588ad"),Color("cfb7ab")]
const GLIMMER=[.88,.36,0.,0.,.85,.03,.88]
var running:=false
var progress:=.51
var sun:Vector3=Look.SUN_FROM
var lamp:Color=Look.SUN_COLOR
var energy:=1.
var sky:Color=Lab.SKY[0]
var sea:Vector3=Vector3.ONE
var ambient:Color=Look.SHADE_COLOR
var bounce:=Look.SHADE_ENERGY
var tint:Color=Color.WHITE
var shimmer:=0.

func advance(dt:float,manual:int):
	progress=fposmod(progress+dt/DURATION,1.) if running else MANUAL[manual]
	var a:=0
	while a<TIMES.size()-2 and progress>TIMES[a+1]: a+=1
	var b:=a+1
	var f:=smoothstep(TIMES[a],TIMES[b],progress)
	var ray:=Look.SUN_FROM.rotated(Vector3.UP,lerpf(AZIMUTH[a],AZIMUTH[b],f))
	var width:=Vector2(ray.x,ray.z).length()
	var original:=Look.SUN_FROM.y/width
	ray.y=width*lerpf(original if a==3 else SLOPE[a],original if b==3 else SLOPE[b],f)
	sun=ray.normalized()*Look.SUN_FROM.length()
	lamp=LAMP[a].lerp(LAMP[b],f)
	energy=lerpf(POWER[a],POWER[b],f)
	sky=SKY[a].lerp(SKY[b],f)
	sea=SEA[a].lerp(SEA[b],f)
	ambient=AMBIENT[a].lerp(AMBIENT[b],f)
	bounce=lerpf(BOUNCE[a],BOUNCE[b],f)
	tint=TONE[a].lerp(TONE[b],f)
	shimmer=lerpf(GLIMMER[a],GLIMMER[b],f)

func horizon(rain:float,dust:float,heat:float)->Color:
	return sky.lerp(Color("9aabb9"),rain).lerp(Color("cc965e"),dust).lerp(Color("ffdaa0"),heat*.68)
