extends "res://view/workshop103.gd"
const Code=preload("res://sim/works104.gd")
const Station=preload("res://view/station104.gd")
const TONES={"claybank":"b55334","sand":"e7bc69","salt":"a4e2df","gold":"f5b527","silver":"b5dcfa","ashlar":"eed399","basalt":"505879","gypsum":"fff0dd","ochre":"cc4c21","grove":"658653","pit":"6c8994","kilns":"ba5036","joiner":"be7a35","flax":"564792","hides":"935339","forge":"364357","cook":"ad473a","milkroom":"4b9198","press":"6a7840","dry":"b68446"}
var kind
var gate=Vector3(0,-.045,1.5)
var scene
var last=""
var carrier
var parcel
var racks=[]
var hue
var near=-1.
var fast_view="--fast-view" in OS.get_cmdline_user_args()
var farm=false

static func attach_farm(model,k):
	var p=load("res://view/yard104.gd").new()
	model.add_child(p)
	p.name="Shift104"
	p.kind=k
	p.farm=true
	p.position=Vector3(0,.061,.72 if k!="field" else 1.18)
	if k=="shop": p.position.z=.442
	if k=="bakery": p.position.z=.457
	if k=="quern" or k=="granary": p.position.z=.797
	p.scale=Vector3.ONE*.83

func build_site(k,_land):
	kind=k
	hue=TONES.get(k,"328586" if k in ["ship125","loom125","sew125","spin125"] else "a55437")
	position.y+=.057
	box(0,-.096,0,1.985,.171,1.985,"927253")
	box(0,-.012,0,1.97,.024,1.97,"ceab78")
	for i in 10:
		box(-.886+i*.197,.025,.962,.191,.05,.073,S)
		for s in [-1,1]: box(.935*s,.081,-.862+i*.185,.085,.162,.179,"b88c61" if i%2 else S)
	box(0,.316,-.819,1.88,.632,.269,"ce9463")
	for j in 8:
		box(-.811+.232*j,.083,-.671,.219,.159,.065,S)
		box(-.811+.232*j,.681,-.803,.22,.101,.335,"e5be85")
	for x in [-.843,.843]:
		drum(x,.372,-.38,.035,.744,W)
		box(x,.69,-.591,.093,.078,.811,D)
	for i in 15:
		if (k in Code.MINES and k not in ["forge","pit"]) or k in ["pit","forge","kilns","joiner","dry"]: break
		var x=-.823+.118*i
		var tint=F if i%5==2 else hue
		box(x,.737,-.634,.12,.053,.741,tint).rotation.x=.083
		box(x,.683,-.273,.116,.091,.03,tint)
		egg(x,.635,-.274,.115,.038,.027,tint)
	match k:
		"pit","forge":
			for j in 9:
				var x=(j-4)*.193
				var y=.715+(.28 if absf(x)<.41 else .08)+.07*cos(j*4.)
				box(x,y*.5,-.795,.234,y,.33,["806861","ab8b6c","8b7b74"][j%3]).rotation.z=.084*cos(j)
				egg(x,y,-.799,.219,.138,.263,K)
			box(-.165,.419,-.598,.677,.814,.086,"342622")
			for x in [-.498,.168]: box(x,.396,-.531,.075,.834,.122,W)
			box(-.165,.84,-.533,.851,.095,.151,W)
		"joiner","dry":
			for i in 23:
				var x=-.86+.078*i
				beam(Vector3(x,.81,-.982),Vector3(x,.711,-.328+.028*sin(i)),.078,S if i%3 else "bc8840")
		"kilns":
			for i in 7:
				for j in 3: box(-.747+.163*i,.736+.079*j,-.817,.154,.07,.204,C if (i+j)%2 else R)
	if k in ["joiner","grove"]:
		for j in 4:
			var pos=Vector3(-.806+.053*(j%2),.069+.108*(j/2),.518)
			beam(pos,pos+Vector3(0,0,.298),.102,W)
			beam(pos+Vector3(0,0,.294),pos+Vector3(0,0,.305),.083,S)
	if k=="press":
		for i in 9: egg(-.78+.04*sin(i),.141+.06*cos(i),.492+.04*i,.087,.096,.089,"714563" if i%2 else G)
	if k=="flax":
		for i in 6: egg(-.79+.044*cos(i),.092+.051*sin(i),.457+.058*i,.117,.133,.131,[A,B,RED][i%3])
	if k=="hides":
		for x in [-.67,-.22]:
			egg(x,.396,-.569,.352,.447,.056,C)
			for s in [-1,1]: box(x+s*.108,.378,-.574,.097,.49,.031,C)
	for i in 6:
		if (k in Code.MINES and k not in ["forge","pit"]): break
		var x=-.748+.127*i
		match k:
			"pit","forge":
				box(x,.148,-.51,.119,.287,.214,K if i%2 else D)
				egg(x,.305,-.51,.099,.103,.096,C if k=="forge" else F)
			"grove","joiner": drum(x,.183,-.491,.054,.365+.105*sin(i),W)
			"flax","hides": box(x,.411,-.633,.12,.37+.071*cos(i),.027,hue if i%2 else S)
			_: pot(x,.006,-.516,.33)
	if (k in Code.MINES and k not in ["forge","pit"]):
		preload("res://view/mineral106.gd").facade(self,k)
	elif k=="kilns":
		for j in 6: drum(.661,.07+.145*j,-.592,.264-.023*j,.146,"c77143")
		box(.659,.146,-.342,.181,.214,.043,D)
	elif k in ["forge","cook","smelt125","smith125","jewel125"]:
		for j in 5: drum(.627,.09+j*.157,-.58,.219-.018*j,.164,R if j%2 else C)
		drum(.627,.811,-.58,.128,.057,D)
	elif k=="grove":
		drum(.705,.41,-.519,.068,.82,W)
		for j in 4: egg(.705+.117*cos(j*2),.856+.087*sin(j),-.53+.133*sin(j*2),.401,.455,.387,G)
	else:
		pot(.702,0,-.526,1.)
		pot(.44,0,-.499,.66)
	merge_facade()
	for j in 3:
		var x=.471+.145*j
		var a=group(x,.012,.653)
		box(0,.077,0,.139,.155,.228,hue,a)
		for z in [-.072,.072]: box(0,.08,z,.144,.16,.021,S,a)
		racks.append(a)
	carrier=Carrier.new()
	add_child(carrier)
	carrier.build(Props.REED)
	carrier.jug.hide()
	for s in [-1,1]: egg(0,0,0,.057,.055,.057,"bf825d",carrier)
	parcel=group(0,0,0)
	box(0,.075,0,.24,.15,.19,hue,parcel)
	for x in [-.08,.08]: box(x,.075,0,.021,.157,.197,S,parcel)
	parcel.hide()
	carrier.hide()

