extends "res://view/range65.gd"
# At 1080p a cell is about 8 pixels. Keep the main construction seams wider than a pixel.
const FLEECE="37221e"
const MADDER="b6321c"
const SLIP="ffecc1"
const FIRED="963f24"
const BASKET="e3a143"
func cottage():
	var u=1. if farthest else .5
	match plan:
		0:
			# The kiln mouth and pale rim read as a single round mass beside the work shade.
			block(-.07,-.38,1.48,1.,floor_y,.726,CLAY,FIRED)
			cover(-.496,.42,.86,.838,0,.696,BASKET)
			mass(.473,.469,.849,.839,floor_y,.405,FIRED,SLIP,.24)
			mass(.473,.469,.565,.566,.402,.501,WOOD,FLEECE,.22)
		1:
			block(-.409,-.182,.841,1.44,floor_y,.873,CLAY,WOOD)
			cover(-.409,-.166,.923,1.478,.874,1.253,BASKET)
			for z in [-.56,.243]: mass(-.409,z,.932,.155,1.276,1.328,WOOD)
			mass(.79,-.138,.118,1.41,floor_y,.466,TAN,REED_COLOR)
		2:
			block(.421,-.235,.931,1.325,floor_y,.923,CLAY,SLIP)
			block(-.481,-.553,.817,.66,floor_y,.49,TAN,FIRED)
			mass(.421,-.76,.944,.224,.923,1.273,EARTH,SLIP)
			for j in 3: mass(-.732+j*.251,-.539,.239,.343,.49,.684,CLAY,DARK,.092)
		3:
			block(0,-.513,1.807,.755,floor_y,.751,CLAY,SLIP)
			mass(0,-.806,1.79,.165,.751,1.094,EARTH,SLIP)
			cover(0,.331,1.897,1.011,0,.669,FLEECE)
		4:
			# A strip of shadow between the two packed-earth roofs, no third storey.
			mass(0,-.214,.361,1.219,floor_y,.533,DARK)
			for s in [-1,1]:
				var y=.889 if s<0 else .828
				block(.508*s,-.216,.784,1.327,floor_y,y,CLAY,SLIP)
				mass(.508*s,-.22,.652,1.106,y,y+.04,SLIP)
			mass(-.508,-.22,.328,.485,.924,.985,CLAY,"b85432")
			for j in 3: mass(.493,-.542+j*.318,.502,.177,.866,.912,BASKET)
		5:
			block(.381,-.359,1.024,1.022,floor_y,.789,CLAY,SLIP)
			cover(-.533,-.236,.79,1.323,0,.91,MADDER)
			cover(-.231,.528,1.38,.722,0,.818,MADDER)
		6:
			block(0,-.348,1.705,1.035,floor_y,.726,CLAY,FIRED)
			cover(0,-.319,1.859,1.179,.728,1.224,SLIP)
			for s in [-1,1]: mass(.612*s,-.319,.21,1.194,1.182,1.297,MADDER)
		7:
			block(.289,-.432,1.17,.907,floor_y,.951,CLAY,BASKET)
			mass(.289,-.755,1.186,.26,.949,1.299,FIRED,FIRED)
			block(-.596,-.124,.593,1.511,floor_y,.426,TAN,WOOD)
			for j in 3: mass(-.596,-.683+j*.326,.563,.27,.427,.684-.077*j,REED_COLOR)
		8:
			block(0,-.397,1.338,1.021,floor_y,.754,CLAY,EARTH)
			cover(-.061,-.369,1.603,1.071,.752,1.166,VINE)
			cover(.489,.488,.851,.829,0,.707,BASKET)
		9:
			block(-.45,-.199,.789,1.353,floor_y,.929,CLAY,WOOD)
			block(.442,-.536,.842,.714,floor_y,.522,EARTH,SLIP)
			cover(-.45,-.189,.902,1.501,.928,1.327,FLEECE)
		10:
			block(.403,-.194,.961,1.371,floor_y,.777,CLAY,FIRED)
			cover(-.501,-.067,.798,1.646,0,.884,VINE)
			mass(.403,-.782,.954,.189,.776,1.034,TAN,EARTH)
		11:
			block(0,-.381,1.715,1.013,floor_y,.758,CLAY,EARTH)
			cover(.38,-.354,1.086,1.103,.76,1.295,MADDER)
			cover(-.436,.471,.968,.861,0,.727,SLIP)
	# Give the wall foot a little extra tonal weight only on the overview.
	for i in colors.size():
		var c=colors[i]
		var y=vertices[i].y
		var tone=lerpf(.79,1.,smoothstep(.04,.67,y))
		if normals[i].y>.8: tone*=1.04
		colors[i]=Color(c.r*tone,c.g*tone,c.b*tone).lerp(c,.22*(1.-u))
