extends "res://view/carrier89.gd"

var render_parts=[]
static var outfits={}
func dress(role,seed_id):
	var key=Vector2i(role,seed_id%12)
	if outfits.has(key):
		var kit=outfits[key]
		cloth=kit[0]
		body=from_meshes(kit[1])
		for i in 2:
			feet.append(from_meshes(kit[2]))
			arms.append([from_meshes(kit[3]),from_meshes(kit[4])])
		if role==1: jug=from_meshes(kit[5])
		scale=kit[6]
		return
	build_outfit(role,seed_id)
	outfits[key]=[cloth,meshes_of(body),meshes_of(feet[0]),meshes_of(arms[0][0]),meshes_of(arms[0][1]),meshes_of(jug) if jug else [],scale]

func build_outfit(role,seed_id):
	cloth=[P.RED,P.WOOL,P.REED,P.POT,P.ASH,P.FLAX][seed_id%6]
	if role==4: cloth=P.FLAX
	if role==5: cloth=P.FLAX
	if role==6: cloth=P.RED
	body=piece()
	body.pole(0,.015,0,.102,.223,cloth,78)
	body.pole(0,.028,0,.099,.025,P.WOOD)
	body.pole(0,-.083,0,.105,.016,P.FLAX)
	body.box(0,.198,0,.14,.138,.14,P.BRICK)
	body.box(0,.21,-.052,.153,.135,.06,P.WOOD)
	body.pole(0,.263,0,.102,.071,P.WOOD if role==0 else P.FLAX,76)
	body.pole(0,.244,0,.104,.024,cloth)
	for side in [-1,1]: body.box(side*.032,.21,.071,.016,.017,.008,P.ASH)
	if role==0:
		body.box(0,.06,-.103,.148,.13,.068,P.WOOD)
		body.box(0,.086,-.142,.148,.049,.013,P.REED)
	elif role==1 or seed_id%4==0:
		body.box(0,.15,-.094,.154,.229,.039,P.FLAX)
	else: body.box(0,.151,.064,.116,.062,.04,P.WOOD)
	if role>=4:
		body.pole(0,-.05,0,.112,.147,cloth,86)
		body.pole(0,-.115,0,.113,.018,P.RED if role==5 else P.POT)
		body.box(0,.146,.063,.106,.081,.041,P.WOOD)
		body.pole(0,.278,0,.101,.066,cloth,78)
		body.pole(0,.258,0,.105,.024,P.REED if role==5 else P.ASH)
		for x in [-.047,.047]:
			body.box(x,.046,.089,.032,.186,.018,P.RED if role==5 else P.POT)
		body.box(0,.051,.102,.103,.033,.02,P.REED)
	seal(body)
	for side in [-1,1]:
		var foot=piece()
		foot.pole(0,-.061,0,.026,.116,P.BRICK)
		foot.box(0,-.114,.015,.061,.038,.098,P.WOOD)
		seal(foot)
		feet.append(foot)
		arms.append([link(cloth,.034),link(P.BRICK,.024)])
	if role==1:
		jug=piece()
		jug.pole(0,0,0,.08,.098,P.REED,132)
		jug.pole(0,.05,0,.106,.019,P.WOOD)
		jug.pole(0,.062,0,.092,.015,P.RED)
		seal(jug)
	scale=Vector3.ONE*(.78 if role==0 else 1.+.055*(seed_id%3))

func stride(phase,motion):
	body.position.y=.18+.013*absf(sin(phase))*motion
	body.rotation.y=.1*sin(phase)*motion
	for i in 2:
		var side=2*i-1
		var swing=side*sin(phase)*motion
		feet[i].position=Vector3(.042*side,.137+.031*maxf(0.,side*cos(phase))*motion,.068*swing)
		feet[i].rotation.x=-.19*swing
		var shoulder=body.transform*Vector3(.079*side,.104,0)
		var elbow=shoulder+Vector3(.039*side,-.092,-.049*swing)
		var hand=elbow+Vector3(.004*side,-.083,.044-.044*swing)
		if jug and i==1:
			hand=Vector3(.143,.186,.12)
			jug.position=hand+Vector3(.015,-.079,.033)
		span(arms[i][0],shoulder,elbow)
		span(arms[i][1],elbow,hand)

# Две части руки сходятся в локте. Конечная точка задаётся в координатах фигуры.
func gesture(i,target):
	var side=2*i-1
	var shoulder=body.transform*Vector3(.079*side,.104,0)
	var delta=target-shoulder
	var reach=clampf(delta.length(),.06,.222)
	var axis=delta.normalized()
	var hand=shoulder+axis*reach
	var out=Vector3(side*.55,-1.,-.2)
	var elbow=(hand+shoulder)*.5+out.slide(axis).normalized()*sqrt(maxf(0.,.112*.112-reach*reach*.25))
	span(arms[i][0],shoulder,elbow)
	span(arms[i][1],elbow,hand)
	return hand
