extends RefCounted
# Same bearing points for detailed and strategic models. Dimensions in cells.
const WIDTH=.84
const DEPTH=.824
const OFFSET=.232
# Open rear setback inside the existing three-cell parcel.
const GALLERY_DEPTH=.844
const GALLERY_OFFSET=.209
static func parapet(plan):
	var x=[-.55,-.735,-.514,.184,-.873,-.607,-.77,-.322,.093,-.221][plan]
	var h=[1.681,1.88,1.659,1.868,1.731,1.655,1.899,1.623,1.769,1.68][plan]
	return [x,h]
static func returns(plan,z,y):
	var parts=[]
	for side in [-1,1]:
		var x=side*1.074
		var end=1.294 if side>0 or plan not in [1,3,8] else 1.121
		var mid=(end+z)*.5
		var run=end-z
		# A post on each side of the bay, leaving the stair and court free.
		var top=y-.103 if side>0 else y-.163
		if side<0 and plan in [2,5,7]: top=maxf(2.054,y+.045)
		if plan==7 and side>0: top=2.061
		for dx in [-.268,.268]:
			parts.append([x+dx,end-.08,.128,.152,.032,.382,0])
			parts.append([x+dx,end-.08,.095,.103,.376,top,1])
			parts.append([x+dx,mid,.121,run+.08,top-.133,top,1])
		parts.append([x,end-.08,.728,.155,top-.131,top+.028,1])
		parts.append([x,mid,.741,run+.079,top,top+.119,2])
		parts.append([x+.285*side,mid,.153,run+.082,top+.105,top+.265,0])
		# Roof guard walls, with a lower central span at the back.
		parts.append([1.064*side,-1.297,.729,.238,y+.041,y+.377,0])
		parts.append([1.064*side,-1.297,.752,.251,y+.37,y+.443,3])
	return parts
