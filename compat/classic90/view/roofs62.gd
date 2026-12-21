extends "res://view/town61.gd"
# Clay, chalk and dark packed earth. Pigment is local to a roof or wall.
const CLAY_TONES=["a35237","ddb37d","f9e1b7","f4dcb0","dfa363","efd298","ad6749","db9647","dca671","edc08b","a34b2d","d9a272"]
const UPPER_TONES=["e6bc89","cc784e","f1d7a4","bd7048","925338","edd0a1","d6a16f","b87955","e9bd80","c17c55"]
var cap_color=""
func mineral(mat):
	if mat in [ROOF,EARTH,LIME,BRICK] and rank in [2,4]:
		var tint=Color((CLAY_TONES if rank==2 else UPPER_TONES)[plan])
		if not cap_color.is_empty(): tint=Color(cap_color)
		var amount=.93 if mat==ROOF else (.72 if mat!=BRICK else .46)
		return super.mineral(mat).lerp(tint,amount)
	return super.mineral(mat)
func roof(x,z,w,d,y,material,lip=.108):
	if rank==2:
		if plan==4: cap_color="ffebc4"
		if plan==9: cap_color="ad633f" if x<0 else "f6d49c"
		if plan==7 and y<.6: cap_color="955d40"
		if plan==2 and y<.6: cap_color="c78857"
	if rank==4 and plan==9: cap_color="8b4025"
	if rank==4 and plan==1: cap_color="81412b"
	if rank==4 and plan==6: cap_color="f4daa6" if x<0 else "915637"
	super.roof(x,z,w,d,y,material,lip)
	cap_color=""
func cottage():
	super.cottage()
	if plan==0: return
	var a=CLAY[plan]
	var y=a[3]+.055
	var z=-.849+a[1]*.5
	match plan:
		1:
			# Long, narrow reed sunshade, parallel to the party wall.
			arbor59(-.392,z,.72,1.212,y,.318,false)
			rail(.516,.012,.372,.512)
		2:
			regional_roof(.376,-.79,y,.742)
			for j in 3: storage(-.686+j*.195,.596,-.56,.644)
			part=0
		3:
			# Crosswise clay screen above a deep, shaded porch.
			box(0,y+.103,-.78,1.67,.216,.096,EARTH)
		4:
			# Two separate textile spans leave the pale shared roof seam exposed.
			part=1
			for s in [-1,1]:
				var x=.478*s
				var foot=y if s<0 else y-.091
				var h=.47 if s<0 else .408
				var at=z+(.082 if s<0 else .018)
				for dx in [-1,1]:
					for dz in [-1,1]: post(x+.286*dx,at+.503*dz,foot,foot+h,WOOD,.027)
					box(x+.286*dx,foot+h,at,.048,.052,1.371,WOOD)
				for j in 16:
					var u=(j+.5)/16.
					var px=x+(u-.5)*.763
					var py=foot+h+.039-.062*sin(PI*u)
					var cloth=RED if s<0 else WOOL
					box(px,py,at,.051,.034,1.418,cloth,0.,.89+.044*(j%3))
					box(px,py+.022,at-.439*s,.049,.014,.105,REED)
					box(px,py-.061,at+.701,.051,.129,.022,cloth)
			part=0
		5:
			# A short return on the street makes an L of the dyer's shade.
			shade62(-.361,.331,.966,.532,.013,.531,RED)
		7:
			box(.274,y+.121,-.793,1.084,.244,.094,BRICK)
			for j in 3: box(-.631,.511,-.645+j*.232,.468,.04,.175,REED)
		8:
			# A leafy roof over the small bread oven's adjacent work space.
			arbor59(.0,z,1.292,.802,y,.368,false,true)
			part=1
			for k in 6:
				for j in 4:
					var anchor=Vector3((k-2.5)*.204,y+.483,z+(j-1.5)*.17)
					for blade in 4: leaf(anchor,1.571*blade+j,.169,.081+.02*cos(blade+k))
			part=0
			rod(Vector3(-.589,.016,.116),Vector3(-.573,y+.414,-.041),.042,WOOD)
		9:
			shade62(-.416,z,.7,1.133,y,.293,WOOL)
			for j in 3: box(.409,.663,-.697+.169*j,.638,.04,.142,FLAX)
		10: regional_roof(.401,-.779,y,.789)
		11: shade62(.328,z,.884,.855,y,.405,RED)
func stair_house():
	super.stair_house()
	if plan==0: return
	var a=UPPER[plan]
	var x=a[2]
	var y=a[5]+.055
	var z=-1.277+a[1]*.5
	var deck=.863
	match plan:
		1:
			# Offset room with an open, working terrace.
			rail(.267,deck,-1.217,.902)
			shade62(.299,-.671,.939,1.194,deck,.619,FLAX)
			drape(-.704,.924,.791,.77,.402,WOOL)
		2:
			# The wide transverse room leaves most of the front terrace open.
			for s in [-1,1]:
				box(x+s*.933,y+.166,z,.141,.389,.846,LIME)
			box(-.237,.877,.225,1.686,.029,.789,WOOL)
			for j in 3: box(-.742+.158*j,.895,.225,.039,.014,.589,FLAX)
		3:
			shade62(-.801,-.377,.906,1.769,deck,.646,WOOL)
			box(x,y+.136,-1.19,.958,.29,.13,EARTH)
		4:
			# Low transverse room and a short projecting side store.
			chamber(-.879,.214,.762,.736,deck,.604,BRICK,.0,0,false,.246)
			roof(-.879,.214,.767,.723,deck+.604,BRICK,.08)
			shade62(.248,z,.917,1.069,y,.407,WOOL)
			box(-.737,y+.086,-1.185,.888,.173,.134,BRICK)
		5:
			arbor59(x,z,1.235,1.191,y,.398,false,true)
			drape(-.79,.966,.965,.732,.404,FLAX)
		6:
			ladder(x+.795,-.052,.655,false,deck)
			for k in 3: storage(x+.332+.201*k,y-.247,-.786,.776)
			part=0
		7:
			for s in [-1,1]:
				var sx=x+s*.485
				var lift=.453 if s<0 else .298
				arbor59(sx,z,.82,1.426,y,lift,false)
				for band in [-1,1]: box(sx,y+lift+.071,z+.437*band,.812,.033,.073,WOOD)
				for j in 4:
					box(sx,y+lift-.173+j*.049,z-.599,.698,.049,.046,WOOL if j<3 else REED)
				rod(Vector3(sx+.283*s,y,z-.58),Vector3(sx+.283*s,y+lift,z+.56),.039,WOOD)
			part=1
			box(x,y+.017,z,.231,.032,1.194,WOOL)
			part=0
		8:
			shade62(-.894,-.433,.793,1.677,deck,.682,RED)
			rail(-.875,deck,-1.196,.768)
			box(x,y+.118,-1.204,1.141,.245,.093,EARTH)
		9:
			for j in 5: box(x,y+.072,-1.105+j*.096,1.643,.026,.083,REED)
	if plan in [1,3,9]: regional_roof(x,-1.21,y,a[0]*.76)
	if plan!=6:
		for s in [-1,1]: slit(x+a[0]*.266*s,y-.311,-1.284,0)
