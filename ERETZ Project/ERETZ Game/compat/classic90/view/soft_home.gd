extends "res://view/gallery_house.gd"
# Reusable patches of a sphere swept around the core of each block.
var edge_limit89=1.0
static var patterns={}
static var warm
const HONEY=["e2bd8d","f2d7a4","ca8559","e7b782","ffdfae","d9a66d","925130","e2ad58","704131","c9472b","ffe6b6","da653a","6f3622","573321"]
func build(l,n,land=null,variant=0):
	super.build(l,n,land,variant)
	if not land: return
	if not warm:
		warm=ShaderMaterial.new()
		warm.shader=load("res://view/soft.gdshader")
		warm.set_shader_parameter("grain",land._noise_tex)
	for ch in get_children(): ch.material_override=warm

static func patch(steps):
	if patterns.has(steps): return patterns[steps]
	var cores=PackedVector3Array()
	var normals=PackedVector3Array()
	var ids=PackedInt32Array()
	var seen={}
	var width=steps*2+2
	for axis in 3:
		for side_sign in [-1,1]:
			var grid=[]
			for j in width:
				for i in width:
					var a=Vector3.ZERO
					a[axis]=side_sign*(steps+1)
					a[(axis+1)%3]=i-steps if i>steps else i-steps-1
					a[(axis+2)%3]=j-steps if j>steps else j-steps-1
					if not seen.has(a):
						seen[a]=cores.size()
						cores.append(a.sign())
						normals.append((a-a.sign()).normalized())
					grid.append(seen[a])
					if i*j==0: continue
					var k=grid.size()-1
					for off in ([0,1,width+1,0,width+1,width] if side_sign<0 else [0,width+1,1,0,width,width+1]):
						ids.append(grid[k-off])
	patterns[steps]=[cores,normals,ids]
	return patterns[steps]

func mineral(mat): return Color(HONEY[mat])
func shape(pos,dims,mat,rot=Vector3.ZERO,key=0,tone=1.):
	var b=bins[part]
	var first=b[0].size()
	var basis=Basis.from_euler(rot)
	var tint=mineral(mat)*tone
	tint.a=1.
	var code=Vector2(mat,1. if dims.y>maxf(dims.x,dims.z) else 0.)
	if mat==SHADE and ((key==0 and dims.y>.102) or (key>0 and is_equal_approx(dims.y,.067))): code.y=.77
	var half=dims.abs()*.5
	if key==0:
		var radius=minf(.102,half[half.min_axis_index()]*.86)
		var a=patch(2 if radius>.027 and dims.length()>.23 else 1)
		var radii=Vector3.ONE*radius
		# Broad roofs, landings and gate piers get a larger plan radius.
		if mat<=ROOF and half.x>.071 and half.z>.071:
			var corner=minf(.148,minf(half.x,half.z)*.91)
			radii.x=corner
			radii.z=corner
		elif mat<=ROOF and dims.length()>.49:
			for ax in 3: radii[ax]=minf(.066,half[ax]*.915)
		radii=radii.min(Vector3.ONE*edge_limit89)
		var core=half-radii
		for k in a[0].size():
			var dir=a[1][k]
			var v=pos+basis*(a[0][k]*core+dir*radii)
			var norm=basis*(dir/radii.max(Vector3.ONE*.00001)).normalized()
			b[0].append(v)
			b[1].append(norm)
			b[2].append(tint)
			b[3].append(code)
			b[5].append(Vector2(v.x,v.z) if absf(norm.y)>.68 else Vector2(v.z if absf(norm.x)>.68 else v.x,v.y))
		for idx in a[2]: b[4].append(first+idx)
	else:
		# Rolled lips on vessels, hearth stones and the ends of poles.
		var r=half.x
		var top=r*key*.01
		var bevel=minf(minf(top,r)*.32,half.y*.56)
		var count=20 if r>.05 else 12
		var slope=atan2(r-top,2.*half.y)
		var profile=[[r-bevel,-half.y,-PI*.5],[r,-half.y+bevel,slope],[top,half.y-bevel,slope],[top-bevel,half.y,PI*.5]]
		for row in 4:
			var ring=profile[row]
			for j in count:
				var angle=TAU*j/count
				var dir=Vector3(cos(angle),0,sin(angle))
				var v=pos+basis*(dir*ring[0]+Vector3.UP*ring[1])
				b[0].append(v)
				b[1].append(basis*(dir*cos(ring[2])+Vector3.UP*sin(ring[2])))
				b[2].append(tint)
				b[3].append(code)
				b[5].append(Vector2(v.x+v.z,v.y))
				var p=first+row*count+j
				var q=first+row*count+(j+1)%count
				if row>0:
					for idx in [p-count,q-count,q,p-count,q,p]: b[4].append(idx)
				if j>0 and j<count-1:
					if row==0:
						for idx in [first,q,p]: b[4].append(idx)
					elif row==3:
						for idx in [first+3*count,p,q]: b[4].append(idx)

func roof_point(i,j):
	var p=super.roof_point(i,j)
	for ridge in [8,24]:
		if abs(i-ridge)<2: p.y-=.054 if i==ridge else .006
	return p



# The active workshop is supplied by the family occupying the house.
func loom(x,z,wide):
	if rank not in [3,5]: super.loom(x,z,wide)
