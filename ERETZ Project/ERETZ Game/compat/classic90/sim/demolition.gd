extends RefCounted
# Objects already present when the scenario starts belong to the map.
var original_houses={}
var original_buildings={}
var original_roads={}
var w
var lab
var kind=""
var ids=[]
var refusal=""

func setup(host):
	lab=weakref(host)
	w=host.w
	for i in w.houses: original_houses[i]=true
	for id in w.buildings: original_buildings[id]=true
	for i in w.roads.size():
		if w.roads[i]: original_roads[i]=w.roads[i]

func town_state():
	var blocks=[]
	for i in w.roads.size():
		if w.roads[i]==w.ROADBLOCK: blocks.append(i)
	return {houses=w.houses,buildings=w.buildings,next_id=w.next_building_id,blocks=blocks}

func restore_town(town):
	if town==town_state(): return
	for i in w.roads.size():
		if w.roads[i]==w.ROADBLOCK: w.roads[i]=0
	for i in town.blocks: w.roads[i]=w.ROADBLOCK
	w.houses.assign(town.houses)
	w.buildings.assign(town.buildings)
	w.next_building_id=town.next_id
	w.occupied.fill(0)
	for id in w.buildings:
		for c in w.building_cells(id): w.occupied[w.index_of(c)]=id
	w.changed.emit()

func at(i):
	if i<0: return ""
	var m=lab.get_ref().m
	if i in m.bridges: return "Мост"
	if i in w.houses and i not in original_houses: return "Дом"
	var id=w.occupied[i]
	if id and id not in original_buildings and w.check_demolish(w.cell_of(i))=="": return "Здание"
	if w.has_roadblock(w.cell_of(i)) and original_roads.get(i,0)!=w.ROADBLOCK: return "Застава"
	if i in original_roads: return ""
	if i in m.cells and m.cells[i].built>0: return "Дорога"
	return ""

func reset():
	ids.clear()
	kind=""
	refusal=""

func plan(first):
	reset()
	kind=at(first)
	if kind=="": return
	var m=lab.get_ref().m
	if kind=="Мост":
		var left=first
		while left-1 in m.bridges: left-=1
		while left in m.bridges:
			ids.append(left)
			left+=1
		for line in m.lines:
			if first in line.path:
				refusal="Сначала уберите рейс через мост"
				break
	elif kind=="Здание":
		for c in w.building_cells(w.occupied[first]): ids.append(w.index_of(c))
	else: ids.append(first)
	if m.jobs: refusal="Дождитесь окончания укладки"

func remove(kind_name,tiles):
	kind=kind_name
	ids.assign(tiles)
	var host=lab.get_ref()
	var m=host.m
	assert(not ids.is_empty())
	var first=ids[0]
	var edit={object=kind,tiles=ids.duplicate(),before={}}
	match kind:
		"Дорога":
			for i in ids:
				var s=m.cells[i]
				edit.before[i]=[s.built,s.hits,s.hp,s.last]
				s.built=0
				s.hits=0.
				s.hp=100.
				s.last=m.day
				m.refresh(i)
		"Мост":
			for i in ids:
				if i in m.cells:
					edit.before[i]=m.cells[i].duplicate(true)
					m.cells.erase(i)
				m.bridges.erase(i)
				m.net.remove_point(i)
		_:
			if kind=="Дом": edit.house=w.houses[first].duplicate(true)
			if kind=="Здание":
				edit.id=w.occupied[first]
				edit.building=w.buildings[edit.id].duplicate(true)
			var result=w.demolish(w.cell_of(first))
			assert(result=="")
			for i in ids:
				if not m.net.has_point(i): m.open_cell(i)
	return edit

func check_undo(edit):
	var m=lab.get_ref().m
	for i in edit.tiles:
		if edit.object=="Мост":
			if m.net.has_point(i): return "Здесь уже есть мост"
		elif edit.object=="Дорога":
			if not m.net.has_point(i): return "Участок уже занят"
		else:
			if edit.object=="Застава" and not w.has_road(w.cell_of(i)): return "Сначала восстановите дорогу"
			if edit.object!="Застава" and not w.is_free(w.cell_of(i)): return "Участок уже занят"
			for line in m.lines:
				if i in line.path: return "Сначала уберите рейс через участок"
	if edit.object=="Мост" and (not m.net.has_point(edit.tiles[0]-1) or not m.net.has_point(edit.tiles[-1]+1)):
		return "Берега заняты"
	return ""

func undo(edit):
	var host=lab.get_ref()
	var m=host.m
	var first=edit.tiles[0]
	match edit.object:
		"Мост":
			var stock=m.stock
			m.stock+=6*edit.tiles.size()
			var ok=m.bridge(w.cell_of(first))
			m.stock=stock
			assert(ok)
			for i in edit.before:
				m.cells[i]=edit.before[i]
				m.refresh(i)
		"Дорога":
			for i in edit.tiles:
				var s=m.state(i)
				var old=edit.before[i]
				s.built=old[0]
				s.hits=old[1]
				s.hp=old[2]
				s.last=old[3]
				m.refresh(i)
		_:
			if edit.object=="Дом": w.houses[first]=edit.house
			elif edit.object=="Застава": w.roads[first]=w.ROADBLOCK
			else:
				w.buildings[edit.id]=edit.building
				for i in edit.tiles: w.occupied[i]=edit.id
			for i in edit.tiles:
				if m.net.has_point(i): m.net.remove_point(i)
				m.cells.erase(i)
			w.changed.emit()


