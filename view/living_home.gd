extends "res://view/soft_home.gd"
static var silk
var feet=[]
var motion=0.
var top_y=0.
var drop_len=1.
func build(l,n,land=null,variant=0):
	super.build(l,n,land,variant)
	if not land: return
	if not silk:
		silk=ShaderMaterial.new()
		var shader=load("res://view/honey.gdshader")
		silk.shader=shader
		silk.set_shader_parameter("grain",land._noise_tex)
	land.wind.prepare(silk)
	for ch in get_children(): ch.material_override=silk

# UV2.y is a per-vertex freedom weight plus an integer motion group.
func shape(pos,dims,mat,rot=Vector3.ZERO,key=0,tone=1.):
	if part==0 and pos.y-dims.y*.5<.06 and dims.length()>.24:
		feet.append(Vector4(-pos.x if style==2 and rank in [2,3,4,5,6] else pos.x,pos.z,dims.x*.5,dims.z*.5))
	var b=bins[part]
	var first=b[3].size()
	super.shape(pos,dims,mat,rot,key,tone)
	var flag=motion
	if rank==5 and mat==FLAX and abs(pos.z-.148)<.001: flag=3.
	if rank==7 and mat==FLAX and abs(pos.z+.294)<.001: flag=3.
	if rank==3 and part==1 and mat==FLAX and key>0: flag=5.
	if rank==1 and part==1 and mat==WOOD and key>0 and dims.x<.011: flag=4.
	if flag>0.:
		for i in range(first,b[3].size()):
			var uv=b[3][i]
			var p=b[0][i]
			var value=clampf((top_y-p.y)/drop_len,0.,1.)
			if flag==5.: value=shade_weight(p)
			if flag==4.: value=tent_weight(p)
			uv.y=flag+.94*value
			b[3][i]=uv

func shade_weight(p):
	return clampf(sin(PI*(p.x-.431)/.836),0.,1.)*smoothstep(-1.081,-.71,p.z)
func tent_weight(p):
	var ridges=smoothstep(.0,.22,absf(absf(p.x)-.369))
	return smoothstep(.02,.24,p.y)*smoothstep(.02,.28,.82-absf(p.x))*maxf(ridges,.76*smoothstep(.018,.35,absf(p.z+.2)))
func panel(a,b,c,d,mat,tone=1.):
	var bucket=bins[part]
	var first=bucket[0].size()
	super.panel(a,b,c,d,mat,tone)
	var flag=4 if rank==1 else (5 if rank==3 else 0)
	if flag==0: return
	for i in range(first,bucket[0].size()):
		var p=bucket[0][i]
		var uv=bucket[3][i]
		uv.y=flag+.94*(tent_weight(p) if flag==4 else shade_weight(p))
		bucket[3][i]=uv
func leaf(pos,angle,length_,drop):
	var b=bins[part]
	var first=b[0].size()
	super.leaf(pos,angle,length_,drop)
	for j in range(first,b[3].size()):
		var uv=b[3][j]
		uv.y=6.+.94*minf(1.,pos.distance_to(b[0][j])/length_)
		b[3][j]=uv

func drape(x,y,z,w,h,m,group=2):
	top_y=y+h*.5
	drop_len=h
	motion=3.
	super.drape(x,y,z,w,h,m,group)
	motion=0.
func banner(x,y,z,w,h):
	top_y=y+h*.5
	drop_len=h
	motion=3.
	super.banner(x,y,z,w,h)
	motion=0.

