extends "res://view/skyline63.gd"
const Reduced=preload("res://view/range79.gd")
const Plan75=preload("res://view/plan75.gd")
const Manor=preload("res://view/estate76.gd")
const Royal=preload("res://view/royal77.gd")
static var map_dense
static var map_material
var lod=-1
var reduced=[]
var original=[]
func build(l,n,land=null,variant=0):
	super.build(l,n,land,variant)
	if not land: return
	original=get_children()
	for ch in original: ch.scale.y=Royal.HEIGHT[plan] if l==7 else [1.,1.,1.,.83,1.175,1.16,1.22,1.][l]
	for ch in original:
		ch.visibility_range_end=0.
		if l==4:
			ch.scale.x*=Plan75.WIDTH
			ch.scale.z*=Plan75.DEPTH
			ch.position.z+=Plan75.OFFSET
		if l==5:
			ch.scale.z*=Plan75.GALLERY_DEPTH
			ch.position.z+=Plan75.GALLERY_OFFSET
	if not map_material:
		map_material=ShaderMaterial.new()
		map_material.shader=preload("res://view/range78.gdshader")
	for k in 2:
		var child=MeshInstance3D.new()
		child.name="Distant" if k==0 else "Overview"
		child.mesh=Reduced.new().make(self,k==1)
		child.material_override=map_material
		if style==2 and l in [2,3,4,5,6]: child.scale.x=-1.
		child.hide()
		add_child(child)
		reduced.append(child)
func show_range(level,cut,f,force=false):
	if lod==level and not force: return
	lod=level
	var stage=rank==7 and f.age<4
	for ch in original:
		var show_part=level<2
		match str(ch.name):
			"Roofs": show_part=show_part and not cut
			"Interior": show_part=level==0 and f.age>=2 and not stage
			"Furnishings": show_part=level==0 and f.age>0 and f.stock>0 and not stage
			"Roof_details": show_part=level==0 and f.age>=3 and f.stock>1 and not cut and not stage
		ch.visible=show_part
	for k in reduced.size(): reduced[k].visible=level==k+2

# Give the overview's most visible family cues a matching detail on the near model.
func pillared_house():
	super.pillared_house()
	part=0
	var a=COURT[plan] if plan else [4,.008,2,2,2.03]
	for p in Plan75.returns(plan,a[1],a[4]):
		part=1 if p[4]>1.4 else 0
		box(p[0],(p[4]+p[5])*.5,p[1],p[2],p[5]-p[4],p[3],[LIME,WOOD,ROOF,CUT][p[6]])
	part=0
	for s in [-1,1]:
		var end=1.294 if s>0 or plan not in [1,3,8] else 1.121
		var top=a[4]-.103 if s>0 else a[4]-.163
		if s<0 and plan in [2,5,7]: top=maxf(2.054,a[4]+.045)
		if plan==7 and s>0: top=2.061
		part=1
		box(s*1.063,top-.01,end-.05,.77,.314,.201,LIME)
		box(s*.781,top+.152,(end+a[1])*.5,.153,.114,end-a[1]+.048,LIME)
		part=0
		drape(s*1.063,top-.315,end+.065,.568,.489,RED)
		drape(s*1.126,a[4]-.213,-1.45,.394,.49,RED)
	box(0,1.292,-1.443,1.568,.479,.048,RED)
	for s in [-1,1]: box(s*.572,1.292,-1.472,.101,.459,.021,FLAX)
	box(0,a[4]-.224,-1.396,2.659,.204,.064,WOOD)
	for j in a[0]:
		var x=2.45*(float(j)/(a[0]-1)-.5)
		box(x,a[4]-.221,-1.411,.146,.291,.083,LIME)
		box(x,(a[4]+.828)*.5,a[1],.164,a[4]-1.084,.16,LIME)
	part=1
	box(0,a[4]+.035,a[1]+.103,2.733,.197,.177,LIME)
	for s in [-1,1]:
		box(s*1.295,a[4]+.201,(a[1]-1.344)*.5,.308,.268,a[1]+1.528,LIME)
		part=0
		box(s*1.369,(a[4]+.973)*.5,-.95,.145,a[4]-.747,.855,LIME)
		box(s*1.443,(a[4]+.99)*.5,-.95,.055,a[4]-1.33,.536,RED)
		box(s*1.219,(a[4]-.033)*.5,a[1],.274,a[4]-.109,.244,LIME)
		part=1
	part=0
	if plan==0:
		part=3
		box(0,2.128,-.73,1.788,.042,.764,RED)
		for s in [-1,1]: box(.663*s,2.154,-.73,.103,.011,.763,FLAX)
		part=0
func cottage():
	super.cottage()
	if plan==2:
		part=1
		shade62(-.447,-.226,.904,1.334,.586,.557,RED)
		box(.765,.945,-.217,.126,.167,1.207,BRICK)
		box(.392,.957,-.709,.901,.196,.168,BRICK)
	part=0
	for s in [-1,1]:
		box(.84*s,.086,-.074,.141,.223,1.654,BRICK)
		box(.635*s,.081,.745,.547,.221,.151,BRICK)
	box(0,.101,-.852,1.788,.259,.158,BRICK)
	if plan==0:
		part=3
		for j in 4: box(-.567+j*.177,.851,-.56,.158,.061,.169,BRICK)
		part=0


