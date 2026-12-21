extends "res://view/range70.gd"
# Modest domestic gateways. Keep the monumental stair and capitals exclusive to the palace.
func precinct():
	var h=[.411,.536,.563,.504,.617,.488][plan]
	var paving=["aa7245","824e2c","edbd78","e7c38b","915335","b38655"][plan]
	mass(0,0,3.52,3.436,floor_y,.035,paving)
	for s in [-1,1]:
		mass(1.744*s,0,.157,3.459,floor_y,h,STONE,CHALK)
		mass(s*1.107,1.698,1.414,.201,floor_y,h,STONE,SLIP)
		mass(s*.428,1.68,.202,.297,.022,.808,EARTH,CHALK)
	mass(0,1.691,1.198,.408,.726,.872,WOOD,REED_COLOR)
	if plan!=3: mass(0,.82,.458,1.682,.034,.055,EARTH,STONE)
	for j in 3:
		var x=.691+j*.381
		var z=.844+.061*sin(j*3.6)
		mass(x,z,.461,.544,.031,.399+.075*j,VINE,"839339",.2)
	for s in [-1,1]:
		mass(1.523*s,1.371,.358,.397,.033,.628,VINE,"808936",.149)
func reception_stair(x,start):
	if plan==0:
		for j in 6: mass(-.353-j*.166,1.172,.172,.44,.034,.142*(1+j),TAN,SLIP)
		mass(-1.369,1.121,.387,.462,.037,.862,STONE)
	elif plan==3:
		for j in 7:
			var z=start+.073+j*.163
			var h=.906-j*.12
			mass(x,z,.692,.171,.03,h,EARTH,SLIP)
			for s in [-1,1]: mass(x+.379*s,z,.142,.17,.031,h+.201,STONE,CHALK)
	elif plan==5:
		for j in 4: mass(x,start+.087+j*.162,.477,.173,.032,.923-j*.148,TAN,LINEN)
		mass(x,start+.834,.484,.414,.031,.394,STONE,CHALK)
		for j in 3: mass(x-.317-j*.156,start+.834,.168,.416,.032,.31-j*.097,TAN,LINEN)
	else:
		var d=minf(1.157,1.54-start)
		for j in 6: mass(x,start+(j+.5)*d/6.,.472,d/6.+.009,.031,.89-j*.137,TAN,SLIP)
func estate():
	precinct()
	var a=home.ESTATE[plan] if plan else [1.206,2.194,1.558,0,1]
	var x=-1.785+a[0]*.5
	var z=-1.763+a[1]*.5
	var g=a[0]*.5
	var w=3.556-a[0]
	var h=[.793,.846,1.95,.857,.874,1.499][plan]
	var d=1.298 if plan==2 else .951
	var y=a[2]
	var front=-1.763+a[1]
	var cap=["bb7943","d19654","ffdfa5","ffe6b7","b96d3e","a95132"][plan]
	block(x,z,a[0],a[1],floor_y,y,CHALK if plan!=4 else CLAY,cap)
	block(g,-1.758+d*.5,w,d,floor_y,h,EARTH if plan!=2 else STONE,["bf6537",TAN,SLIP,"9d512b",CHALK,FIRED][plan])
	mass(x,-1.773,a[0],.099,.768,.887,WOOD)
	mass(x-a[0]*.5,z,.079,a[1],.764,.878,WOOD)
	if plan in [2,5]: mass(g,-1.771,w,.091,.763,.899,WOOD)
	for s in [-1,1]:
		mass(x+s*(a[0]*.5-.088),z,.121,a[1],y-.031,y+.149,STONE,CHALK)
		mass(x+s*(a[0]*.5-.111),front+.393,.179,.18,.034,.858,STONE)
		mass(x+s*(a[0]*.5-.111),front+.393,.117,.12,.824,y-.052,WOOD)
	mass(x,front+.235,a[0],.562,.807,.923,WOOD,EARTH)
	mass(x,front+.203,a[0]+.046,.596,y-.149,y-.012,WOOD,SLIP if plan in [1,4,5] else BASKET)
	mass(x-.136,front+.478,a[0]*.518,.086,.789,1.224,FLEECE)
	reception_stair(x+a[0]*.5-.235,front+.444)
	match plan:
		0:
			span68(x,-.873,1.334,1.866,y,2.242,SLIP,true)
			cover(1.09,-.149,1.311,1.469,.033,.903,VINE)
			mass(.562,-1.288,1.792,.583,h,h+.049,FIRED)
		1:
			span68(x,-.945,1.494,1.711,y,2.286,VINE)
			span68(.663,-1.247,2.139,.979,h,1.425,VINE)
			cover(1.097,.034,1.254,1.24,.03,1.033,VINE)
			# Shaded vine walk beside the path. The central gate stays clear.
			mass(-1.344,.858,.823,1.082,.033,.288,STONE,"693b20")
			cover(-1.344,.858,.827,1.084,.289,1.061,VINE)
			for i in colors.size():
				var c=colors[i]
				if c.g>c.r: colors[i]=Color(c.r*.67,c.g*.827,c.b*.881)
		2:
			span68(x,-1.145,1.514,1.202,y,2.712,MADDER,true)
			span68(g,-1.145,1.488,1.202,h,2.392,MADDER,true)
			mass(-.119,-1.128,.208,1.224,y,y+.354,CHALK)
			block(1.217,.045,1.017,1.058,.034,.837,STONE,FIRED)
			cover(-1.274,.622,.919,1.166,.036,.884,VINE)
		3:
			cover(-1.273,.618,.899,1.201,.033,.937,VINE)
			cover(1.214,.065,1.035,1.137,.031,1.073,SLIP,true)
			span68(-1.024,-1.113,1.067,.917,y,2.615,MADDER,true)
			mass(x,-1.646,2.427,.211,y,y+.413,STONE,LINEN)
			for s in [-1,1]: mass(x+1.132*s,-1.162,.176,1.144,y,y+.351,STONE,SLIP)
		4:
			span68(x,z,1.226,1.958,y,2.552,FLEECE)
			span68(g+.104,-1.264,2.092,.89,h,1.523,VINE)
			for s in [-1,1]: mass(x+s*.413,z,.117,1.941,2.589,2.623,LINEN)
			cover(1.093,.063,1.239,1.288,.034,.986,VINE)
		5:
			span68(x-.371,z,1.308,1.438,y,2.551,VINE)
			span68(1.038,-1.264,1.421,.969,h,2.068,VINE)
			cover(1.114,.042,1.188,1.234,.033,1.066,SLIP,true)
			for j in 3: mass(-.047,-1.379+j*.246,.512,.178,y,y+.105,REED_COLOR)
