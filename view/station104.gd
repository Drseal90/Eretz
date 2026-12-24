extends "res://view/stage99.gd"
func decorate104(key,title):
	preload("res://view/mineral106.gd").stage(self,key,title)
	match key:
		"mine","cutstone","smith","cast","sharpen","crush":
			style="hammer"
			drum(.09,.165,.272,.267,.33,D)
			box(.09,.399,.27,.64,.151,.37,K)
			box(.101,.492,.26,.427,.052,.114,"ff9d21" if key in ["smith","cast"] else "6b7077")
			for i in 6: mark(egg(.045,.538,.29,.034,.039,.041,A if key=="smith" else K),"chip")
			for j in 6:
				var x=.45+.355*(j%2)
				var z=-.54+.346*(j/2)
				if key=="cast": box(x,.062,z,.31,.112,.178,"495062")
				else: egg(x,.14,z,.42,.362,.35,"775847" if key=="mine" else K)
			if key=="mine":
				box(.37,.516,-.6,.972,1.,.126,D)
				for s in [-1,1]: box(.37+s*.49,.535,-.46,.103,1.07,.11,W)
				box(.37,1.06,-.46,1.25,.109,.125,W)
			if key=="smith": 
				beam(Vector3(.53,.09,-.235),Vector3(.937,.09,.12),.076,W)
				box(.883,.112,.12,.095,.152,.301,K)
		"smelt","char":
			furnace()
			style="poker"
			for i in 7: egg(.51+.172*(i%3),.097,.69+.144*(i/3),.199,.174,.179,"363244")
			if key=="smelt":
				mark(beam(Vector3(.37,.233,.42),Vector3(.251,.046,.82),.078,"ff8734"),"stream")
		"soak","dye","tread":
			style="stir"
			drum(.214,.233,.065,.578,.464,W)
			drum(.214,.463,.065,.536,.029,B if key=="soak" else "823053")
			for i in 12: mark(egg(.197+.383*sin(i*2.4),.491,.04+.334*cos(i*2.4),.146,.082,.14,F if key=="soak" else "b44e62"),"bubble")
			if key=="tread":
				actor.position=Vector3(.212,.473,.067)
				actor.rotation.y=.1
				style="tread"
				mark(beam(Vector3(.22,.45,.62),Vector3(.22,.127,.88),.073,"8d214b"),"stream")
				drum(.22,.078,.88,.216,.14,C)
				drum(.22,.144,.88,.186,.022,"792142")
			else: pot(.886,.01,-.417,.96)
		"dryhide","yarnrack","mat":
			style="high"
			for x in [-.16,1.]: drum(x,.579,0,.043,1.158,W)
			box(.425,1.101,0,1.389,.057,.078,D)
			for j in 14: mark(box(-.056+j*.074,.669,.059,.071,.873,.055,("994555" if j%3 else RED) if key=="yarnrack" else (W if key=="dryhide" else (S if j%2 else A))),"layer")
		"saw","lathe","furniture","bed","comb","rope","scrape","sandal","skin","belt","hem":
			for x in [-.147,.769]:
				for z in [-.156,.386]: box(x,.21,z,.088,.42,.086,D)
			box(.292,.415,.125,1.28,.076,.771,W)
			if key in ["saw","lathe"]:
				beam(Vector3(-.17,.537,.16),Vector3(.989,.537,.16),.159,C)
				mark(box(.058,.603,.134,.56,.106,.039,K),"sweep")
			elif key in ["bed","furniture"]:
				style="hammer"
				for i in 7: mark(box(.31,.482,-.162+i*.092,1.056,.061,.082,S if key=="bed" else C),"place")
				for x in [-.19,.812]: box(x,.562,.11,.049,.114,.721,C)
			elif key in ["comb","rope"]:
				for i in 5: mark(beam(Vector3(-.165,.486,.04+i*.063),Vector3(.849,.503,.04+i*.063),.055,F),"pulse")
				mark(box(.02,.562,.161,.11,.074,.419,S),"sweep")
			elif key=="skin": mark(egg(.227,.563,.123,.619,.218,.504,C),"press")
			else:
				for j in 2:
					if key=="sandal":
						egg(.089+.46*j,.486,.13,.302,.078,.562,C)
						box(.089+.46*j,.553,.13,.282,.041,.066,D)
					else: box(.332,.498,.075+.162*j,1.055,.06,.151,"803968" if key=="hem" else C)
				mark(box(.038,.563,.13,.041,.164,.122,K),"sweep")
	if title=="Оливковое масло": pigment=HONEY104
func animate(t):
	super.animate(t)
	preload("res://view/mineral106.gd").animate(self,t)
	if style=="tread":
		actor.pose(t*TAU*2.,1.,-1.,0.,0.)
		for i in 2:
			var hand=Vector3(.116*(2*i-1),.197,.089)
			var elbow=hand+Vector3(.042*(2*i-1),.018,-.075)
			actor.span(actor.arms[i][0],actor.body.transform*Vector3(.072*(2*i-1),.12,0),elbow)
			actor.span(actor.arms[i][1],elbow,hand)
		actor.body.rotation.z=.126*sin(t*TAU*2.)
const HONEY104="e4ac22"


# Keep animation targets and child indices intact, including the spark seeds.
# Update the instance buffers only when the workshop advances.
var animated_groups=[]
func batch_motion():
	var groups={}
	for item in moving:
		var p=item[0]
		if not p is MeshInstance3D or not shapes.values().has(p.mesh): continue
		var key=[p.get_parent(),p.mesh]
		if not groups.has(key): groups[key]=[]
		groups[key].append(p)
	for key in groups:
		var parts=groups[key]
		if parts.size()<3: continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=key[1]
		mm.instance_count=parts.size()
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=batch_material
		key[0].add_child(node)
		var colors=[]
		for p in parts:
			var color=p.material_override.albedo_color.srgb_to_linear()
			color.a=.88
			colors.append(color)
			p.mesh=null
		animated_groups.append([mm,parts,colors])

func sync_motion():
	for group_data in animated_groups:
		var mm:MultiMesh=group_data[0]
		var parts=group_data[1]
		var n=0
		for i in parts.size():
			if not parts[i].visible: continue
			mm.set_instance_transform(n,parts[i].transform)
			mm.set_instance_custom_data(n,group_data[2][i])
			n+=1
		mm.visible_instance_count=n
