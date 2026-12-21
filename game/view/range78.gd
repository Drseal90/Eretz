extends "res://view/range77.gd"
# Boundaries are in roof coordinates, so the shadow follows each individual step.
var roofs=PackedVector2Array()
func mass(x,z,w,d,y,top,paint,cap="",clip=.062):
	var base=vertices.size()
	super.mass(x,z,w,d,y,top,paint,cap,clip)
	if vertices.size()==base or w<.4 or d<.4: return
	roofs.resize(vertices.size())
	for i in range(base,base+8):
		var p=vertices[i]
		roofs[i]=Vector2((p.x-x)*2./w,(p.z-z)*2./d)
func finish_map(arrays):
	roofs.resize(vertices.size())
	var rank=home.rank
	var mix_amount=1. if farthest else .53
	for i in vertices.size():
		uv[i]=Vector2(uv[i].x,rank)
		var c=colors[i]
		var p=vertices[i]
		var up=normals[i].y>.72
		var warm=c.r>c.g and c.g>c.b
		var neutral=warm and c.g>.38 and c.g>c.r*.545
		var leaf=c.g>c.r
		if leaf:
			c=c.lerp(Color("485e2c"),.28*mix_amount)
		if rank==1:
			if c.g<.31 and c.r<.55: c=c.darkened(.25)
			if c.g>.72: c=c.lerp(Color("edc18a"),.42)
		elif rank==2:
			if neutral and p.y>.32:
				c=c.lerp(Color("eba640") if up else Color("ba693b"),mix_amount*(.48 if up else .54))
		elif rank==3:
			if p.y<.11 and up: c=c.lerp(Color("73432d"),.66)
			elif neutral:
				c=c.lerp(Color("c5c7b2") if up else Color("a7a68f"),.73*mix_amount)
			elif warm and up and c.r>.6: c=c.lerp(Color("a47c52"),.32)
		elif rank==4:
			if neutral and p.y>1.24:
				c=c.lerp(Color("8a3320") if up else Color("a25336"),.71*mix_amount)
			if up and p.y>1.62 and neutral and (absf(roofs[i].x)>.7 or absf(roofs[i].y)>.7):
				c=c.lerp(Color(["98482f","592619","a64c2d","cc773e","a05339","916440","7f3325","d98a4b","ae5034","a43a25"][plan]),.39)
			if up and p.y>.73 and p.y<1.1: c=c.lerp(Color("eabd7c"),.43)
		elif rank==5:
			if p.y<.13 and up: c=c.lerp(Color("693b2b"),.68)
			if up and p.y>2.23 and neutral and absf(p.x)<1.15:
				c=c.lerp(Color(["bd6939","ffedc1","c15d32","d5964c","ae9143","a46234","fff0ca","9b522f","bd7536","e19c56"][plan]),.37)
			if neutral and p.y>1.42 and absf(p.x)>1.04:
				c=c.lerp(Color("ffefd3"),.79*mix_amount)
		elif rank==6 and neutral:
			c=c.lerp(Color("d9b174"),.24*mix_amount)
		elif rank==7 and warm and c.g<.32 and c.r>.57:
			c=c.lerp(Color("af291a"),.34)
		colors[i]=c
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=roofs
	arrays[Mesh.ARRAY_COLOR]=colors
# Dark goat hair and continuous stitched light strips differ from flat work shades.
func fabric(i,j):
	match plan:
		0: return "281b19" if i not in [6,24] else "965636"
		1: return "5a3124" if i<8 or i>=24 else "fff0c9"
		2: return "f4ce8d" if i in [4,6,8,22,24,26] else "34201d"
		3: return "a52c20" if j>=4 else "dba753"
		4: return "2e211e" if i<16 else "d49a44"
		5: return "e1b77f" if j<6 else "38241f"
	return super.fabric(i,j)
func cover(x,z,w,d,low,y,col,stripes=false):
	var tone=col
	if home.rank==2 and col!=VINE:
		if plan==3: tone="784825"
		if plan==5: tone="bb5223" if x<-.4 else "efb043"
		if plan==8: tone="f4bd65"
		if plan==9: tone="713320"
	super.cover(x,z,w,d,low,y,tone,stripes)
	if home.rank==2 and plan in [3,9] and col!=VINE:
		if plan==3: mass(x,z+.249,w,.235,y+.038,y+.087,SLIP)
		else: mass(x-.196,z,.211,d,y+.041,y+.081,REED_COLOR)
	if home.rank==4 and plan==1 and y>1.42:
		mass(x,z,.483,d,y+.075,y+.128,LINEN)
	if home.rank==5 and plan in [1,5,8] and y>2.4:
		var cloth=[MADDER,FLEECE,LINEN][[1,5,8].find(plan)]
		var trim=[MADDER,LINEN,FLEECE][[1,5,8].find(plan)]
		if plan==8:
			mass(x,z+.28,w,.326,y+.048,y+.09,trim)
		elif plan==1:
			for sign_x in [-1,1]: mass(x+sign_x*.79,z,.209,d,y+.04,y+.085,cloth)
		else: mass(x,z,.347,d,y+.04,y+.091,trim)
