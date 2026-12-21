extends "res://view/porch.gd"
const Hydro=preload("res://sim/rain89.gd")
# Периметр по средней линии стены. Передний прямой участок оставляет
# две дорожки по сторонам лестницы на прежних координатах.
const X=.955
const Z=.884
const R=.216
const ARC=PI*.5*R
const HALF=2.*(X+Z+ARC)
const PERIMETER=2.*HALF

func frame_at(distance):
	var s=fposmod(distance,PERIMETER)
	var flip=1.
	if s>=HALF:
		s-=HALF
		flip=-1.
	var p=Vector3.ZERO
	var angle=0.
	if s<X*2.:
		p=Vector3(s-X,0,Z+R)
	elif s<2.*X+ARC:
		angle=(s-X*2.)/R
		p=Vector3(X,0,Z)+Vector3(sin(angle),0,cos(angle))*R
	elif s<2.*X+ARC+2.*Z:
		angle=PI*.5
		p=Vector3(X+R,0,Z-(s-X*2.-ARC))
	else:
		angle=PI*.5+(s-2.*X-ARC-2.*Z)/R
		p=Vector3(X,0,-Z)+Vector3(sin(angle),0,cos(angle))*R
	return Transform3D(Basis(Vector3.UP,angle+(PI if flip<0. else 0.)),p*flip)

# Камень строится по сечениям. Для облицовки сечения идут по периметру,
# для ступеней и плит — по прямой в местной системе координат.
func ashlar(s0,span,y,h,depth,edge,paint,shade,offset=0.,plane=null,wear=false):
	var buf=bins[0]
	var col=mineral(paint)*shade
	var base=buf[0].size()
	var centers=[0.,.29*edge,edge]
	var turns=[-PI*.5,-PI*.25,0.]
	var count=ceili(span/.041)
	for j in range(1,count):
		centers.append(lerpf(edge,span-edge,float(j)/count))
		turns.append(0.)
	centers.append_array([span-edge,span-.29*edge,span])
	turns.append_array([0.,PI*.25,PI*.5])
	var phase=rng.randf_range(0.,TAU)
	var notch=rng.randf_range(.04,.96)
	var face=1. if rng.randf()>.5 else -1.
	var chipped=rng.randf_range(.006,.027)
	var tilt=rng.randf_range(-.009,.009) if not wear else .001
	var ring=24
	for j in centers.size():
		var tr=frame_at(s0+centers[j]) if plane==null else plane.translated_local(Vector3(centers[j]-span*.5,0.,0.))
		var er=edge*maxf(.001,cos(turns[j]))
		var first=buf[0].size()
		var u=centers[j]/span
		for i in ring:
			var k=i%6
			var angle=(floorf(i/6.)+minf(1.,float(k)/3.))*PI*.5
			var corner=Vector3(0,1. if i<12 else -1.,1. if i<6 or i>=18 else -1.)
			if k>=4:
				var d=1.-2.*(k-3)/3.
				if (i/6)%2==0: corner.z*=d
				else: corner.y*=d
			var radial=Vector3(0,sin(angle),cos(angle))
			var local=Vector3(0,y+h*.5,offset)+corner*Vector3(0,h*.5-edge,depth*.5-edge)+radial*er
			var v=2.*(local.z-offset)/depth
			var top=clampf((local.y-y)/h,0.,1.)
			var chip=exp(-pow(absf(u-notch)*span/.036,2.)-pow(absf(v-face)*2.4,2.))*top
			var grit=sin(8.*u+phase+v)*.0028+sin(17.*u-2.2*v+phase)*.0018
			local.y+=top*(tilt*(2.*u-1.)+grit+(.007 if not wear else .002)*(1.-v*v)*sin(u*PI)-chip*chipped)
			local.z+=v*(grit+.004*sin(phase+u*4.+top)-chip*chipped*.69)
			local.x+=(2.*u-1.)*(.004*sin(phase+v*3.+top)-.007*absf(v)*absf(v))
			var p=tr*local
			if plane==null and p.z<-.92 and p.y>.186:
				p.y=lerpf(minf(.205,p.y),p.y,smoothstep(.099,.156,absf(p.x)))
			if wear:
				var track=exp(-pow((absf(p.x)-.27)/.113,2.))
				p.y-=top*track*(.004+.006*(1.-v)*.5)
			var normal=tr.basis*(radial*cos(turns[j])+Vector3.RIGHT*sin(turns[j]))
			var tint=col*(.76+.24*smoothstep(0.,.58,top))*(1.-.22*chip-.14*pow(absf(u*2.-1.),6.))
			tint.a=1.
			buf[0].append(p)
			buf[1].append(normal)
			buf[2].append(tint)
			buf[3].append(Vector2(paint,0.))
			buf[5].append(Vector2(s0+centers[j],local.y))
			var a=first+i
			var b=first+(i+1)%ring
			if j>0:
				for index in [a-ring,b-ring,b,a-ring,b,a]: buf[4].append(index)
			if (j==0 or j==centers.size()-1) and i>0 and i<ring-1:
				for index in ([first,b,a] if j==0 else [first,a,b]): buf[4].append(index)
	# Нормали следуют сколам и просевшим краям.
	for j in range(1,centers.size()-1):
		for k in ring:
			var a=base+j*ring+k
			var along=buf[0][a+ring]-buf[0][a-ring]
			var across=buf[0][base+j*ring+(k+1)%ring]-buf[0][base+j*ring+(k+ring-1)%ring]
			var normal=along.cross(across).normalized()
			buf[1][a]=buf[1][a].lerp(normal,.68).normalized()

