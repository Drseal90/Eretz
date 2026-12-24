extends "res://view/porch.gd"

const DYES=["1d877c","cc7430","864471","ae3932","649042","d3912e","b3442d","67345b"]
func mineral(i):
	return Color(DYES[i-21]) if i>=21 else super.mineral(i)

func assemble(index,land):
	env=land
	begin()
	edge_limit89=.015
	if index<0:
		paving()
	else:
		booth(index)
	finish_prop()
	for ch in get_children():
		ch.material_override=silk
		ch.visibility_range_end=0.

func paving():
	box(0,-.126,0,2.98,.30,2.98,EARTH)
	for z in 10:
		for x in 10:
			var edge=x in [0,9] or z in [0,9]
			var tone=.83+.12*rng.randf()
			box((x-4.5)*.295,.032,(z-4.5)*.295,.292,.046,.292,BRICK if edge else NATIVE,0.,tone)
	for x in [-1.32,1.32]:
		plant(x,.04)
		vessel(x,-.3,1)
	for x in [-.32,.32]:
		box(x,.14,-1.17,.56,.181,.23,WOOD)
		box(x,.245,-1.17,.58,.05,.25,REED)
	for z in [-.86,.86]:
		for x in [-.5,.5]:
			box(x,.057,z,.12,.012,.12,REED)

func booth(i):
	for x in [-.35,.35]:
		for z in [-.31,.28]:
			box(x,.47-.09*z,z,.044,.82-.18*z,.044,WOOD)
		rod(Vector3(x,.92,-.37),Vector3(x,.79,.37),.041,WOOD)
	for j in 9:
		var x=(j-4)*.096
		var dye=21+i if j%4 in [1,2] else FLAX
		for l in 6:
			box(x,.944-.024*l-.022*sin(PI*l/5.),-.335+l*.134,.099,.049,.155,dye)
		box(x,.77,.406,.096,.102,.027,dye)
		box(x,.723,.41,.095,.016,.03,REED)
		box(x,.2,.193,.096,.30,.225,WOOD,0.,.82+.16*rng.randf())
	for y in [.09,.32]: box(0,y,.195,.87,.042,.25,REED)
	box(0,.36,.203,.88,.04,.29,WOOD)
	for j in 4:
		var x=-.285+.19*j
		match i:
			0:
				for z in 2:
					for l in 2: pole(x+l*.077-.038,.425,.14+.098*z,.047,.089,25+j,80)
				pole(x,.489,.19,.047,.089,25+j,80)
			1:
				pole(x,.473,.2,.08,.18,POT,85)
				pole(x,.58,.2,.042,.055,BRICK)
				pole(x,.606,.2,.055,.023,REED)
				pole(x,.621,.2,.038,.009,SHADE)
			2:
				for l in 3: box(x,.41+.06*l,.2,.173,.058,.25,21+(l+j)%4)
			3:
				box(x,.44,.2,.16,.105,.19,WOOD)
				box(x,.505,.2,.165,.025,.2,REED)
				pole(x,.549,.2,.043,.072,21+j,70)
