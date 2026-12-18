extends "res://view/roofs62.gd"
# Variations in tamped earth, pale wash, darkened timber and woven cover.
const FINISH={
	3:["b98858","f1d5a0","a65f41","ddab78","edc288","a7684c","d89c56","efd296","b0764b","e1ad74","f3d7a7","bc8159"],
	5:["dba773","a66b4a","ead3ad","f2d39b","cf925d","a85737","ecd1a1","c08b5a","a97452","ebbb78"],
	6:["d0aa78","f5d3a2","d5935b","f0d9b3","ad6549","d9a56b"],
	7:["e3bf87","f2d9ae","ac7350"]}
var local_cap=""
func mineral(mat):
	if rank in FINISH and mat in [EARTH,LIME,ROOF,BRICK]:
		var cap=Color(FINISH[rank][plan] if local_cap=="" else local_cap)
		return super.mineral(mat).lerp(cap,.96 if mat==ROOF else (.43 if mat==LIME else .57))
	return super.mineral(mat)
func roof(x,z,w,d,y,material,lip=.108):
	if rank==3 and z>-.47:
		local_cap="97523c" if plan in [1,7,11] else "efc792"
	if rank==5 and plan==7 and z<-.5: local_cap="a35b35"
	if rank==5 and plan in [2,7] and z>-.5: local_cap="a35638" if plan==2 else "f4dba9"
	if rank==6 and x>0.: local_cap=["","bf7843","f0cb96","a56a43","efd8aa","a45338"][plan]
	if rank==7 and plan==1 and absf(x)<.1: local_cap="a6694c"
	if rank==7 and plan==2 and z>0.: local_cap="f6dba6"
	super.roof(x,z,w,d,y,material,lip)
	local_cap=""
func panel(a,b,c,d,mat,tone=1.):
	if rank==1 and part==1 and mat!=ASH:
		var x=(a.x+b.x+c.x+d.x)*.25
		var z=(a.z+b.z+c.z+d.z)*.25
		match plan:
			0: tone*=.69
			1:
				mat=FLAX if absf(x)<.508 else WOOL
				if absf(absf(x)-.416)<.073: mat=RED
			2: mat=FLAX if absf(absf(x)-.55)<.211 else WOOL
			3:
				mat=RED if z>-.656 else REED
				if z>.495 and absf(x)>.351: mat=FLAX
			4:
				mat=WOOL if x<0. else REED
				if absf(x)<.055: mat=ASH
			5:
				mat=FLAX if x>-.614 and x<.198 and z>-.648 and z<.316 else WOOL
				if absf(x+.34)<.06: mat=REED
	super.panel(a,b,c,d,mat,tone)
func camp():
	super.camp()
	if plan==5:
		reed_fence(-.837,-.036,1.501,.737)
		for j in 9: box(-.884+j*.051,.271,.741,.048,.543,.066,REED)
		box(-.682,.493,.747,.483,.043,.081,WOOD)
	if plan==3:
		box(0,.523,.744,1.043,.045,.053,WOOD)
func weaving_yard():
	super.weaving_yard()
	if plan==0: return
	var a=STONE[plan]
	var z=-1.326+a[1]*.5
	var y=a[4]+.056
	match plan:
		1:
			# Narrow storeroom, broad bare drying floor, dark lean-to.
			shade62(-.993,.466,.679,1.128,.867,.392,WOOL)
			box(0,y+.108,-1.228,1.914,.221,.137,NATIVE)
		2:
			arbor59(-.428,z,1.764,.696,y,.301,false)
		3:
			arbor59(-.336,z,1.792,1.042,y,.372,false,true)
		4:
			for s in [-1,1]: shade62(.877*s,z,.77,.692,y,.288,FLAX)
		5:
			shade62(-.714,z,.899,1.206,y,.442,RED)
			regional_roof(.188,-1.251,y,.649)
		6:
			# A low wash of sun-dried earth over a stepped store.
			box(-.31,y+.151,-1.239,1.416,.301,.116,NATIVE)
			for j in 3: box(-.493,y+.037,-1.038+j*.146,.936,.062,.117,BRICK)
			shade62(.668,z,.776,.762,y,.362,WOOL)
		7:
			box(0,y+.119,-1.253,2.531,.256,.141,BRICK)
		8:
			shade62(.46,z,1.351,1.103,y,.427,FLAX)
		9:
			shade62(-.325,z,1.593,.907,y,.458,WOOL)
			for j in 4: box(-.37,y+.124+.055*j,z-.319,1.232,.047,.028,REED)
		10:
			shade62(.0,z,2.475,1.033,y,.417,WOOL)
		11:
			regional_roof(-.325,-1.238,y,1.002)
