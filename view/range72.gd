extends "res://view/range71.gd"
# Broad planes survive at one cell per eight pixels. All heights are local.
func pier(x,z,foot,top):
	mass(x,z,.346,.362,foot,foot+.16,STONE,CHALK)
	mass(x,z,.218,.235,foot+.146,top-.169,CHALK)
	mass(x,z,.368,.31,top-.285,top-.108,STONE)
	mass(x,z,.465,.36,top-.135,top,SLIP)
func hall(x,z,w,d,y,skin,finish,vents):
	block(x,z,w,d,floor_y,y,skin,finish)
	for side in [-1,1]:
		mass(x+side*(w-.121)*.5,z,.125,d,y-.014,y+.141,skin,SLIP)
		mass(x,z+side*d*.5,w,.083,y-.189,y-.088,WOOD)
	for j in vents:
		opening(x+w*((j+.5)/vents-.5),z-d*.5+.001,.262,y-.611,.279,-1)
func runner(x,z,w,d,y,cloth):
	mass(x,z,w,d,y,y+.041,cloth)
	for s in [-1,1]: mass(x+s*w*.393,z,w*.071,d,y+.038,y+.051,LIGHT)
func entry():
	for s in [-1,1]:
		mass(1.451*s,2.124,1.572,.283,floor_y,.661,STONE,CHALK)
		mass(s*.789,2.151,.423,.413,floor_y,1.126,STONE,SLIP)
		mass(s*.739,2.151,.559,.445,1.016,1.182,CHALK)
		mass(s*1.981,2.11,.424,.345,.627,.979,STONE,SLIP)
	mass(0,2.164,2.109,.409,1.136,1.278,WOOD,SLIP)
func passage(s,y,finish):
	mass(s*2.198,.906,.19,2.457,floor_y,y,STONE)
	for j in 4: mass(1.48*s,.039+.607*j,.157,.169,.029,y,CHALK)
	mass(s*1.853,.924,.992,2.502,y-.113,y+.075,WOOD,finish)
	mass(s*2.264,.924,.126,2.508,y+.071,y+.196,STONE,SLIP)
func palace():
	var h=[.335,.324,.408][plan]
	var end=[.685,.354,.607][plan]
	var start=[-.199,-.552,-.245][plan]
	var width=[1.929,1.676,1.878][plan]
	mass(0,0,4.492,4.487,floor_y,.055,[EARTH,"9f613a","bb7c4a"][plan])
	mass(0,start-.418,4.461 if plan!=1 else 2.47,.879,.053,h,STONE,CHALK)
	for j in 5:
		mass(0,start+(end-start)*(j+.5)/5.,width,(end-start)*.201+.009,.049,h-(h-.104)*j/5.,TAN,SLIP)
	if plan!=2: entry()
	match plan:
		0:
			# Central raised chamber, recessed side rooms, open processional approach.
			hall(0,-1.563,2.736,1.472,1.994,SLIP,EARTH,4)
			span68(0,-1.566,2.643,1.397,1.994,2.698,MADDER,true)
			runner(0,1.428,1.142,1.529,.06,MADDER)
			mass(0,-.589,4.319,.888,1.486,1.676,WOOD,BASKET)
			for s in [-1,1]:
				hall(1.808*s,-1.561,.899,1.437,1.321,STONE,LIGHT,1)
				passage(s,.994,SLIP)
				for x in [.571,1.766]: pier(s*x,-.421,h,1.512)
				mass(1.143*s,-.309,.497,.085,.466,1.5,MADDER)
				mass(.971*s,.986,.361,.355,.041,.441,STONE,UMBER,.144)
		1:
			# Tall paired suites, the transverse hall stays below their roof terraces.
			hall(0,-1.683,2.456,1.234,1.596,EARTH,"8f4025",3)
			mass(0,-.807,2.464,.657,1.426,1.603,WOOD,FIRED)
			runner(0,1.263,.636,1.794,.059,FIRED)
			for s in [-1,1]:
				var x=1.777*s
				hall(x,-.977,1.098,2.645,2.414,STONE,EARTH,2)
				mass(x,-.977,1.113,2.66,1.106,1.223,WOOD)
				span68(x,-.988,1.092,2.573,2.414,2.935,BASKET)
				for t in [-1,1]:
					mass(x,-.991+t*.817,1.094,.143,2.973,3.013,WOOD)
					pier(x+t*.337,.652,.049,1.174)
				mass(x,.533,1.141,.609,1.159,1.288,WOOD,EARTH)
				mass(x,.784,.659,.135,.708,1.403,MADDER)
				mass(x,.307,.838,.14,2.321,2.964,FLEECE)
				pier(.735*s,-.644,h,1.455)
				mass(2.189*s,1.288,.196,1.86,floor_y,.784,TAN,STONE)
				mass(1.896*s,1.427,.332,.859,.048,.294,WOOD)
				for j in 4:
					var px=s*2.332
					var zz=-1.848+j*.526
					mass(px,zz,.022,.232,1.683,2.021,DARK)
		2:
			# Two column lines on the raised landing and a full-width street portico.
			hall(0,-1.652,4.537,1.301,2.066,STONE,"914329",6)
			mass(0,-.579,4.537,1.083,1.842,2.031,WOOD,UMBER)
			mass(0,.029,4.297,.665,1.46,1.652,WOOD,CHALK)
			mass(0,1.941,4.594,.948,1.598,1.822,WOOD,SLIP)
			mass(0,2.196,4.332,.196,2.152,2.335,STONE,CHALK)
			for j in 6: mass((j-2.5)*.778,2.197,.16,.165,1.814,2.184,CHALK)
			for j in 4: mass(0,.771+.216*j,1.369,.194,.055,.101,STONE,CHALK)
			for s in [-1,1]:
				passage(s,1.097,EARTH)
				for x in [.583,1.267,1.982]: pier(x*s,-.339,h,1.874)
				for x in [.821,1.737]: pier(x*s,.037,h,1.488)
				for x in [.729,1.949]: pier(x*s,1.712,.03,1.634)
				mass(s*1.449,2.146,1.441,.276,floor_y,1.637,STONE)
				mass(s*1.308,1.605,.49,.112,.678,1.607,MADDER)
				mass(s*2.112,-1.646,.214,1.198,2.058,2.381,CHALK)
				mass(s*1.196,1.243,.426,.464,.031,.478,VINE)

