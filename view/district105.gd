extends RefCounted
# Диагностика строится по адресам, не меняя учёт и сохранения.
static func row(f,h,east):
	var totals={homes=0,staff=0,working=0,water=0,shops=0,food=0,wares=0,sites=0,offline=0,commuters=0}
	for id in f.houses:
		if (f.cell_of(id).x>=27)!=east: continue
		var p=f.houses[id]
		totals.homes+=1
		totals.staff+=p.people
		totals.water+=int(f.cell_of(id) in h.rain89.net.reach)
		totals.shops+=int(p.shop)
		totals.food+=int(p.bread>0 and p.goods[1]>0 and p.goods[4]>0)
		totals.wares+=int(p.goods[0]>0 and p.goods[3]>0)
	for id in f.buildings:
		var b=f.buildings[id]
		var local=(f.cell_of(id).x>=27)==east
		if local:
			totals.sites+=1
			totals.offline+=int(b.workers==0)
		for home in b.team:
			if (f.cell_of(home).x>=27)==east:
				totals.working+=1
				if not local: totals.commuters+=1
	for b in f.state.community.sites:
		if b.worker in f.houses and (f.cell_of(b.worker).x>=27)==east:
			totals.working+=1
			if (b.center.x>=27)!=east: totals.commuters+=1
	return totals

static func report(f,h):
	var lines=["КВАРТАЛЫ   ·   F10   ·   Месяц "+str(f.market.data.cycle+1)]
	for east in [false,true]:
		var r=row(f,h,east)
		lines.append("")
		lines.append(("ВОСТОК" if east else "СТАРЫЙ ГОРОД")+"   ·   Домов %d   ·   Дворов %d"%[r.homes,r.sites])
		lines.append("Заняты %d/%d   ·   В другом районе %d"%[r.working,r.staff,r.commuters])
		lines.append("Доступ к воде %d   ·   К лавке %d"%[r.water,r.shops])
		lines.append("Полный рацион %d   ·   Ткань и посуда %d"%[r.food,r.wares])
		if r.offline: lines.append("Без работников · "+str(r.offline))
	lines.append("")
	for shop in f.trade.clients:
		var s=f.buildings[shop].get("stores",{})
		var parts=[]
		for k in ["Ткань","Посуда"]:
			var need=0
			for id in f.trade.clients[shop]:
				if preload("res://sim/stock107.gd").due(f.houses[id],k)<=3: need+=1
			parts.append("%s %d + %d / %d"%[k,s.get(k,0),preload("res://sim/stock107.gd").incoming(f,shop,k),need])
		lines.append("Лавка "+str(f.cell_of(shop))+"   ·   "+str(f.trade.clients[shop].size())+" семей")
		lines.append("   ·   ".join(parts))
	lines.append("На полке + в пути / замена за 3 мес.")
	lines.append("Тележек в пути %d   ·   Доставок %d"%[f.haul.fleet.size()+f.trade.carts.size()+h.homes.life.shared89.water108.fleet.size(),f.state.get("delivered",0)])
	lines.append("Казна %s ₪   ·   Резерв %s ₪"%[f.market.fmt(f.market.data.treasury),f.market.fmt(f.market.data.reserve)])
	lines.append("Кадр %.1f мс   ·   Вызовов отрисовки %d"%[1000./maxi(1,Engine.get_frames_per_second()),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	return "\n".join(lines)

