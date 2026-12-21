extends RefCounted
# Прокладка по четырём сторонам клетки. Смета не меняет карту.
const PRICE=[0,0,0,1,2,4,7]
var history=[]

func elbow(w,a,b,vertical):
	var p=w.cell_of(a)
	var end=w.cell_of(b)
	var ids=[a]
	for axis in ([1,0] if vertical else [0,1]):
		while p[axis]!=end[axis]:
			p[axis]+=signi(end[axis]-p[axis])
			ids.append(w.index_of(p))
	return ids

func quote(m,a,b,target,vertical=false,auto_path=false,typed=false):
	var path=elbow(m.w,a,b,vertical)
	if auto_path and target and a!=b:
		var route=m.route(a,b)
		if not route.is_empty(): path=Array(route)
	var q={typed=typed,path=path,changes=[],cost=0,error="",target=target}
	var prev=-1
	for i in path:
		if not m.net.has_point(i):
			q.error="Препятствие · измените путь"
			return q
		if prev>=0 and not m.net.are_points_connected(prev,i):
			q.error="Непроходимый перепад или край моста"
			return q
		prev=i
		if i in m.bridges: continue
		if target>0 and m.w.unusable89(i):
			q.error=m.w.refusal89(m.w.cell_of(i))
			return q
		var old=m.level(i)
		if (target==0 and old>=3) or (target>old):
			q.changes.append(i)
			q.cost+=maxi(0,PRICE[target]-PRICE[old])
	if q.changes.is_empty(): q.error="Нет участков для изменения"
	elif not typed and q.cost>m.stock: q.error="Не хватает материалов"
	elif not m.jobs.is_empty(): q.error="Дождитесь окончания укладки"
	return q

func apply(m,q):
	if q.error!="" or (not q.get("typed",false) and q.cost>m.stock) or not m.jobs.is_empty(): return false
	if q.target>0:
		for i in q.changes:
			if m.w.unusable89(i): return false
	var before={}
	for i in q.changes:
		var s=m.state(i)
		before[i]=[s.built,s.hp,s.hits,s.last]
		s.built=q.target
		s.hp=100.
		s.hits=0. if not q.target else maxf(200.,s.hits)
		s.last=m.day
		m.refresh(i)
	var legacy=0 if q.get("typed",false) else q.cost
	m.stock-=legacy
	history.append([before,legacy])
	if history.size()>32: history.pop_front()
	m.dirty=true
	return true

func undo(m):
	if history.is_empty() or not m.jobs.is_empty(): return false
	var edit=history.pop_back()
	for i in edit[0]:
		var s=m.state(i)
		var old=edit[0][i]
		s.built=old[0]
		s.hp=old[1]
		s.hits=old[2]
		s.last=old[3]
		m.refresh(i)
	m.stock+=edit[1]
	m.dirty=true
	return true
