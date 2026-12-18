extends "res://view/range66.gd"
func cottage():
	if plan!=4:
		super.cottage()
		return
	# Continuous party wall, pale exposed roof between the two independent shelters.
	mass(0,-.209,1.72,1.299,floor_y,.737,CLAY,SLIP)
	for s in [-1,1]:
		var x=.465*s
		var y=.873 if s<0 else .763
		block(x,-.21,.865,1.329,floor_y,y,CLAY,SLIP)
		var h=1.398 if s<0 else 1.235
		var z=-.125 if s<0 else -.195
		cover(.553*s,z,.799,1.526,y,h,"a93c1d" if s<0 else "39221d")
		for side in [-1,1]: mass(x+.276*side,z,.076,1.531,h-.098,h-.051,WOOD)
		mass(.553*s,z-.51*s,.803,.149,h+.038,h+.061,REED_COLOR)
		mass(x,.46,.618,.098,.543,.635,WOOD)
