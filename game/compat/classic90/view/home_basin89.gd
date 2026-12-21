extends "res://view/cistern89.gd"

enum {POTTER, STEPS, LOGGIA, GARDEN, PALACE}
var kind=0
var core=Vector2.ZERO
var bend=1.085
var circuit=0.
var inks={}
var octagon=false

# Длина стенки отсчитывается от середины передней стороны.
# Первая четверть зеркально повторяется на остальных сторонах.
func frame_at(distance):
	var quarter=circuit*.25
	var s=fposmod(distance,circuit)
	var quadrant=floori(s/quarter)
	s-=quadrant*quarter
	if quadrant%2: s=quarter-s
	var angle=0.
	var p=Vector3.ZERO
	if octagon:
		var half_edge=core.x*tan(PI/8.)
		var unit=quarter*.5
		var facet=1 if s>=unit else 0
		var local=s-unit*facet
		var a=clampf((local-half_edge)/bend,0.,PI*.25)
		p=Vector3(minf(local,half_edge)+bend*sin(a),0,core.x+bend*cos(a))
		if local>unit-half_edge:
			p=Vector3(local-unit,0,core.x+bend).rotated(Vector3.UP,PI*.25)
		p=p.rotated(Vector3.UP,facet*PI*.25)
		angle=facet*PI*.25+a
	else:
		angle=clampf((s-core.x)/bend,0.,PI*.5)
		p=Vector3(minf(s,core.x)+bend*sin(angle),0,core.y+bend*cos(angle)-maxf(0.,s-core.x-bend*PI*.5))
	if quadrant%2: angle=PI*.5-angle
	angle+=quadrant*PI*.5
	if quadrant in [1,2]: p.z=-p.z
	if quadrant>=2: p.x=-p.x
	return Transform3D(Basis(Vector3.UP,angle),p)

func mineral(mat):
	if inks.has(mat): return Color(inks[mat])
	return super.mineral(mat)

func blocks(count,y,h,depth,edge,colors,offset=0.,shift=0.,variation=.026):
	var spacing=circuit/count
	var start=spacing*shift
	for i in count:
		var end=spacing*(i+1+shift)
		if i<count-1: end+=rng.randf_range(-variation,variation)
		var rise=rng.randf_range(-.006,.009)
		ashlar(start,end-start-.002,y,h+rise,depth,edge,colors[i%colors.size()],rng.randf_range(.91,1.02),offset)
		start=end

func ribbon(y,h,depth,paint,offset=.134):
	ashlar(0.,circuit,y,h,depth,minf(.022,h*.37),paint,.98,offset)

func detail_at(s,y,outward,dims,paint,spin=0.):
	var tr=frame_at(s)
	var rot=tr.basis*Basis(Vector3.BACK,spin)
	shape(tr*Vector3(0,y,outward),dims,paint,rot.get_euler())

func potter():
	# Широкие обожжённые секции с двумя светлыми линиями ангоба.
	inks={BRICK:"bf623d",EARTH:"a94f31",POT:"dc7944",LIME:"f8d19a"}
	blocks(15,-.64,.292,.288,.043,[EARTH,BRICK,BRICK])
	blocks(13,-.35,.398,.281,.043,[BRICK,POT,BRICK],0.,.47)
	ribbon(-.275,.055,.055,LIME)
	ribbon(-.178,.033,.05,LIME)
	ribbon(.166,.033,.046,EARTH,-.133)
	blocks(12,.032,.161,.362,.062,[POT,BRICK,POT])
	for i in 2:
		var s=circuit*(.125+i*.5)
		for j in 11:
			var a=PI*j/10.
			detail_at(s+.166*cos(a),-.075-.152*sin(a),.176+.095*sin(a),Vector3(.093,.088,.094),EARTH)

func stair_side():
	inks={CUT:"efc694",EARTH:"b27650",BRICK:"ad5936",NATIVE:"cf935f"}
	blocks(15,-.64,.238,.301,.032,[EARTH,NATIVE])
	blocks(18,-.409,.21,.274,.035,[NATIVE,EARTH,NATIVE],0.,.48)
	blocks(15,-.204,.206,.255,.025,[NATIVE])
	blocks(14,-.014,.21,.349,.041,[CUT,CUT,NATIVE],0.,-.5)
	# Перевязка по торцам и две низкие ступени у наружного края.
	for side in [-1,1]:
		var z=side*(core.y+bend)
		for x in [-.54,.54]:
			shape(Vector3(x,-.294,z+side*.122),Vector3(.142,.56,.145),BRICK)
			shape(Vector3(x,-.041,z+side*.122),Vector3(.191,.085,.186),CUT)
		if side>0:
			slab(0,z+.219,-.274,1.039,.41,.275,NATIVE,.94)
			slab(0,z+.219,-.229,1.061,.076,.271,CUT,.98)
			slab(0,z+.431,-.424,1.267,.26,.212,NATIVE,.95)
			slab(0,z+.431,-.39,1.313,.063,.221,CUT,.94)

