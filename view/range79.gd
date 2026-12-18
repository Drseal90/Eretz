extends "res://view/range78.gd"
func fabric(i,j):
	if plan==5: return "ffdda1" if i>=4 and i<20 and j>=2 and j<14 else "231817"
	return super.fabric(i,j)
func cloth(i,j):
	var p=super.cloth(i,j)
	if plan==5:
		p.x*=1.058
		p.y+=.17*sin(PI*j/16.)*(1.-i/32.)
	return p
func tent():
	super.tent()
	if plan==5:
		# Turn the high windbreak around the sheltered entrance.
		mass(-.684,.758,.526,.118,.0,.614,WOOD,REED_COLOR)
		mass(-.863,-.069,.152,1.692,.578,.785,REED_COLOR,BASKET)
		mass(-.816,-.082,.065,.064,floor_y,cloth(2,8).y,WOOD)
func cottage():
	super.cottage()
	if plan==2:
		mass(-.466,-.51,.871,.748,.487,.706,TAN,"e99e3c")
		for j in 3: mass(-.74+.266*j,-.506,.221,.46,.704,.779,WOOD,"9f4524")
		mass(.408,-.266,.936,1.332,.926,1.017,CLAY,"fbb04d")
		cover(-.454,-.218,.96,1.39,.574,1.158,MADDER)
		mass(.423,-.187,.953,1.439,1.011,1.086,CLAY,BASKET)
		mass(.791,-.167,.191,1.415,1.079,1.23,CLAY,SLIP)
		mass(.414,-.761,.957,.235,1.012,1.314,CLAY,"bd5528")
func relief(factor,tint,strength):
	if home.rank==4:
		if plan==2:
			cover(-.229,-.851,2.138,1.103,1.694,2.102,MADDER)
			mass(-.229,-.891,2.157,.221,2.119,2.183,WOOD)
			mass(1.218,-.199,.107,.692,.834,1.017,WOOD)
		if plan==6:
			cover(-.794,-.354,1.158,1.927,1.911,2.288,FLEECE)
			mass(.337,-.676,.984,1.207,1.466,1.551,EARTH,BASKET)
			cover(.364,-.533,1.091,1.584,1.583,2.026,BASKET)
			mass(-.227,-.671,.151,1.236,1.399,1.565,DARK)
	super.relief(factor,tint,strength)
	if home.rank==4 and plan==6:
		# Let the two eaves project beyond the party wall in distant views.
		for i in vertices.size():
			var p=vertices[i]
			if p.y<1.5: continue
			var eave=smoothstep(1.5,2.31,p.y)
			p.x*=1.+.191*eave
			p.z=(p.z-.232)*(1.+.158*eave)+.232
			vertices[i]=p
func finish_map(arrays):
	super.finish_map(arrays)
	if home.rank==4 and plan in [2,6] or home.rank==2 and plan==2 or home.rank==1 and plan==5:
		for i in vertices.size():
			var p=vertices[i]
			if home.rank==1 and colors[i].g>.56:
				colors[i]=Color("ffdd9c")
				uv[i].y=1.2
			if home.rank==2 and p.y>.68:
				uv[i].y=2.2
				colors[i]=Color("ffbc51") if p.x>-.074 else Color("ac3921")
			if home.rank==4 and p.y>1.56:
				uv[i].y=4.2 if plan==2 else 4.3
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_COLOR]=colors
