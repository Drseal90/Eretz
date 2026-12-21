extends "res://view/range72.gd"
# Folded cloth, not a flat cap. The rear skirt follows the dye of each stitched strip.
const HAIR="301e1a"
const BROWN="61372b"
const RUSSET="b5311a"
const FLAX73="fff1ca"
const HONEY73="e19435"
func fabric(i,j):
	match plan:
		0: return BROWN if i in [6,24] else HAIR
		1: return RUSSET if i in [4,6,24,26] else (BROWN if i<4 or i>=28 else FLAX73)
		2: return FLAX73 if i in [2,4,6,8,22,24,26,28] else HAIR
		3: return RUSSET if j>=2 else HONEY73
		4: return HAIR if i<16 else HONEY73
		5: return HONEY73 if j<8 else (FLAX73 if j<10 else HAIR)
	return HAIR
func cloth(i,j):
	var p=home.roof_point(i,j)
	var t=1. if farthest else .53
	p.x=lerpf(p.x,(i/16.-1.)*[.96,.848,.965,.948,.958,.857][plan],t)
	var v=j/16.
	var back=-.917+.068*pow(1.-absf(i/16.-1.),2.)
	var edge=[.691,.622,.563,.586,.736,.64][plan]
	if plan==5: edge+=.177*(.5-i/32.)
	p.z=lerpf(p.z,lerpf(back,edge,v),t)
	p.y*=1.+t*[.132,.153,.166,.072,.13,.139][plan]
	return p
func tent():
	for i in range(0,32,2):
		for j in range(0,16,2):
			var a=cloth(i,j)
			var b=cloth(i+2,j)
			var c=cloth(i+2,j+2)
			var d=cloth(i,j+2)
			var col=fabric(i,j)
			face(a,b,c,d,col,(d-a).cross(b-a).normalized())
			if j==0: face(a,b,Vector3(b.x,floor_y,b.z),Vector3(a.x,floor_y,a.z),col,Vector3.FORWARD)
			if j==14:
				var hem=.148 if plan!=3 else .061
				if i<4 or i>=28: hem=maxf(c.y,d.y)+.122
				face(d,c,c-Vector3.UP*hem,d-Vector3.UP*hem,col,Vector3.BACK)
			if i==0 or i==30:
				var p=a if i==0 else b
				var q=d if i==0 else c
				face(p,q,Vector3(q.x,floor_y,q.z),Vector3(p.x,floor_y,p.z),col,Vector3.LEFT if i==0 else Vector3.RIGHT)
			if plan==4 and i==16:
				face(a,d,Vector3(d.x,floor_y,d.z),Vector3(a.x,floor_y,a.z),HAIR,Vector3.LEFT)
	for k in [8,24]:
		var p=cloth(k,16)
		mass(p.x,p.z,.069,.068,floor_y,p.y,WOOD)
	if plan==3:
		for i in range(4,28,2):
			var p=cloth(i,16)
			var q=cloth(i+2,16)
			var a=Vector3(p.x,.637,.928)
			var b=Vector3(q.x,.637,.928)
			var dye=FLAX73 if i in [6,24] else RUSSET
			face(p,q,b,a,dye,(a-p).cross(q-p).normalized())
			face(a,b,b-Vector3.UP*.115,a-Vector3.UP*.115,dye,Vector3.BACK)
		for s in [-1,1]: mass(s*.564,.893,.073,.071,floor_y,.644,WOOD)
	if plan==5:
		for s in [-1,1]:
			mass(s*.894,-.041,.147,1.717,floor_y,.692 if s<0 else .46,REED_COLOR,HONEY73)
			mass(s*.894,-.041,.153,1.72,.318,.378,WOOD)
