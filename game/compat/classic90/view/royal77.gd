extends RefCounted
# One kit for the detailed buildings and both map meshes.
const HEIGHT=[1.33,1.29,1.37]
enum {ASHLAR, PALE, CEDAR, DARK, MADDER, LINEN, HONEY}
static func parts(k):
	var out=[]
	# A projecting limestone footing and two courses of dressed stone.
	for s in [-1,1]:
		out.append([s*2.244,-.035,.267,4.595,-.095,.239,ASHLAR])
		out.append([s*2.248,-.035,.287,4.601,.215,.3,PALE])
		out.append([s*1.589,2.174,1.498,.334,-.078,.278,ASHLAR])
	out.append([0,-2.288,4.642,.232,-.088,.303,ASHLAR])
	out.append([0,-2.3,4.693,.246,.288,.385,PALE])
	# Rear bays are stepped independently, with recessed openings below lintels.
	var spans=[[[0,2.69,1.97,4],[-1.81,.898,1.303,1],[1.81,.898,1.303,1]],
		[[0,2.42,1.58,3],[-1.766,1.102,2.373,2],[1.766,1.102,2.373,2]],
		[[0,4.48,2.046,6]]][k]
	for bay in spans:
		var x=bay[0]
		var w=bay[1]
		var h=bay[2]
		out.append([x,-2.322,w,.119,h-.193,h-.088,CEDAR])
		out.append([x,-2.341,w,.154,h-.087,h+.054,PALE])
		out.append([x,-2.326,w,.113,.618,.691,HONEY])
		for j in bay[3]:
			var u=x+w*((j+.5)/bay[3]-.5)
			out.append([u,-2.306,.282,.083,h-.585,h-.318,DARK])
			out.append([u,-2.352,.355,.088,h-.641,h-.573,PALE])
		for s in [-1,1]:
			var axis=x+s*(w*.5-.064)
			out.append([axis,-2.343,.172,.165,.036,h+.104,ASHLAR])
			out.append([axis,-2.341,.224,.206,h+.031,h+.158,PALE])
	for s in [-1,1]:
		var end=[-.885,.302,-1.044][k]
		var top=[1.333,2.369,2.046][k]
		for j in (4 if k==1 else 3):
			var z=lerpf(-2.228,end,float(j)/(3 if k==1 else 2))
			out.append([s*2.297,z,.171,.179,.14,top,ASHLAR])
			out.append([s*2.303,z,.218,.237,top-.136,top+.054,PALE])
		out.append([s*2.295,(end-2.228)*.5,.151,end+2.344,top-.249,top-.142,CEDAR])
		# The entrance and the hall share the same axis. Leave a walkable threshold.
		if k!=2:
			out.append([s*.841,2.171,.377,.414,.038,1.464,PALE])
			out.append([s*.841,2.185,.493,.463,1.379,1.537,ASHLAR])
			out.append([s*1.297,2.294,.338,.092,.287,.706,MADDER])
		else:
			out.append([s*1.371,2.316,.426,.082,.479,1.615,MADDER])
			out.append([s*1.371,2.363,.432,.032,.578,.664,LINEN])
	if k!=2:
		out.append([0,2.158,2.211,.472,1.478,1.596,CEDAR])
		out.append([0,2.155,2.312,.515,1.59,1.72,PALE])
		out.append([0,2.397,1.215,.059,1.346,1.56,MADDER])
	if k==0:
		# Raised central dais under one broad, open-sided textile shelter.
		for x in [-1.198,-.409,.409,1.198]:
			for z in [-2.164,-.976]:
				out.append([x,z,.114,.131,1.941,3.013,CEDAR])
				out.append([x,z,.209,.192,2.836,3.022,HONEY])
		for z in [-2.164,-.976]: out.append([0,z,2.765,.155,2.976,3.082,PALE])
	elif k==1:
		for s in [-1,1]:
			var x=s*1.768
			for z in [-2.152,.175]:
				out.append([x,z,1.136,.149,3.006,3.123,PALE])
			out.append([x,-.986,.576,2.481,3.126,3.175,MADDER])
			for t in [-1,1]: out.append([x+t*.288,-.986,.069,2.48,3.151,3.188,LINEN])
	else:
		# Transverse shade and a long open screen above the public portico.
		for j in 6:
			var x=(j-2.5)*.752
			for z in [-2.141,-1.087]:
				out.append([x,z,.133,.137,2.023,2.903,CEDAR])
				out.append([x,z,.235,.215,2.728,2.888,ASHLAR])
		for z in [-2.141,-1.087]: out.append([0,z,4.298,.156,2.849,2.957,CEDAR])
		out.append([0,-1.611,4.411,1.382,2.948,3.038,LINEN])
		for s in [-1,1]:
			out.append([s*1.298,-1.611,.488,1.381,3.025,3.062,MADDER])
			out.append([s*1.992,2.194,.186,.226,1.768,2.397,PALE])
		out.append([0,2.185,4.432,.288,2.289,2.434,PALE])
	return out
