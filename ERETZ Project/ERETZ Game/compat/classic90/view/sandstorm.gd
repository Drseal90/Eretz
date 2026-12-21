extends RefCounted
# Weather envelope in seconds of simulation. Positive travel follows the wind.
const DURATION=34.
var age:=0.
var active:=false
var manual:=false
var returning:=false
var previous:=""
var strength:=0.
var phase:="Ясно"
var direction:=Vector2.from_angle(PI+.30)
var front:=-1.25
var travel:=0.

func start(mode:String,heading:float):
	previous=mode
	active=true
	manual=true
	returning=false
	age=0.
	front=-1.25
	direction=Vector2.from_angle(heading)
	phase="Подъём ветра"

func clear():
	active=false
	manual=false
	returning=false
	age=0.
	front=-1.25
	strength=0.
	phase="Ясно"

func step(dt:float,target:float,heading:float,lift:=1.,wind_speed:=1.)->float:
	if dt<=0.: return strength
	if manual:
		age+=dt
		if returning or age>=DURATION:
			manual=false
			active=false
			returning=false
			target=0.
		else:
			target=(.32*smoothstep(0.,2.4,age)+.68*smoothstep(5.,14.,age))*(1.-smoothstep(23.,DURATION,age))
	elif target>.06:
		if not active:
			front=-1.25
			direction=Vector2.from_angle(heading)
			age=0.
		active=true
		age+=dt
	elif strength<.01:
		active=false
	direction=Vector2.from_angle(lerp_angle(direction.angle(),heading,1.-exp(-dt*2.8)))
	target*=lift
	var gust=.87+.08*sin(2.13*age)+.05*sin(4.25*age+.7)
	strength=lerpf(strength,target*gust,1.-exp(-dt*(2.1 if target>strength else 1.15)))
	if strength<.002 and target<=.001: strength=0.
	travel+=dt*(.45+6.1*wind_speed) if strength>0. else 0.
	front=minf(1.3,front+dt*(.04+.154*wind_speed)) if age>3. else -1.25
	if not active or (manual and age>=23.): phase="Затихание" if strength>0. else "Ясно"
	elif age<4.: phase="Подъём ветра"
	elif age<16.: phase="Песчаный фронт"
	else: phase="Порывы"
	return strength