# Объединяем только неподвижные детали до создания грузов и работников.
func merge_facade():
	var surfaces={}
	for part in get_children():
		if not part is MeshInstance3D: continue
		var mat=part.material_override
		if not surfaces.has(mat):
			var tool=SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			surfaces[mat]=tool
		surfaces[mat].append_from(part.mesh,0,part.transform)
		part.free()
	for mat in surfaces:
		var facade=MeshInstance3D.new()
		facade.mesh=surfaces[mat].commit()
		facade.material_override=mat
		add_child(facade)

func present(opcode,k,t,live):
	if fast_view and is_inside_tree():
		var camera=get_viewport().get_camera_3d()
		if camera and camera.projection==Camera3D.PROJECTION_PERSPECTIVE and camera.global_position.distance_squared_to(global_position)>1225.:
			if scene: scene.hide()
			return
		if scene: scene.show()
	var token=opcode+k+str(live) if kind in Code.MINES else opcode+k
	if token!=last:
		last=token
		if scene: scene.free()
		scene=Station.new()
		add_child(scene)
		scene.scale=Vector3.ONE*(.315 if farm else .415)
		scene.position=Vector3(-.062,.024,.074) if not farm else Vector3.ZERO
		scene.load_stage(opcode,k,true)
		if farm and kind in ["shop","quern","granary","bakery"]:
			for ch in scene.get_children():
				if ch!=scene.actor and ch!=scene.tool: ch.hide()
		else:
			scene.batch_static(scene.moving.map(func(entry):return entry[0]))
	scene.actor.visible=live
	if live or near<0.: scene.animate(t)
	if kind in Code.MINES: scene.visible=live
	for pair in scene.moving:
		if pair[1] in ["fire","steam","chip","bubble","stream","flow106","spark106"] and not live: pair[0].hide()
		elif pair[1] in ["fire","steam","bubble"] and live: pair[0].show()
	if scene.tool: scene.tool.visible=live
	near=t

func animate_site(b,_m,_elapsed):
	var loading=b.has("loading102")
	var live=b.workers>0
	var k=b.get("last104","")
	var t=b.processing
	var path
	var step
	var total=0
	if kind in Code.SITES:
		path=Code.PATH[k].split(" ")
		step=Code.STEP
		live=live and b.batch!=""
		for n in b.bin96.values(): total+=n
	else:
		var queue=b.get("queue104",[])
		live=live and not queue.is_empty()
		if queue: k=queue[0][0]
		if not k: k={"press":"Оливковое масло","cook":"Каша","dry":"Изюм","milkroom":"Сыр"}[kind]
		path=Code.FOOD[k].split(" ")
		step=.92
		for lots in b.lots.values():
			for n in lots.values(): total+=n
	for j in 3: racks[j].visible=total>j
	present(path[mini(int(t/step),path.size()-1)],k,fposmod(t/step,1.),live and not loading)
	carrier.visible=loading
	parcel.visible=loading
	if loading:
		var u=b.loading102.time/2.4
		var start=Vector3(.506,.075,.62)
		var end=gate+Vector3(0,.165,-.442)
		var point=carry(start,end,u)
		parcel.position=point
		var base=Vector3(point.x,0,point.z-.238)
		pose_worker(carrier,base,point+Vector3.UP*.054,1.,14.*u,.099,.229)
		racks[0].hide()

func work(b,m,dt):
	if not b.workers:
		hide()
		return
	var active=true
	var key=Code.FARM[kind].split(" ")[0]
	var item=kind
	b.time104=b.get("time104",0.)+dt
	var t=fposmod(b.time104/2.6,1.)
	if kind=="field":
		key="reap" if b.made and t<.6 else "straw" if b.made else "sow" if m==10 else "grow"
		active=b.made>0 or b.sown
	elif kind in ["quern","bakery"]:
		active=b.raw>0 and b.stock<80
		if kind=="bakery": key="knead" if fposmod(b.time104,5.2)<2.6 else "bake"
	elif kind=="shop": active=b.stock>0 or b.sold>0
	elif kind=="granary": active=b.stock>0
	else:
		if not b.get("harvest104",[]): active=false
		else:
			item=b.harvest104[0]
			key={"Руно":"wool","Баранина":"meat"}.get(item,key)
			b.work104=b.get("work104",0.)+dt
			t=minf(1.,b.work104/2.85)
			if t>=1.:
				b.harvest104.pop_front()
				b.work104=0.
	visible=active
	if active: present(key,item,t,true)

