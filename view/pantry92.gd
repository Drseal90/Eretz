extends Control
var amount=0
var water=-1.
var goal=4.
var goods=[]
var font=ThemeDB.fallback_font
var green=Color("80db8c")
var yellow=Color("ffcd50")
var red=Color("ff6959")
var ink=Color("fff1d2")
var progress94=""
var target94=0
var joy=0
var cash=0
var title=""
var diet95=""
var services=[]
var growth=""
var card=StyleBoxFlat.new()

func _ready():
	card.bg_color=Color("132d2bf5")
	card.set_corner_radius_all(10)
	card.set_border_width_all(1)
	card.border_color=Color("f4d69672")
	size=Vector2(398,475)

func inspect(h,food):
	inspect_at(h,food,h.get_viewport().get_mouse_position())

func inspect_at(h,food,mouse):
	var vp=h.get_viewport()
	if h.mode!=0 or (food.selected in food.buildings and food.buildings[food.selected].type in food.Works.MINES) or vp.gui_get_hovered_control()!=null or not vp.get_visible_rect().has_point(mouse):
		hide()
		return
	var c=h.land.pick(mouse)
	var home=h.homes.taken.get(h.w.index_of(c)) if h.w.in_bounds(c) else null
	if home==null:
		# Проверяем также верхнюю часть здания, когда луч упирается в землю за ним.
		var camera=h.land.camera
		var ray=camera.project_ray_origin(mouse)
		var dir=camera.project_ray_normal(mouse)
		var best=INF
		for origin in h.homes.plots:
			var rank=h.homes.plots[origin]
			var span=h.homes.size(rank)*.84
			var pos=h.homes.nodes[origin].position
			var bounds=AABB(pos-Vector3(span*.5,0,span*.5),Vector3(span,[0.,.57,.69,.97,1.38,1.62,1.96,2.5][rank],span))
			var hit=bounds.intersects_ray(ray,dir)
			if hit!=null and ray.distance_squared_to(hit)<best:
				home=origin
				best=ray.distance_squared_to(hit)
	if home==null:
		hide()
		return
	var p=food.pantry(h.homes.life.families[home])
	var values=[p.goods[0],p.goods[1],p.goods[3],p.goods[4]]
	var level=h.homes.plots[home]
	progress94=food.market.progress(p,level)
	target94=food.market.MINIMUM[level+1] if level<7 else 0
	var table=" · ".join(food.diet.at_table(p))+("\nК столу · "+p.extra if p.get("extra","")!="" else "")
	var name92="Дом "+h.homes.ROMAN[h.homes.plots[home]]
	var rows=[]
	for k in [0,1,4,5,6,7,3,2]:
		var goal=food.Civic.goal(k,mini(7,level+1))
		var value=food.Civic.value(p,k)
		var cap=food.Civic.DURATION[k] if k>=4 else maxi(1,goal)
		rows.append([food.Civic.SERVICE[k],value,cap,goal,food.Civic.FROM[k]])
	var gaps=food.Civic.missing_services(p,mini(level+1,7))
	var next="Высший уровень" if level==7 else ("Нужно · "+gaps[0] if gaps else "Услуги получены")
	if level<7 and not gaps and food.Civic.joy(p)<food.Civic.HAPPY[level+1]: next="Нужно довольство %d%%"%food.Civic.HAPPY[level+1]
	if level<7 and gaps:
		next="Для роста · "+gaps[0]
		if gaps.size()>1: next+="   и ещё %d"%[gaps.size()-1]
	if rows!=services or next!=growth:
		services=rows
		growth=next
		queue_redraw()
	if water!=p.drink or goal!=p.water_target or not visible or table!=diet95 or joy!=food.Civic.joy(p) or cash!=p.cash or amount!=p.bread or values!=goods or title!=name92:
		water=p.drink
		goal=p.water_target
		diet95=table
		joy=food.Civic.joy(p)
		cash=p.cash
		goods=values
		amount=p.bread
		title=name92
		queue_redraw()
	var dest=mouse+Vector2(20,-226)
	if dest.y<8: dest.y=mouse.y+18
	var limit=vp.get_visible_rect().size-size-Vector2(8,8)
	dest=dest.clamp(Vector2(8,8),limit)
	if food.label.visible and Rect2(dest,size).intersects(food.label.get_global_rect()):
		dest.x=maxf(8.,minf(mouse.x-size.x-18.,food.label.global_position.x-size.x-12.))
	position=dest
	show()