func cottage():
	super.cottage()
	# Low sun-dried brick plinth. Leave a break facing the road.
	for s in [-1,1]:
		mass(.84*s,-.074,.141,1.654,floor_y,.207,TAN,"e5a960")
		mass(.635*s,.745,.547,.151,floor_y,.196,TAN,EARTH)
	mass(0,-.852,1.788,.158,floor_y,.234,TAN,EARTH)
	if plan==0:
		mass(.358,-.436,.654,.564,.728,.814,CLAY,SLIP)
	elif plan==2:
		mass(.789,-.221,.194,1.339,.877,1.101,TAN,SLIP)
		mass(.359,-.198,.611,.843,.922,.985,WOOD,"a74321")
	elif plan==5:
		mass(.395,-.347,.794,.79,.786,.838,CLAY,"f9c566")
	elif plan==8:
		mass(.614,.519,.57,.093,.71,.812,WOOD,SLIP)
func enclosure():
	super.enclosure()
	var height=[.32,.473,.422,.364,.311,.54,.489,.544,.38,.502,.37,.55][plan]
	for s in [-1,1]:
		mass(s*1.114,.529,.242,1.432,.031,.054,"70412b")
		mass(s*.809,1.117,.79,.238,.033,.055,"70412b")
		mass(s*1.31,1.295,.293,.31,height-.07,height+.179,STONE,LINEN)
func span68(x,z,w,d,base_y,h,col,band=false):
	if home.rank==3:
		if plan==2 and h>1.3: w=1.764; x=-.428; h=1.263; col="835432"
		if plan==4 and h>1.3: h=1.221; col="e1be81"
		if plan==4 and absf(x)<.1: d=.482; z=-.322
		if plan==8 and absf(x)<.2: d=.43; z=-.09
		if plan==10 and z>.0: d=.454; z=-.076
	if home.rank==7 and plan==1: col="ebbc70"
	super.span68(x,z,w,d,base_y,h,col,band)
func top_room(x,z,w,d,y,wall,cap):
	super.top_room(x,z,w,d,y,wall,cap)
	# A deep shadow beneath the upper storey, visible from all four streets.
	mass(x,z,w+.088,d+.088,.883,1.048,WOOD,"633321")
	if plan==8: mass(x,z,w+.031,d+.023,y+.012,y+.21,CLAY,FIRED)
func relief(factor,tint,strength):
	if home.rank==3:
		# The working yard stays open. A continuous stone cap stops at the doorway.
		var lip=[.32,.473,.422,.364,.311,.54,.489,.544,.38,.502,.37,.55][plan]+.038
		for side in [-1,1]:
			mass(side*1.269,.671,.31,1.335,lip-.082,lip+.037,"acac96","faf0cf")
			mass(side*.86,1.285,1.107,.303,lip-.077,lip+.041,"a7a38a","faf0cf")
			mass(side*.369,1.299,.224,.276,lip+.144,lip+.274,WOOD,STONE)
		if plan==2:
			mass(.898,-.957,.629,.682,.912,1.005,"764024")
		if plan==4:
			mass(0,-.951,.692,.713,.944,1.033,WOOD)
		if plan==8:
			mass(-.831,-.916,.64,.607,.921,1.053,"8b482a")
	if home.rank==4:
		var a=home.UPPER[plan] if plan else [1.951,1.639,-.24,0,1,1.625]
		var x=a[2]
		var y=a[5]
		var z=-1.277+a[1]*.5
		if plan==1:
			mass(x,-.515,.41,1.32,1.879,1.971,"e8ad54")
			mass(-1.226,-.435,.192,1.723,1.87,2.246,CLAY,FIRED)
		if plan==2: mass(x,-.863,1.38,.518,1.663,1.742,WOOD)
		if plan==3: mass(x,-.423,.551,1.132,1.869,1.938,SLIP)
		if plan==8:
			mass(x,-.739,.988,.618,y+.205,y+.278,WOOD,BASKET)
			mass(.689,z,.191,1.054,y-.046,y+.406,CLAY,SLIP)
		if plan==9: mass(-.219,.481,1.927,.214,1.646,1.699,SLIP)
	if home.rank==5:
		var z=home.COURT[plan][1] if plan else .008
		var h=home.COURT[plan][4] if plan else 2.03
		for s in [-1,1]:
			var top=h-.103 if s>0 else h-.163
			if s<0 and plan in [2,5,7]: top=maxf(2.054,h+.045)
			if plan==7 and s>0: top=2.061
			var end=1.294 if s>0 or plan not in [1,3,8] else 1.121
			mass(s*1.063,end-.05,.77,.201,top-.181,top+.158,CHALK,LINEN)
			mass(s*1.063,end+.065,.568,.065,top-.573,top-.077,MADDER)
			mass(s*.781,(end+z)*.5,.165,end-z+.05,top+.076,top+.218,SLIP,LINEN)
			mass(s*1.126,-1.45,.417,.042,h-.48,h+.053,MADDER)
		if plan==5: mass(.611,-.599,.901,.707,h+.073,h+.142,BASKET)
		if plan==7: mass(0,-.883,1.892,.584,h+.073,h+.151,WOOD)
	super.relief(factor*1.093 if home.rank==4 else factor,tint,strength)
