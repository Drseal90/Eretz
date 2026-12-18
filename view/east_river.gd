extends RefCounted
# East valley. Positive signed distances indicate water, in map cells.
const SIZE=87
const SPRING=Vector2(69.5,5.5)
static func axis(z:float)->float:
	return 67.4+2.25*cos((z-5.)*.42)+.47*sin(.87*z)
static func width(z:float)->float:
	return 1.46+.19*sin(.82*z)+1.22*smoothstep(21.,28.,z)
# Signed bend strength. Positive on the inside of the meander (deposition).
static func bend(p:Vector2)->float:
	var t=(p.y-5.)*.42
	var curvature=-cos(t)-.31*sin(.87*p.y)
	return clampf(curvature*(p.x-axis(p.y))*1.21,-1.,1.)*smoothstep(8.,10.5,p.y)*(1.-smoothstep(22.,24.5,p.y))
static func shore(p:Vector2)->float:
	var pool=3.25-((p-SPRING)*Vector2(.89,1.12)).length()
	var channel=minf(width(p.y)-absf(p.x-axis(p.y)),p.y-5.)
	var b=bend(p)
	var irregular=.096*sin(p.x*2.9+p.y*1.8)+.072*cos(p.y*3.1-p.x*1.2)
	return maxf(pool,channel)-.49*maxf(b,0.)+.09*maxf(-b,0.)+irregular
static func weight(p:Vector2)->float:
	return (1.-smoothstep(22.7,29.,p.y))*(1.-smoothstep(3.,5.4,absf(p.x-axis(p.y))))

