extends "res://view/porch.gd"
const SEA=21
const SILVER=22
const FOAM=23
const ROPE=24
const OAK=25
const SKY=26
func mineral(i):
	if i>=21: return Color(["287977","c5ddd3","fcf2cd","d9aa67","713e29","5896a0"][i-21])
	return super.mineral(i)
func bake():
	finish_prop()
	for n in get_children():
		n.material_override=silk
		n.visibility_range_end=48
func coil(x,y,z,r):
	for k in 3:
		for j in 20:
			var a=TAU*j/20.
			var b=TAU*(j+1)/20.
			var center=Vector3(x,y+.016*k,z)
			rod(center+Vector3(cos(a),0,sin(a))*r,center+Vector3(cos(b),0,sin(b))*r,.023,ROPE)
func fish(x,y,z,a,k):
	var d=Vector3(sin(a),0,cos(a))
	var u=Vector3(d.z,0,-d.x)
	var p=Vector3(x,y,z)
	for i in 8:
		var f=(i+.5)/8.
		var at=p+d*(.106-.226*f)
		var w=.092*pow(sin(PI*f),.56)*(1.19-.43*f)
		shape(at,Vector3(w,.62*w,.058),SILVER,Vector3(.04,a,.03))
		shape(at+Vector3.UP*.267*w,Vector3(w*.58,.18*w,.046),SKY if k%2 else SEA,Vector3(0,a,0))
	for s in [-1,1]:
		rod(p-d*.097,p-d*.151+u*.039*s,.027,SKY)
		pole(x+d.x*.066+s*u.x*.018,y+.029,z+d.z*.066+s*u.z*.018,.008,.009,ASH)
func crate(x,y,z):
	for s in [-1,1]:
		box(x+s*.211,y+.056,z,.028,.114,.36,WOOD)
		box(x,y+.056,z+s*.175,.44,.114,.034,WOOD)
	box(x,y,z,.43,.023,.35,OAK)
func cargo():
	for j in 2:
		for i in 4: fish((i-1.5)*.096,.06+j*.058,.015*sin(i*6+j),.18*sin(i+j)+PI*((i+j)%2),i)
func pier():
	for j in 39:
		var z=-.68+j*.14
		var w=1.21+.045*sin(j*3.1)+.38*smoothstep(30.,35.,j)
		box(.012*sin(j),.155+.005*cos(j),z,w,.086,.142,WOOD if j%3 else BRICK,0,.91+.12*sin(j*4.))
		for s in [-1,1]: pole(.48*s,.201,z,.014,.009,OAK)
	for s in [-1,1]:
		box(.465*s,.075,1.97,.108,.136,5.6,OAK)
		for j in 6:
			var z=-.47+j*.999
			var x=(.574 if j<5 else .715)*s
			pole(x,-.04,z,.081,.94,WOOD,86)
			pole(x,.433,z,.075,.012,REED)
			for i in 3: pole(x,.318+.026*i,z,.083,.023,ROPE)
			if j>=2: continue
			for k in 8:
				var u=k/8.
				var v=(k+1)/8.
				rod(Vector3(x,.37-.106*sin(u*PI),z+u),Vector3(x,.37-.106*sin(v*PI),z+v),.028,ROPE)
		for z in [-.38,1.41]: pole(.57*s,.84,z,.041,1.44,OAK)
	# Парусиновый навес с мягким провисом.
	for j in 15:
		var x=(j-7)*.106
		var dye=SEA if (j/2)%2==0 else FLAX
		for i in 9:
			var z=-.53+i*.26
			var y=1.58+.142*cos(x*2.)-.105*sin(i*PI/8.)
			shape(Vector3(x,y,z),Vector3(.117,.064,.302),dye,Vector3(.158*cos(i*PI/8.),0,-.27*sin(x*2.)))
			if i in [0,8]: box(x,y-.059,z+(.11 if i else -.11),.11,.141+.02*cos(j),.049,dye)
	for s in [-1,1]: rod(Vector3(.57*s,1.54,-.62),Vector3(.57*s,1.54,1.7),.073,OAK)
	basket(-.322,1.86,.202,1.48)
	basket(-.301,2.25,.202,1.27)
	coil(.303,.214,2.62,.141)
	coil(-.43,.214,4.3,.135)
	for j in 3: crate(.28,.214,.12+j*.42)
	for i in 2: crate((i*2-1)*.39,.209,3.2+.16*i)
	for j in 6: fish(.17+(j%3)*.102,.34,.08+(j/3)*.4,.13*j,j)
	# Шест для сушки сетей.
	for z in [.08,1.27]: pole(-.597,.76,z,.039,1.14,WOOD)
	rod(Vector3(-.597,1.29,-.04),Vector3(-.597,1.29,1.37),.06,WOOD)
	for j in 14:
		var z=j*.085
		for d in [-1,1]:
			var a=Vector3(-.60,1.25,z+.1)
			var b=Vector3(-.66,.60+.09*sin(j*.4),clampf(z+d*.38,.02,1.13)+.1)
			rod(a,b,.011,ROPE)
func rail(side,t,k):
	var z=1.17*sin(t)
	var raised=pow(absf(sin(t)),4.)
	var w=cos(t)*(.31+.032*k)
	return Vector3(side*w,.018+.069*k+.19*raised,z)
func hull(dye):
	for j in 19:
		var z=(j-9)*.119
		box(0,.036+.062*pow(z,4.),z,.653*sqrt(maxf(.01,1.-z*z/1.31)),.105,.134,WOOD)
	for s in [-1,1]:
		for k in 5:
			for i in 24:
				var a=rail(s,PI*(i/24.-.5),k)
				var b=rail(s,PI*((i+1)/24.-.5),k)
				var color=[OAK,WOOD,BRICK,dye,ROPE][k]
				var e=(b-a).normalized()*.018
				rod(a-e,b+e,.095 if k<4 else .072,color)
		for k in 5: pole(0,.257+.064*k,1.162*s,.063,.092,WOOD)
		pole(0,.566,1.162*s,.064,.068,dye,80)
		pole(0,.604,1.162*s,.048,.033,ROPE)
	for z in [-.68,-.22,.42]: box(0,.206,z,.74*sqrt(1.-z*z/1.51),.052,.136,REED)
	coil(.013,.149,.737,.129)
	crate(0,.227,-.68)
	for s in [-1,1]: pole(s*.423,.341,-.112,.032,.124,WOOD)
func oar():
	rod(Vector3(0,0,-.28),Vector3(0,0,.86),.036,REED)
	box(0,0,.914,.127,.043,.398,WOOD)
	box(0,.024,1.01,.131,.012,.047,SEA)
func wake():
	for s in [-1,1]:
		for j in 16:
			shape(Vector3(s*(.365+.035*j),.0,.45-.156*j),Vector3(.03+.024*sin(.9*j),.013,.114+.053*cos(j)),SILVER,Vector3(0,-s*.26,0))