func _draw():
	if goods.size()<4: return
	draw_style_box(card,Rect2(Vector2.ZERO,size))
	var tone=green if amount>=3 else (yellow if amount==2 else red)
	var status="Хлеба достаточно" if amount>=3 else ("Мало хлеба" if amount==2 else ("Хлеб на исходе" if amount else "Нет хлеба"))
	draw_string(font,Vector2(14,23),title,HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
	draw_string(font,Vector2(119,23),status,HORIZONTAL_ALIGNMENT_RIGHT,166,16,tone)
	draw_set_transform(Vector2(33,51),-.35,Vector2(1.45,.81))
	draw_circle(Vector2.ZERO,14,Color("ad602a"))
	draw_circle(Vector2(0,-2),13,Color("f1ac4d"))
	for x in [-6,0,6]: draw_line(Vector2(x-2,-10),Vector2(x+1,1),Color("fff0b7"),2,true)
	draw_set_transform(Vector2.ZERO)
	draw_string(font,Vector2(64,45),"Хлеб   %d / 6"%amount,HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink)
	for j in 6:
		var at=Vector2(64+37*j,53)
		draw_rect(Rect2(at,Vector2(34,10)),tone if j<amount else Color("3e5350"))
		draw_rect(Rect2(at+Vector2(0,12),Vector2(34,2)),red if j<1 else (yellow if j==1 else green))
	for j in 4:
		var x=14+(j%2)*137
		var y=82+17*floori(j/2.)
		var n=goods[j]
		draw_circle(Vector2(x+4,y-4),4,green if n>=2 else (yellow if n else red))
		draw_string(font,Vector2(x+14,y),["Ткань","Плоды","Керамика","Блюда"][j]+"  "+str(n),HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)


	draw_string(font,Vector2(14,125),"Довольство %d%%     ·     Семья %s ₪"%[joy,preload("res://sim/market93.gd").fmt(cash)],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ffdb94"))


	draw_string(font,Vector2(14,149),progress94,HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink)
	var ratio=clampf(float(cash)/maxi(1,target94),0.,1.) if target94 else 1.
	draw_rect(Rect2(14,160,296,8),Color("39514c"))
	draw_rect(Rect2(14,160,296*ratio,8),green if ratio>=1. else Color("f5bd69"))


	draw_multiline_string(font,Vector2(14,195),diet95,HORIZONTAL_ALIGNMENT_LEFT,374,14,2,ink)


	var wet=green if water>=goal else (yellow if water>0 else red)
	draw_string(font,Vector2(14,240),"Вода дома  %.2f  /  %.1f на месяц"%[water,goal],HORIZONTAL_ALIGNMENT_LEFT,365,16,wet)
	draw_rect(Rect2(14,251,355,10),Color("39514c"))
	draw_rect(Rect2(14,251,355*water/24.,10),Color("77cfea") if water>=goal else wet)
	var mark=14+355*goal/12.
	draw_line(Vector2(mark,247),Vector2(mark,265),ink,2.)
	draw_line(Vector2(14,275),Vector2(382,275),Color("526962"))
	draw_string(font,Vector2(14,300),"Общественные услуги",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("ffdb94"))
	for i in services.size():
		var r=services[i]
		var x=14+190*(i%2)
		var y=325+33*(i/2)
		var color=green if r[1]>=r[3] else red
		var text=str(mini(r[1],r[2]))+"/"+str(r[2])
		if i in [2,3,4,5]: text="%d мес."%r[1]
		if i in [6,7]: text="есть" if r[1] else "нет"
		if r[3]==0:
			color=Color("9faea8")
			text="с "+["","I","II","III","IV","V","VI","VII"][r[4]]
		draw_string(font,Vector2(x,y),r[0],HORIZONTAL_ALIGNMENT_LEFT,123,14,ink)
		draw_string(font,Vector2(x+119,y),text,HORIZONTAL_ALIGNMENT_RIGHT,48,14,color)
		draw_rect(Rect2(x,y+6,166,5),Color("39514c"))
		draw_rect(Rect2(x,y+6,166*clampf(float(r[1])/r[2],0.,1.),5),color)
	draw_string(font,Vector2(14,460),growth,HORIZONTAL_ALIGNMENT_LEFT,370,15,yellow if growth.begins_with("Нужно") or growth.begins_with("Для роста") else green)
