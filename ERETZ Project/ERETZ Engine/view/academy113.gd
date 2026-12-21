extends PanelContainer
const E=preload("res://sim/academy113.gd")
var host
var stats=Label.new()
var status=Label.new()
var brief=Label.new()
var nodes=[]
var gauges=[]
var intake
var post
var map_button
var branch=0
var tabs=[]
var titles=["Гражданские","Военные","Морские"]
var accents=["84ddbe","f1c57c","eda290"]

func skin(color,margin=8):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.set_corner_radius_all(9)
	s.set_content_margin_all(margin)
	return s

func setup(h):
	host=weakref(h)
	h.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal=Control.GROW_DIRECTION_BOTH
	grow_vertical=Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel",skin("102b2afb",19))
	var layout=VBoxContainer.new()
	add_child(layout)
	layout.add_theme_constant_override("separation",10)
	var head=HBoxContainer.new()
	layout.add_child(head)
	var title=Label.new()
	title.text="Университет   /   Древо технологий"
	title.add_theme_font_size_override("font_size",24)
	title.modulate=Color("ffe6ad")
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(title)
	map_button=h.button(head," На карте ",locate)
	h.button(head," Закрыть ",close)
	layout.add_child(stats)
	stats.modulate=Color("ddeddf")
	var menu=HBoxContainer.new()
	layout.add_child(menu)
	for k in 3:
		var tab=h.button(menu,"",switch_branch.bind(k))
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.y=39
		tabs.append(tab)
	for k in 2:
		var col=HBoxContainer.new()
		layout.add_child(col)
		col.add_theme_constant_override("separation",6)
		for j in 3:
			var i=k*3+j
			if j:
				var arrow=Label.new()
				arrow.text="→"
				arrow.modulate=Color("ffdc98")
				col.add_child(arrow)
			var cell=VBoxContainer.new()
			col.add_child(cell)
			var btn=h.button(cell,"",select_cell.bind(i))
			btn.custom_minimum_size=Vector2(282,92)
			for state in ["normal","hover","pressed","disabled"]:
				btn.add_theme_stylebox_override(state,skin({"normal":"244747","hover":"375957","pressed":"3f6257","disabled":"1c3737"}[state]))
			btn.add_theme_color_override("font_disabled_color",Color("b4c6bf"))
			nodes.append(btn)
			var bar=ProgressBar.new()
			bar.show_percentage=false
			bar.custom_minimum_size.y=5
			bar.add_theme_stylebox_override("fill",skin(accents[k],0))
			bar.add_theme_stylebox_override("background",skin("36504d",0))
			gauges.append(bar)
			cell.add_child(bar)
	layout.add_child(status)
	status.modulate=Color("ffdc98")
	layout.add_child(brief)
	brief.add_theme_font_size_override("font_size",15)
	var controls=HBoxContainer.new()
	layout.add_child(controls)
	intake=h.button(controls,"",toggle_admission)
	h.button(controls," Построить университет · 480 ₪ ",build.bind("college"))
	post=h.button(controls," Пост стражи · 270 ₪ ",build.bind("guard"))
	post.tooltip_text="Военное дело · один офицер с высшим образованием"
	hide()

func open():
	var h=host.get_ref()
	var f=h.rain89.net.food
	h.choose(0)
	f.community.close()
	f.market.expanded=false
	f.selected=null
	h.rain89.selected=null
	f.diet.tab=0
	f.craft.page=0
	f.yard.page=0
	f.due=0.
	show()
	move_to_front()
	refresh(f)

func close():
	hide()

func switch_branch(k):
	branch=k
	refresh(host.get_ref().rain89.net.food)

func select_cell(pos):
	choose(E.BRANCHES[branch][pos])

func choose(i):
	var f=host.get_ref().rain89.net.food
	E.select(f,i)
	refresh(f)

func toggle_admission():
	var f=host.get_ref().rain89.net.food
	f.state.academy.intake=not f.state.academy.intake
	f.trade.pending=true
	refresh(f)