func pillared_house():
	super.pillared_house()
	if plan==0: return
	var top=COURT[plan][4]+.055
	if plan in [1,4,6,9]:
		for sign_x in [-1,1]:
			box(sign_x*1.203,top*.5+.407,-1.351,.117,top-.822,.097,WOOD if plan==9 else NATIVE)
	if plan in [5,7,8]: box(0,1.109,-1.362,2.651,.133,.073,EARTH if plan==7 else WOOD)
	if plan==1: box(0,1.362,-1.37,2.568,.141,.068,WOOD)
	var front=COURT[plan][1]
	match plan:
		1: shade62(0,-.556,2.444,1.336,top,.545,FLAX)
		2:
			# A short return over the stone annex.
			box(-1.006,.915,.426,.618,.098,1.013,NATIVE)
			chamber(-1.006,.426,.604,1.013,.957,.692,LIME,0.,0,false,.208)
			roof(-1.006,.426,.611,1.024,1.651,EARTH,.124)
			shade62(.723,-.845,1.006,.845,top,.509,RED)
		3:
			rail(0,top,-1.136,2.374)
			for j in 3: box(0,top+.024,-.476+j*.099,1.754,.044,.091,REED)
		4:
			arbor59(-.498,-.589,1.485,1.24,top,.49,false,true)
			box(.692,top+.147,-.62,.113,.301,1.145,EARTH)
			for j in 3: box(.992,top+.048,-.965+j*.243,.35,.074,.219,REED)
		5:
			shade62(-.672,-.653,1.118,1.214,top,.497,WOOL)
			rail(.61,top,-1.142,.886)
			box(-1.337,1.826,.516,.051,.057,1.195,WOOD)
			for j in 15: box(-1.336,1.625,.014+j*.073,.028,.387+.027*sin(j*1.7),.075,RED,0.,.91+.07*cos(j))
		6:
			for s in [-1,1]:
				shade62(s*.797,-.493,.771,1.186,top,.369,FLAX)
				drape(s*.797,top+.236,.119,.746,.277,RED)
		7:
			# Upper walk on the second wing, framing a slit of open sky.
			box(0,top+.086,-1.231,2.449,.182,.129,NATIVE)
			box(1.009,.936,.497,.642,.074,1.217,ROOF)
			# The permanent right gallery roof spans this bay.
			rail(1.009,.98,1.068,.552)
		8:
			arbor59(.309,-.541,1.842,1.313,top,.478,false)
			box(-.843,top+.149,-.56,.107,.313,1.244,BRICK)
		9:
			shade62(.0,-.583,2.517,1.219,top,.521,RED)
			for s in [-1,1]: drape(.818*s,top-.466,front+.102,.674,.632,RED,1)
			for j in 11: box((j-5)*.184,top+.409,-1.174,.181,.222,.023,RED if j%5 else FLAX)
			for s in [-1,1]:
				rod(Vector3(.986*s,top,-1.049),Vector3(.986*s,top+.388,front-.187),.04,WOOD)
func high_vents(x,z,top,width,count):
	if rank==6: return # Coordinated with projecting masonry in estate76.
	# Small shaded vents below the rear roof beam leave a solid lower wall.
	box(x,top-.117,z,width,.061,.062,WOOD)
	for j in count:
		var px=x+width*((j+.5)/count-.5)
		box(px,top-.36,z,.201,.194,.034,SHADE)
		timber_screen(px,top-.36,z-.026,.196,.207)
		box(px,top-.489,z,.259,.051,.081,NATIVE)
func compound():
	super.compound()
	if plan==0:
		high_vents(-1.166,-1.758,1.556,1.105,2)
		part=1
		for i in 7:
			box(.56,.831,-1.523+i*.084,1.744,.027,.079,BRICK,0.,.897+.033*(i%3))
		part=0
		return
	var a=ESTATE[plan]
	var x=-1.785+a[0]*.5
	var y=a[2]+.055
	high_vents(x,-1.772,a[2],a[0]-.119,3 if a[0]>1.9 else 2)
	if plan in [2,5]: high_vents(.5*a[0],-1.759,1.942 if plan==2 else 1.429,3.41-a[0],3)
	match plan:
		1:
			arbor59(x,-.962,1.29,1.547,y,.504,false,true)
			arbor59(.669,-1.243,1.997,.803,.877,.511,false,true)
		2:
			for s in [-1,1]: box(-.113+s*.065,2.078,-1.153,.076,.242,1.042,LIME)
		3:
			shade62(-1.024,-1.113,1.067,.917,y,.613,RED)
			box(x,y+.132,-1.662,2.344,.31,.127,CUT)
			for s in [-1,1]:
				box(x+s*1.095,y+.133,-1.164,.083,.271,1.052,CUT)
			# Stone cheek walls of the reception stair.
			for s in [-1,1]:
				for j in 9: base(.458+s*.344,-.122+j*.12,.104,.121,1.002-.09*j)
		4:
			rail(.676,.891,-1.667,1.968)
		5:
			arbor59(1.032,-1.258,1.327,.837,1.497,.486,false,true)
			for k in 4: box(-.052,y+.069,-1.315+k*.18,.494,.065,.126,REED)
func audience_hall():
	super.audience_hall()
	if plan==0: high_vents(0,-2.281,1.932,2.604,4)
	elif plan==1:
		high_vents(0,-2.291,1.575,2.317,3)
		for s in [-1,1]:
			high_vents(1.762*s,-2.273,2.333,.978,2)
			box(1.762*s,1.184,-2.283,1.073,.089,.102,BRICK)
	else:
		high_vents(0,-2.279,2.019,4.376,6)
		for j in 5: box((j-2)*.736,1.147,-2.292,.134,1.498,.132,NATIVE)
	match plan:
		0:
			# Central royal textile canopy above the reception room.
			shade62(0,-1.568,2.852,1.504,1.996,1.121,RED)
			for s in [-1,1]: banner(s*1.702,.946,-.274,.413,.942)
		1:
			for s in [-1,1]:
				var x=1.762*s
				arbor59(x,-.987,1.012,2.401,2.39,.692,false)
				for end in [-1,1]: box(x,3.102,-.987+end*.777,1.019,.057,.099,WOOD)
				box(x,2.964,.209,.967,.154,.061,WOOD)
				drape(x,2.729,.237,.806,.574,WOOL,1)
		2:
			# Long open sun screen above the outer portico.
			for j in 6: post((j-2.5)*.754,2.169,1.783,2.226,NATIVE,.069)
			box(0,2.229,2.169,4.238,.155,.189,CUT)
			for s in [-1,1]: box(s*2.129,2.213,-1.649,.193,.31,1.158,EARTH)