func loggia():
	inks={NATIVE:"e6b576",LIME:"fff0c9",RED:"bd3923",CUT:"f8d8a0",WOOD:"894126"}
	blocks(13,-.63,.398,.287,.029,[NATIVE,CUT])
	ribbon(-.241,.266,.268,LIME,0.)
	ribbon(-.234,.049,.061,RED)
	ribbon(-.082,.036,.051,RED)
	for i in 36:
		detail_at(circuit*i/36.,-.133,.137,Vector3(.072,.072,.029),RED,PI*.25)
	blocks(16,.011,.178,.326,.055,[LIME,LIME,CUT,LIME],0.,-.5,.007)
	# Парные вставки повторяют полосы тканого навеса.
	for i in 4:
		var s=circuit*(i+.5)/4.
		for offset in [-.093,.093]:
			ashlar(s+offset-.052,.104,.172,.039,.263,.013,RED,.93)
		detail_at(s,-.295,.139,Vector3(.16,.575,.137),WOOD)
		detail_at(s,-.024,.132,Vector3(.233,.109,.168),CUT)
		detail_at(s,-.485,.172,Vector3(.248,.145,.187),LIME)

func garden():
	inks={NATIVE:"dbac78",CUT:"ebce91",EARTH:"a07749",WOOL:"50736a",REED:"99a565",LIME:"ffdfab"}
	blocks(18,-.644,.339,.28,.036,[EARTH,NATIVE])
	blocks(21,-.322,.34,.256,.028,[NATIVE,CUT,NATIVE],0.,.5)
	ribbon(-.255,.19,.039,WOOL)
	for i in 19:
		for side in [-1,1]:
			detail_at(circuit*i/19.+.062*side,-.157,.161,Vector3(.145,.056,.034),REED if side>0 else LIME,side*.53)
	blocks(22,-.003,.195,.313,.053,[CUT,NATIVE,CUT])
	# Узкая мозаика по внутренней кромке.
	blocks(48,.166,.046,.102,.016,[WOOL,REED,WOOL,LIME],-.092,0.,.002)

func palace():
	inks={CUT:"ffebc5",LIME:"fff4dd",NATIVE:"e9c69e",RED:"a73422",REED:"edb154"}
	blocks(8,-.65,.209,.35,.038,[NATIVE],0.,-.5,.0)
	blocks(8,-.449,.421,.255,.026,[CUT,LIME],0.,-.5,.0)
	ribbon(-.411,.056,.073,REED)
	ribbon(-.139,.093,.054,RED)
	ribbon(-.062,.039,.085,REED)
	blocks(8,-.025,.135,.378,.038,[CUT],0.,-.5,.0)
	blocks(16,.097,.111,.331,.034,[LIME,CUT],0.,0.,.0)
	for i in 8:
		var s=circuit*i/8.
		var key=frame_at(s+circuit/16.)
		shape(key.origin+Vector3.UP*.204,Vector3(.159,.034,.159),REED,Vector3(0,key.basis.get_euler().y+.785,0))
		shape(key.origin+Vector3.UP*.219,Vector3(.098,.021,.098),RED,Vector3(0,key.basis.get_euler().y+.785,0))
		detail_at(s,-.266,.134,Vector3(.228,.228,.045),RED,PI*.25)
		for j in 6:
			var a=j*TAU/6.
			detail_at(s+.071*cos(a),-.266+.071*sin(a),.162,Vector3(.099,.049,.038),LIME,a)
		detail_at(s,-.266,.184,Vector3(.071,.071,.036),REED,PI*.25)
		var corner=s+circuit/16.
		detail_at(corner,-.249,.138,Vector3(.154,.402,.133),LIME)
		for y in [-.412,-.089]: detail_at(corner,y,.151,Vector3(.223,.073,.16),CUT)

func build_home(house):
	begin()
	rng.seed=8919+house.rank*12+house.plan
	edge_limit89=.041
	kind=(STEPS if house.plan==3 else POTTER) if house.rank==4 else house.rank-3
	match kind:
		POTTER: bend=1.102
		STEPS:
			core=Vector2(.818,.484)
			bend=.332
		LOGGIA:
			core=Vector2(.758,.669)
			bend=.329
		GARDEN:
			core=Vector2(.287,.0)
			bend=.882
		PALACE:
			octagon=true
			core=Vector2(.868,.868)
			bend=.226
	circuit=4.*(core.x+core.y)+TAU*bend
	if octagon: circuit=16.*core.x*tan(PI/8.)+TAU*bend
	ashlar(0.,circuit,-.652,.758,.218,.016,EARTH,.61)
	match kind:
		POTTER: potter()
		STEPS: stair_side()
		LOGGIA: loggia()
		GARDEN: garden()
		PALACE: palace()
	# Плиты дна заканчиваются внутри кладки даже у круглой чаши.
	var b=bins[0]
	var first=b[0].size()
	for i in 97:
		var tr=frame_at(circuit*i/96.)
		var p=tr.origin+Vector3.DOWN*.565 if i<96 else Vector3.DOWN*.565
		b[0].append(p)
		b[1].append(Vector3.UP)
		b[2].append(mineral(EARTH)*.73)
		b[3].append(Vector2(EARTH,0))
		b[5].append(Vector2(p.x,p.z))
		if i<96:
			for k in [96,(i+1)%96,i]: b[4].append(first+k)
	blocks(22,-.691,.176,.314,.035,[EARTH,NATIVE],.128,0.,.023)
	finish_prop()
