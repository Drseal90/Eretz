extends "res://view/range67.gd"
# One raised storey only. Each court retains a route from its gate to the rear chamber.
const PAVING=["bb8051","dfb885","9d5937","865536","cb9460","eec892","ae6c42","7f482d","bf8051","e1b477","b57447","9f613a"]
func enclosure():
	var ht=[.32,.473,.422,.364,.311,.54,.489,.544,.38,.502,.37,.55][plan]
	mass(0,0,2.629,2.583,floor_y,.033,PAVING[plan])
	for s in [-1,1]:
		mass(s*1.314,0,.174,2.71,floor_y,ht,STONE,CHALK)
		mass(s*.858,1.301,1.074,.195,floor_y,ht,STONE,CHALK)
		mass(s*.375,1.298,.195,.257,floor_y,ht+.214,EARTH,LINEN)
	if plan in [1,5,7,9,11]: mass(0,1.298,.981,.262,ht+.151,ht+.298,WOOD)
func room68(x,z,w,d,h,cap):
	block(x,z,w,d,floor_y,h,STONE,cap)
func span68(x,z,w,d,base_y,h,col,band=false):
	cover(x,z,w,d,base_y,h,col)
	if base_y>.5:
		mass(x,z,w*.972,d*.982,base_y-.045,base_y+.018,TAN,EARTH)
	if band:
		for s in [-1,1]: mass(x+s*w*.332,z,w*(.047 if plan==10 else .102),d+.018,h+.024,h+.064,SLIP if col!=SLIP else FIRED)
func courtyard():
	enclosure()
	match plan:
		0: # L-shaped store, long weaver's loom to the right.
			room68(-.477,-.861,1.775,.992,.911,"af6137")
			room68(-.982,.271,.776,1.361,.722,SLIP)
			span68(.862,-.204,1.073,2.052,.03,1.044,MADDER,true)
		1:
			room68(0,-.721,2.036,1.264,.999,SLIP)
			room68(-.994,.512,.717,1.317,.80,FIRED)
			span68(-.975,.463,.829,1.457,.80,1.366,FLEECE)
			mass(.031,-1.209,1.903,.198,.996,1.266,STONE,CHALK)
		2:
			room68(0,-.941,2.695,.817,.912,FIRED)
			room68(-1.009,.267,.704,1.739,.709,FIRED)
			span68(1.013,.01,.707,1.212,.03,.81,REED_COLOR)
			span68(0,-.945,2.712,.872,.912,1.402,BASKET)
			for s in [-1,1]: mass(-.428+s*.521,-.945,.131,.862,1.298,1.343,WOOD)
		3:
			room68(-.26,-.73,2.071,1.255,.878,TAN)
			span68(-.292,-.732,2.094,1.277,.878,1.208,VINE)
			span68(-1.028,.533,.704,1.299,.031,.766,VINE)
		4:
			room68(0,-.951,2.645,.793,.944,EARTH)
			for s in [-1,1]:
				span68(s*.925,-.95,.893,.863,.944,1.477,SLIP)
				span68(s*1.027,.004,.661,1.112,.032,.732,REED_COLOR)
			span68(0,-.221,1.597,.707,.032,.882,BASKET)
		5:
			room68(-.26,-.701,1.849,1.323,.967,SLIP)
			room68(.994,-.466,.739,1.691,.631,WOOD)
			span68(-.702,-.639,1.254,1.468,.967,1.502,RED)
			mass(.146,-1.217,.836,.243,.967,1.287,EARTH,SLIP)
		6:
			room68(0,-.92,2.258,.866,1.059,"cf8548")
			room68(.995,-.02,.744,.981,.73,SLIP)
			span68(.684,-.901,.888,.898,1.059,1.541,FLEECE)
			mass(-.426,-1.196,1.428,.298,1.059,1.453,STONE,SLIP)
			for i in 5: mass(.489,.003+i*.189,.573,.196,.028,.926-i*.173,TAN,CHALK)
			mass(-.984,.258,.679,1.46,.032,.315,TAN,WOOD)
		7:
			room68(0,-.935,2.681,.812,.983,SLIP)
			mass(0,-1.221,2.652,.262,.983,1.348,STONE,CHALK)
			for s in [-1,1]:
				room68(s*.974,.241,.793,1.633,.921 if s<0 else .715,"853421")
		8:
			room68(0,-.767,2.432,1.186,.921,WOOD)
			span68(-1.019,.464,.701,1.37,.031,.722,REED_COLOR)
			span68(.995,.139,.741,.757,.031,.674,VINE)
			span68(.465,-.697,1.581,1.293,.921,1.406,SLIP)
			span68(-.16,.16,1.783,.764,.031,.867,SLIP)
		9:
			room68(-.272,-.845,1.798,1.037,.967,EARTH)
			span68(-.322,-.806,1.799,1.146,.967,1.46,FLEECE)
			mass(-.946,.316,.751,1.532,.032,.323,STONE,FIRED)
			for j in 3: mass(-.938,-.143+j*.448,.451,.432,.322,.435,TAN,DARK,.206)
		10:
			room68(0,-.799,2.62,1.122,1.042,CHALK)
			span68(.99,.101,.699,.717,.03,.722,REED_COLOR)
			span68(0,-.788,2.673,1.217,1.042,1.505,FLEECE,true)
			span68(0,.089,1.757,.741,.032,.889,REED_COLOR)
		11:
			room68(.145,-.955,2.365,.823,.918,FIRED)
			span68(-1.027,.016,.713,2.324,.032,.699,VINE)
			room68(1.015,.029,.715,1.177,.662,WOOD)
			span68(0,-.011,2.218,1.089,.033,1.008,MADDER,true)