# Split linen curtains, pinned to a rod and drawn apart at the sill.
func curtain(x,y,z,w,h):
	var was=part
	part=0
	rod(Vector3(x-w*.695,y+h*.59,z),Vector3(x+w*.695,y+h*.59,z),.023,WOOD)
	for side_sign in [-1,1]:
		pole(x+side_sign*w*.662,y+h*.59,z,.019,.042,REED)
		for i in 16:
			for j in 9:
				var ps=[]
				for off in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
					var u=(i+off.x)/16.
					var v=(j+off.y)/9.
					var spread=.213*sin(v*2.23)
					var dx=w*(.018+spread+u*(.543-spread+.044*v))
					var dy=h*(.591-v*(1.092+.038*sin(u*TAU*2.)-.036*u))
					var dz=.011*cos(u*TAU*2.3+.7*v)+.014*v
					ps.append(Vector3(x+side_sign*dx,y+dy,z+dz))
				var bucket=bins[part]
				var first=bucket[0].size()
				var fabric=RED if j==7 or (i==0 and j<8) else (FLAX if rank!=4 else REED)
				super.panel(ps[0],ps[1],ps[2],ps[3],fabric,.93+.06*cos(i*1.54))
				for k in range(first,bucket[0].size()):
					var uv=bucket[3][k]
					uv.y=2.+.94*clampf((y+h*.591-bucket[0][k].y)/(1.08*h),0.,1.)
					bucket[3][k]=uv
					var v=(y+h*.591-bucket[0][k].y)/(h*1.09)
					var open=.213*sin(v*2.23)
					var ux=(absf(bucket[0][k].x-x)/w-.018-open)/(.543-open+.044*v)
					var slope=.159*sin(ux*TAU*2.3+.7*v)*side_sign/(w*(.543-open+.044*v))
					bucket[1][k]=Vector3(slope,.06,1.).normalized()*signf(bucket[1][k].z)
	part=was
func framed_opening(x,y,z,w,h):
	super.framed_opening(x,y,z,w,h)
	curtain(x,y,z+.078,w,h)
func slit(x,y,z,s):
	super.slit(x,y,z,s)
	if s==0 and rank==6: curtain(x,y,z+.071,.159,.189)
func cottage():
	super.cottage()
	curtain(.451,.483,.251,.242,.149)
func audience_hall():
	super.audience_hall()
	for s in [-1,1]:
		curtain(s*.751,1.737,-.764,.278,.182)

func canopy_pt(i,j):
	var u=i/28.
	var v=j/16.
	return Vector3(-1.743+1.134*u,2.149-.061*sin(PI*u)*sin(PI*v)+.007*sin(10.*PI*u),-1.612+1.288*v)
func box(x,y,z,w,h,d,mat,tilt=0.,tone=1.):
	if rank==6 and part==1 and is_equal_approx(d,1.288) and mat in [FLAX,WOOL]:
		if not is_equal_approx(x,-1.702): return
		for i in 28:
			for j in 16:
				var b=bins[part]
				var first=b[0].size()
				var color=WOOL if i in [2,3,4,5,22,23,24,25] else (RED if i in [7,20] else FLAX)
				super.panel(canopy_pt(i,j),canopy_pt(i+1,j),canopy_pt(i+1,j+1),canopy_pt(i,j+1),color)
				for k in range(first,b[0].size()):
					var p=b[0][k]
					var uv=b[3][k]
					uv.y=5.+.94*absf(sin(PI*(p.x+1.743)/1.134)*sin(PI*(p.z+1.612)/1.288))
					b[3][k]=uv
		return
	super.box(x,y,z,w,h,d,mat,tilt,tone)





func compound():
	super.compound()
	# Rotate one pair of curtains onto the outer wall.
	var bucket=bins[0]
	for z in [-1.383,-.033]:
		var first=bucket[0].size()
		curtain(0.,1.264,0.,.25,.23)
		for k in range(first,bucket[0].size()):
			var p=bucket[0][k]
			var d=bucket[1][k]
			bucket[0][k]=Vector3(-1.852-p.z,p.y,z+p.x)
			bucket[1][k]=Vector3(-d.z,d.y,d.x)
			if bucket[3][k].y>=2.: bucket[3][k].y+=6.

func stair_house():
	super.stair_house()
	for z in [-.936,.117]:
		var bucket=bins[0]
		var first=bucket[0].size()
		curtain(0.,1.36,0.,.191,.194)
		for k in range(first,bucket[0].size()):
			var p=bucket[0][k]
			var d=bucket[1][k]
			bucket[0][k]=Vector3(.83+p.z,p.y,z-p.x)
			bucket[1][k]=Vector3(d.z,d.y,-d.x)
			if bucket[3][k].y>=2.: bucket[3][k].y+=5.

