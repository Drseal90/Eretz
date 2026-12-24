extends "res://view/carrier89.gd"
var cargo
var wheels=[]
static var chassis=[]
static var loads={}
# Одинаковое содержимое тележек имеет общую сетку, но разные позы.
static func load_key(kind,item):
	match item:
		"": return kind
		"Золотой слиток","Золотое украшение","Сусальное золото": return "gold"
		"Серебряный слиток","Серебряный лист","Серебряная накладка","Тёсаный блок": return "silver"
		"Базальтовая плита","Сухая штукатурка","Глина","Пигмент","Ткань","Накидка","Сыр": return item
		"Руно","Пряжа","Фитиль": return "wool"
		"Молоко","Вино","Оливковое масло","Кувшин","Сосуд","Мёд": return "jug"
		"Посуда","Каша","Лепёшка": return "pot"
		_: return "red" if kind=="retail" else "reed"

func assemble(kind,item=""):
	build(P.RED if kind in ["shop","retail"] else (P.FLAX if kind=="bakery" else P.REED))
	jug.hide()
	if chassis.is_empty():
		build_frame()
	else:
		from_meshes(chassis[0])
		for side in [-1,1]:
			var wheel=from_meshes(chassis[1])
			wheel.position=Vector3(side*.25,.131,.44)
			wheels.append(wheel)
	var key=load_key(kind,item)
	if loads.has(key):
		cargo=from_meshes(loads[key])
	else:
		build_cargo(kind,item)
		loads[key]=meshes_of(cargo)

func build_frame():
	var frame=piece()
	for i in 5: frame.box(0,.132,.285+i*.082,.429,.039,.078,P.WOOD)
	for side in [-1,1]:
		frame.box(.205*side,.215,.446,.036,.139,.44,P.BRICK)
		frame.rod(Vector3(.094*side,.249,.163),Vector3(.18*side,.146,.454),.034,P.WOOD)
	for z in [.247,.647]: frame.box(0,.203,z,.435,.103,.028,P.WOOD)
	frame.rod(Vector3(-.281,.124,.44),Vector3(.281,.124,.44),.038,P.WOOD)
	seal(frame)
	for side in [-1,1]:
		var wheel=piece()
		wheel.position=Vector3(side*.25,.131,.44)
		for j in 14:
			var a=TAU*j/14.
			var b=TAU*(j+1)/14.
			var p=Vector3(0,.12*sin(a),.12*cos(a))
			wheel.rod(p,Vector3(0,.12*sin(b),.12*cos(b)),.033,P.WOOD)
			if j%2==0: wheel.rod(Vector3.ZERO,p,.017,P.REED)
		seal(wheel)
		wheels.append(wheel)
	chassis=[meshes_of(frame),meshes_of(wheels[0])]

func build_cargo(kind,item):
	cargo=piece()
	if item!="":
		for x in [-.09,.09]:
			for z in [.35,.54]:
				if item in ["Золотой слиток","Серебряный слиток","Сусальное золото","Серебряный лист","Золотое украшение","Серебряная накладка","Тёсаный блок","Базальтовая плита"]:
					var tint=P.REED if "олот" in item else P.WOOD if item=="Базальтовая плита" else P.ASH
					for j in 3: cargo.box(x,.186+.049*j,z,.163,.046,.17,tint)
					cargo.box(x,.229,z,.025,.169,.183,P.BRICK)
				elif item=="Сухая штукатурка":
					cargo.pole(x,.23,z,.08,.146,P.FLAX,84)
					cargo.pole(x,.313,z,.053,.038,P.REED)
				elif item=="Глина":
					cargo.pole(x,.217,z,.094,.138,P.BRICK,83)
					cargo.pole(x+.012,.291,z-.008,.068,.05,P.RED,72)
				elif item=="Пигмент":
					cargo.pole(x,.231,z,.078,.156,P.BRICK)
					cargo.pole(x,.312,z,.067,.026,P.RED)
				elif item in ["Ткань","Накидка"]:
					for j in 3: cargo.box(x,.18+.032*j,z,.17,.03,.166,P.FLAX if j==1 else P.RED if item=="Накидка" else P.ASH)
					cargo.box(x,.21,z,.026,.101,.173,P.REED)
				elif item in ["Руно","Пряжа","Фитиль"]:
					cargo.pole(x,.219,z,.081,.132,P.FLAX)
					cargo.pole(x,.22,z,.083,.024,P.REED)
				elif item in ["Молоко","Вино","Оливковое масло","Кувшин","Сосуд","Мёд"]:
					cargo.pole(x,.205,z,.079,.155,P.BRICK)
					cargo.pole(x,.287,z,.045,.052,P.BRICK)
					cargo.pole(x,.318,z,.047,.018,P.FLAX)
				elif item in ["Сыр","Посуда","Каша","Лепёшка"]:
					for j in 3: cargo.pole(x,.186+j*.045,z,.082,.041,P.FLAX if item=="Сыр" else P.REED)
				else:
					cargo.box(x,.216,z,.172,.114,.174,P.WOOD)
					for j in [-.04,.04]:
						for i in [-.04,.04]: cargo.pole(x+i,.284,z+j,.042,.058,P.RED if kind=="retail" else P.REED,75)
		seal(cargo)
		return
	if kind!="shop":
		for x in [-.09,.09]:
			for z in [.36,.526]:
				cargo.pole(x,.257,z,.087,.205,P.FLAX if kind=="bakery" else P.REED,84)
				cargo.pole(x,.36,z,.073,.034,P.WOOD)
				cargo.pole(x,.383,z,.061,.028,P.LIME if kind=="bakery" else P.REED)
		seal(cargo)
		return
	for j in 2:
		for x in 3:
			for z in 3:
				var p=Vector3((x-1)*.119,.193+j*.082,.32+.12*z)
				cargo.pole(p.x,p.y,p.z,.062,.088,P.REED,73)
				cargo.box(p.x,p.y+.044,p.z,.054,.009,.012,P.FLAX)
	seal(cargo)

var prev109
var goal109
func smooth109(changed,alpha):
	if changed:
		prev109=goal109
		goal109=transform
		if prev109==null or prev109.origin.distance_squared_to(position)>1.5: prev109=goal109
	if goal109!=null: transform=prev109.interpolate_with(goal109,alpha)

func roll(phase,moving,amount):
	pose(phase,1. if moving else 0.,-1.,0.,0.)
	cargo.visible=amount>0
	for w in wheels: w.rotation.x=phase/1.56
