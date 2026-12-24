extends "res://view/carrier89.gd"
var legs=[]
var beast
var bags
func assemble(_kind,_item):
	build(P.REED)
	jug.hide()
	beast=piece()
	beast.position=Vector3(.01,0,.74)
	beast.rod(Vector3(0,.32,-.17),Vector3(0,.34,.18),.216,P.WOOD)
	beast.rod(Vector3(0,.33,.14),Vector3(0,.53,.25),.119,P.WOOD)
	beast.rod(Vector3(0,.53,.23),Vector3(0,.459,.37),.096,P.WOOD)
	beast.rod(Vector3(0,.474,.352),Vector3(0,.442,.389),.087,P.LIME)
	beast.rod(Vector3(0,.397,-.193),Vector3(0,.18,-.273),.024,P.WOOD)
	beast.rod(Vector3(0,.18,-.273),Vector3(0,.137,-.268),.039,P.SHADE)
	beast.rod(Vector3(0,.46,.39),Vector3(.012,.21,-.55),.012,P.REED)
	for s in [-1,1]:
		beast.rod(Vector3(.025*s,.55,.246),Vector3(.068*s,.683,.217),.034,P.WOOD)
		beast.pole(.051*s,.531,.28,.012,.018,P.SHADE)
		for z in [-.13,.137]:
			var leg=piece()
			leg.position=beast.position+Vector3(s*.061,.312,z)
			leg.pole(0,-.147,0,.022,.298,P.WOOD)
			leg.pole(0,-.287,.008,.028,.047,P.SHADE)
			seal(leg)
			legs.append(leg)
	seal(beast)
	bags=piece()
	bags.position=beast.position
	bags.box(0,.45,0,.226,.044,.24,P.RED)
	for s in [-1,1]:
		bags.pole(s*.145,.361,0,.094,.176,P.REED,84)
		bags.pole(s*.145,.45,0,.078,.037,P.FLAX)
	seal(bags)

func roll(phase,moving,amount):
	pose(phase,1. if moving else 0.,-1.,0.,0.)
	bags.visible=amount>0
	for j in legs.size():
		legs[j].rotation.x=sin(phase*.62+j*1.57)*.34 if moving else 0.
	beast.position.y=.012*abs(sin(phase*.62)) if moving else 0.
	bags.position.y=beast.position.y
var prev109
var goal109
func smooth109(changed,alpha):
	if changed:
		prev109=goal109
		goal109=transform
		if prev109==null or prev109.origin.distance_squared_to(position)>1.5: prev109=goal109
	if goal109!=null: transform=prev109.interpolate_with(goal109,alpha)
