extends "res://view/range73.gd"
# Preserve the plan-specific roof work. Scale the complete assembly about the plot.
func relief(factor,tint,strength):
	for i in vertices.size():
		var p=vertices[i]
		if p.y<=0.: continue
		if normals[i].y>.9 and colors[i].r>colors[i].g and colors[i].b<colors[i].g:
			if home.rank==4 and p.y>1.36 and colors[i].g>.38 and colors[i].r>colors[i].g: colors[i]=colors[i].lerp(Color("964729"),.46)
			if home.rank==5 and p.y>1.76: colors[i]=colors[i].lerp(Color("ffedc3"),.3)
			if home.rank==3 and p.y>.23: colors[i]=colors[i].lerp(Color("eed4a5"),.19)
		if p.y>.21 and normals[i].y<.5 and colors[i].g>.48 and colors[i].r>colors[i].g:
			colors[i]=colors[i].lerp(Color(tint),strength)
		p.y*=factor
		vertices[i]=p
func courtyard():
	super.courtyard()
	var h=[.32,.473,.422,.364,.311,.54,.489,.544,.38,.502,.37,.55][plan]
	for s in [-1,1]:
		mass(s*1.314,0,.251,2.754,h-.073,h+.041,STONE,LINEN)
		mass(s*.858,1.301,1.139,.27,h-.073,h+.041,STONE,LINEN)
		mass(s*.375,1.298,.251,.319,.033,h+.235,STONE,CHALK)
	mass(0,.896,.466,.998,.033,.044,TAN,"975631")
	relief(.83,"dfc695",.39)
func upper():
	super.upper()
	var end=.55 if plan==8 else .726
	var z=(end-1.295)*.5
	for s in [-1,1]:
		mass(-.24+s*1.059,z,.102,end+1.342,.68,.814,WOOD,TAN)
	mass(-.24,-1.302,2.163,.119,.68,.814,WOOD,TAN)
	relief(1.075,"c47946",.55)
func gallery():
	super.gallery()
	var a=home.COURT[plan] if plan else [4,.008,2,2,2.03,0,0]
	var z=a[1]
	var y=a[4]
	mass(0,z+.103,2.733,.177,y-.064,y+.133,"fff0cf","fff4da")
	mass(0,-.52,2.602,.05,1.009,y-.13,"593422")
	mass(0,-1.394,2.676,.07,y-.335,y-.106,WOOD)
	for j in a[0]:
		var x=2.45*(float(j)/(a[0]-1)-.5)
		mass(x,z,.205,.198,.954,y-.131,CHALK)
		mass(x,-1.412,.157,.081,y-.359,y-.077,CHALK)
	for s in [-1,1]:
		mass(s*1.295,(z-1.344)*.5,.308,z+1.528,y+.067,y+.335,"ffefd6","fff4da")
		mass(s*1.369,-.95,.145,.855,.86,y+.113,"fff1d8")
		mass(s*1.443,-.95,.055,.536,1.16,y-.17,"9d3023")
		mass(s*1.219,z,.274,.244,.038,y-.071,"ffefd6")
		mass(s*1.343,-.926,.105,.811,1.216,1.302,WOOD)
	# Woven shade hung between the upper rear openings, clear of the roof.
	mass(0,-1.443,1.568,.048,1.052,1.531,"a33224")
	for s in [-1,1]: mass(s*.572,-1.472,.101,.021,1.063,1.522,LINEN)
	relief(1.16,"fff1d8",.74)
func estate():
	super.estate()
	var a=home.ESTATE[plan] if plan else [1.206,2.194,1.558,0,1]
	var x=-1.785+a[0]*.5
	for s in [-1,1]:
		mass(x+s*(a[0]*.5-.088),-1.765,.206,.206,.031,a[2]+.157,STONE,LINEN)
		if s>0: continue
		var u=s*1.48
		mass(u,1.351,.122,.129,.035,.804,WOOD)
		mass(u,1.351,.768,.695,.555,.929,"50632e","738637",.316)
		mass(u-.078,1.324,.528,.531,.88,1.121,VINE,"95a149",.241)
	relief(1.22,"f3d9a5",.46)