# Keep the direction and colour of the major spans when approaching a clay house.
func shade62(x,z,w,d,foot,h,cloth):
	if rank==2:
		match plan:
			3: w=1.83; d=.894; h=.636
			5:
				if z>0.:
					w=1.131
					d=.64
					h=.592
			6: w=1.733; d=.963; h=.432
			9: w=.788; d=1.284; h=.379
			11: w=1.015; d=.987; h=.466
	super.shade62(x,z,w,d,foot,h,cloth)
func arbor59(x,z,w,d,bottom,height,dyed=false,green=false):
	if rank==2 and plan==1:
		w=.81
		d=1.332
		height=.365
	super.arbor59(x,z,w,d,bottom,height,dyed,green)
	if rank==2 and plan==1:
		var prior=part
		part=1
		for s in [-1,1]: box(x,bottom+height+.067,z+s*.389,w,.036,.094,WOOD)
		part=prior


# All guy lines, sewn panels and supporting poles sample this same surface.
func roof_point(i,j):
	var p=super.roof_point(i,j)
	if rank!=1: return p
	var ridge=sin(PI*j/16.)
	var u=i/32.
	match plan:
		0: p.y+=.075*ridge*pow(sin(TAU*u),2.)
		1: p.y+=.146*ridge*(1.-absf(2.*u-1.))
		2: p.y+=.103*ridge*pow(cos(TAU*2.*u),2.)
		3: p.y+=.091*j/16.
		4: p.y+=ridge*(.124*pow(sin(TAU*u),2.)-.092*pow(cos(TAU*u),2.))
		5: p.y+=ridge*(.372*(1.-u)+.129*pow(sin(PI*u),2.))
	return p


func stair_house():
	super.stair_house()
	part=1
	if plan==2:
		shade62(-.226,-.837,2.124,.977,1.66,.425,RED)
		box(-.228,2.132,-.837,.466,.034,.988,FLAX)
		box(1.219,.894,-.217,.095,.177,.626,WOOD)
	if plan==6:
		shade62(-.771,-.431,1.096,1.736,1.834,.447,WOOL)
		shade62(.327,-.602,1.054,1.384,1.552,.437,REED)
	if plan==1:
		part=1
		box(-1.182,1.951,-.435,.186,.379,1.672,BRICK)
	if plan==8:
		part=1
		box(.689,1.921,-.804,.19,.446,1.05,BRICK)
		box(.081,1.874,-.782,.978,.099,.58,REED)
	part=1
	if plan==6:
		box(.357,1.5,-1.207,.976,.177,.142,BRICK)
		box(.741,1.5,-.739,.136,.177,.972,BRICK)
	var strip=Plan75.parapet(plan)
	box(strip[0],strip[1]+.093,-1.219,.856,.517,.18,BRICK)
	box(strip[0],strip[1]+.378,-1.219,.907,.068,.196,EARTH)
	part=0
	var end=.55 if plan==8 else .726
	for s in [-1,1]: box(-.24+s*1.059,.757,(end-1.295)*.5,.091,.096,end+1.342,WOOD)
	box(-.24,.757,-1.302,2.163,.096,.114,WOOD)
func compound():
	super.compound()
	part=0
	var a=ESTATE[plan] if plan else [1.206,2.194,1.558,0,1]
	for p in Manor.details(plan,a):
		part=1 if p[4]>=a[2] else 0
		box(p[0],(p[4]+p[5])*.5,p[1],p[2],p[5]-p[4],p[3],[CUT,LIME,WOOD,SHADE,LIME,BRICK][p[6]])
		if p[6]==Manor.DARK:
			timber_screen(p[0],(p[4]+p[5])*.5,-1.862,p[2],p[5]-p[4])
	part=0
	arbor59(-1.48,1.351,.721,.678,.037,.886,false,true)
	arbor59(1.278,1.391,1.17,.755,.035,1.231,false,true)
	if not "--quarter" in OS.get_cmdline_user_args(): arbor59(1.47,.399,.798,1.311,.035,1.23,false,true)
	part=0


func mineral(mat):
	var color=super.mineral(mat)
	if rank==3 and mat in [NATIVE,CUT]: return color.lerp(Color("b6b19d"),.49)
	if rank==2 and mat in [ROOF,EARTH]: return color.lerp(Color("d59246"),.26)
	if rank==4 and plan==6 and mat==ROOF: return color.lerp(Color("913c24"),.73)
	if rank==4 and mat in [BRICK,EARTH,ROOF]: return color.lerp(Color("a45632"),.55 if mat==ROOF else .31)
	if rank==5 and mat in [LIME,ROOF]: return color.lerp(Color("fff1d8"),.59)
	if rank==3 and mat==ROOF: return color.lerp(Color("d8c9a9"),.47)
	return color


func audience_hall():
	super.audience_hall()
	for p in Royal.parts(plan):
		part=1 if p[4]>1.91 else 0
		var y=(p[4]+p[5])*.5
		box(p[0],y,p[1],p[2],p[5]-p[4],p[3],[CUT,LIME,WOOD,SHADE,RED,FLAX,REED][p[6]])
		if p[6]==Royal.DARK: timber_screen(p[0],y,-2.365,p[2],p[5]-p[4])
	part=0