func locate():
	var h=host.get_ref()
	var f=h.rain89.net.food
	for i in f.state.community.sites.size():
		if f.state.community.sites[i].kind==2:
			close()
			f.street.focus(h,i)
			return

func build(k):
	var h=host.get_ref()
	close()
	h.rain89.net.food.choose(h,k)

func refresh(f):
	if not visible: return
	var a=f.state.academy
	var city=f.state.community
	var levels=[0,0,0]
	var enrolled=0
	var seats=0
	var staff=0
	var universities=0
	var officers=0
	var empty=0
	for p in f.houses.values():
		for d in p.degree: levels[d]+=1
		if p.civic[2].route: enrolled+=1
	for j in city.sites.size():
		var b=city.sites[j]
		if b.worker<0: empty+=1
		if b.kind==3 and b.worker>=0: officers+=1
		if b.kind!=2: continue
		universities+=1
		if b.worker<0: continue
		seats+=f.Civic.capacity(city,j)
		staff+=1
	map_button.disabled=universities==0
	stats.text="Без диплома %d     ·     Среднее %d     ·     Высшее %d     ·     Профессора %d/%d     ·     Студенты %d/%d"%[levels[0],levels[1],levels[2],staff,universities,enrolled,seats]
	for k in 3:
		var count=E.BRANCHES[k].filter(func(n):return E.known(f,n)).size()
		tabs[k].text="%s    %d / 6"%[titles[k],count]
		tabs[k].modulate=Color(accents[k]) if k==branch else Color("adbdba")
		tabs[k].add_theme_stylebox_override("normal",skin("405750" if k==branch else "1c3737"))
	for pos in nodes.size():
		var i=E.BRANCHES[branch][pos]
		var item=E.TREE[i]
		var done=E.known(f,i)
		var locked=not E.available(f,i)
		var btn=nodes[pos]
		btn.disabled=locked
		btn.tooltip_text=E.NOTES[i]
		if item[3]>=0: btn.tooltip_text+="\nТребуется «"+E.TREE[item[3]][0]+"»."
		var line="Изучено" if done else "После «"+E.TREE[item[3]][0]+"»" if locked else "Исследуется" if i==a.active else "Выбрать"
		btn.text="%s\n%s\n%s   ·   %.1f / %d мес."%[item[0],item[1],line,a.progress[i]/15.,item[2]]
		btn.modulate=Color(accents[branch]) if done or i==a.active else Color.WHITE
		gauges[pos].get_theme_stylebox("fill").bg_color=Color(accents[branch])
		gauges[pos].value=100.*a.progress[i]/(item[2]*15.)
	status.text="Выберите тему. Наведите курсор на карточку, чтобы прочитать историческую справку."
	if a.active>=0: status.text="Исследование «%s»   ·   %.1f мес. до открытия"%[E.TREE[a.active][0],(E.TREE[a.active][2]-a.progress[a.active]/15.)/maxi(1,staff)/(1.25 if E.known(f,7) else 1.)]
	if staff==0: status.text="Исследования приостановлены. Нужны университет, дорога и профессор."
	var defense=roundi(E.patrol(f)*100.)
	brief.text="Предприятия и торговля · среднее образование за %d урока. Высшее — ещё %d занятия.\nУчителя, священники, профессора и офицеры · высшее. Вакансии в общине %d.\nВыпускники с начала игры · среднее %d, высшее %d. Офицеры %d · износ дорог снижен на %d%%."%[E.course(f,0),E.course(f,1),empty,a.graduates[0],a.graduates[1],officers,defense]
	intake.text=" Приём в вуз · "+("вкл " if a.intake else "выкл ")
	intake.tooltip_text="Когда приём закрыт, студенты завершают текущий визит. Зачтённые занятия сохраняются."
	post.disabled=not E.known(f,4)
	reset_size()
	position=(get_viewport_rect().size-size)*.5