func slab(x,z,top,w,h,d,paint,tone,yaw=0.,wear=false):
	var pose=Transform3D(Basis(Vector3.UP,yaw),Vector3(x,0,z))
	ashlar(0.,w,top-h,h,d,minf(.024,h*.27),paint,tone,0.,pose,wear)

func course(y,h,depth,edge,count,opening,tone):
	var start=X+.585 if opening else 0.
	var length=PERIMETER-(1.17 if opening else 0.)
	var last=start
	for i in count:
		var end=start+length*(i+1)/count
		if i<count-1: end+=rng.randf_range(-.056,.056)
		var paint=[NATIVE,EARTH,LIME,NATIVE,CUT][rng.randi_range(0,4)]
		var rim=y>.08
		var rise=rng.randf_range(-.012,.03) if rim else rng.randf_range(-.007,.004)
		var shoulder=smoothstep(.38,1.08,-frame_at((last+end)*.5).origin.z) if rim else 0.
		var thick=depth+rng.randf_range(-.007,.023)
		ashlar(last,end-last-.003,y,h+rise+.05*shoulder,thick,edge*rng.randf_range(.83,1.24),paint,tone*rng.randf_range(.86,1.033),rng.randf_range(-.009,.009))
		last=end

func paving():
	# Мелкие осколки и кромки плит утоплены в песок у края площади.
	for row in 14:
		var z=(row-6.5)*.232
		var span=1.67+rng.randf_range(-.09,.044)
		var last=-span
		while last<span-.12:
			var end=minf(span,last+rng.randf_range(.174,.407))
			if span-end<.13: end=span
			var x=(end+last)*.5
			if (absf(x)>1.24 or absf(z)>1.21) and absf(x)+absf(z)<2.94:
				var traffic=absf(x)<.58 and z>1.
				var height=.036 if traffic else rng.randf_range(.014,.066)
				slab(x,z,height,end-last-.009,.095,.224,NATIVE,rng.randf_range(.65,.864),rng.randf_range(-.044,.044))
			last=end
	for side in [-1.,1.]:
		for i in 46:
			var z=rng.randf_range(-1.54,1.37)
			var x=side*rng.randf_range(1.49,1.785)
			var size=rng.randf_range(.017,.071)
			if z<-.57: size*=1.66
			edge_limit89=size*.39
			shape(Vector3(x,size*.065,z),Vector3(size*1.51,size*.83,size),NATIVE,Vector3(rng.randf_range(-.3,.3),i*.9,.23),0,rng.randf_range(.62,.95))
		for i in 4:
			var x=side*(.72+.246*i)
			slab(x,1.553+rng.randf_range(-.04,.035),.018,.21,.058,.142,EARTH,.69,rng.randf_range(-.32,.26))
	edge_limit89=.019
	# Невысокая подпорная кладка по обе стороны лотка.
	for side in [-1.,1.]:
		for i in 4:
			var x=side*(.338+i*.312)
			var top=.193+.114*(1.-i*.29)
			slab(x,-1.445,top*.55,.313,.212,.43,EARTH,.82)
			slab(x,-1.445,top,.31,top*.49,.375,NATIVE,.83,rng.randf_range(-.036,.036))

func well108():
	var z=-1.41
	var x=.76
	pole(x,.31,z,.301,.31,EARTH)
	pole(x,.474,z,.262,.018,SHADE)
	for j in 12:
		var a=TAU*j/12.
		box(x+.275*cos(a),.496,z+.275*sin(a),.097,.116,.148,LIME if j%2 else NATIVE,-a)
	for side in [-1,1]:
		box(x+side*.316,.801,z,.064,.719,.064,WOOD)
		rod(Vector3(x+side*.316,.854,z),Vector3(x+side*.188,1.104,z),.052,WOOD)
		for i in 5:
			box(x+side*(.044+i*.083),1.236-i*.055,z,.111,.061,.696,BRICK if i%2 else RED,-side*.563)
	rod(Vector3(x-.433,.955,z),Vector3(x+.436,.955,z),.082,WOOD)
	for i in 5: rod(Vector3(x-.086+i*.035,.955,z),Vector3(x-.063+i*.035,.955,z),.113,REED)
	rod(Vector3(x,.955,z+.045),Vector3(x,.612,z+.045),.021,REED)
	pole(x,.609,z+.045,.102,.145,WOOD)
	pole(x,.669,z+.045,.107,.027,REED)

func build_basin(well=false):
	begin()
	rng.seed=8919
	edge_limit89=.018
	paving()
	# Облицовка скрывает край выемки, порог у лестницы остаётся открытым.
	ashlar(0.,PERIMETER,-.59,.593,.192,.006,EARTH,.49)
	box(0,-.613,0,2.26,.106,2.08,NATIVE)
	for j in 4: course(-.566+j*.14,.14,.244,.014,29+j%2*3,false,.81+j*.032)
	ashlar(X+.585,PERIMETER-1.17,-.012,.174,.192,.009,EARTH,.46)
	course(-.011,.108,.226,.016,29,true,.86)
	course(.094,.113,.281,.027,27,true,.88)
	for i in 4:
		var z=Hydro.step_z(i)
		var top=Hydro.step_y(i)
		box(0,(-.577+top)*.5-.02,z,1.15,top+.537,.208,EARTH,0,.84)
		for j in 3:
			slab((j-1)*.388,z,top+.002,.385,.082,.205,LIME,.84-.024*i+.025*cos(i*3+j),0.,true)
		for sign_x in [-1,1]:
			box(sign_x*.662,(-.56+top+.088)*.5,z,.152,top+.648,.203,NATIVE,0,.83)
	for j in 4:
		slab((j-1.5)*.29,1.106,.042,.286,.093,.298,LIME,.85,0.,true)
	# Короткий дождевой лоток на дальней стороне.
	slab(0,-1.337,.227,.278,.124,1.086,EARTH,.625)
	for sign_x in [-1,1]:
		for i in 3:
			slab(sign_x*.128,-.964-i*.352,.321,.089,.142,.349,CUT,.86,PI*.004*i)
		slab(sign_x*.266,-1.075,.326,.172,.118,.293,NATIVE,.8)
		slab(sign_x*.288,-1.46,.325,.238,.122,.45,LIME,.78)
	if well: well108()
	finish_prop()
	for ch in get_children():
		ch.material_override=silk
		ch.visibility_range_end=0.
