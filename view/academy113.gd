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
var tier=2
var title=Label.new()
var build_btn
var branches=E.ADVANCED
var titles=[]
var campus=OptionButton.new()
var site=-1
var accents=["84ddbe","f1c57c","eda290","91ccf5","c6dd89"]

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
	title.text="Университет   /   Древо технологий"
	title.add_theme_font_size_override("font_size",24)
	title.modulate=Color("ffe6ad")
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(campus)
	campus.item_selected.connect(func(n):
		site=campus.get_item_id(n)
		refresh(host.get_ref().rain89.net.food))
	map_button=h.button(head," На карте ",locate)
	h.button(head," Закрыть ",close)
	layout.add_child(stats)
	stats.modulate=Color("ddeddf")
	var menu=HBoxContainer.new()
	layout.add_child(menu)
	for k in 4:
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
			var cell=VBoxContainer.new()
			col.add_child(cell)
			var btn=h.button(cell,"",select_cell.bind(i))
			btn.custom_minimum_size=Vector2(312,108)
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
	build_btn=h.button(controls,"",func():build("school" if tier==0 else "college"))
	post=h.button(controls," Пост стражи · 270 ₪ ",build.bind("guard"))
	post.tooltip_text="Военное дело · один офицер с высшим образованием"
	hide()

func open(index=-1):
	site=index
	branch=0
	var h=host.get_ref()
	var f=h.rain89.net.food
	tier=0 if index>=0 and f.state.community.sites[index].kind==0 else 2
	branches=E.BASIC if tier==0 else E.ADVANCED
	titles=["Грамота и хозяйство","Обмен и защита"] if tier==0 else ["Наука и производство","Торговля и мастерские","Земледелие и лов","Оборона и море"]
	title.text="Школа   /   I ступень" if tier==0 else "Университет   /   II ступень"
	build_btn.text=" Построить школу · 240 ₪ " if tier==0 else " Построить университет · 480 ₪ "
	intake.visible=tier==2
	post.visible=tier==2
	for j in tabs.size(): tabs[j].visible=j<titles.size()
	h.choose(0)
	f.community.close()
	f.label.hide()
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
	host.get_ref().rain89.net.food.label.show()

func switch_branch(k):
	branch=k
	refresh(host.get_ref().rain89.net.food)

func select_cell(pos):
	choose(branches[branch][pos])

func choose(i):
	var f=host.get_ref().rain89.net.food
	if site>=0: E.select(f,i,site)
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
		if i==site and f.state.community.sites[i].kind==tier:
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

	var options=[]
	for j in city.sites.size():
		if city.sites[j].kind==tier: options.append(j)
	map_button.disabled=options.is_empty()
	if site not in options: site=options[0] if options else -1
	var signature=options.map(func(j):return str(city.sites[j].center)+str(city.sites[j].worker<0))
	if not campus.get_popup().visible and (campus.get_meta("list127",[])!=signature or campus.get_selected_id()!=site):
		campus.set_meta("list127",signature)
		campus.clear()
		for j in options:
			var b=city.sites[j]
			campus.add_item(("Школа %s%s" if tier==0 else "Вуз %s%s")%[b.center," · вакансия" if b.worker<0 else ""],j)
		if site>=0: campus.select(options.find(site))
	var active=city.sites[site].get("topic127",-1) if site>=0 else -1
	var team=city.sites.filter(func(b):return b.kind==tier and b.worker>=0 and b.get("topic127",-1)==active).size()
	stats.text="Без диплома %d     ·     Среднее %d     ·     Высшее %d     ·     Профессора %d/%d     ·     Студенты %d/%d"%[levels[0],levels[1],levels[2],staff,universities,enrolled,seats]
	for k in titles.size():
		var count=branches[k].filter(func(n):return E.known(f,n)).size()
		tabs[k].text="%s    %d / 6"%[titles[k],count]
		tabs[k].modulate=Color(accents[k]) if k==branch else Color("adbdba")
		tabs[k].add_theme_stylebox_override("normal",skin("405750" if k==branch else "1c3737"))
	for pos in nodes.size():
		var i=branches[branch][pos]
		var item=E.TREE[i]
		var done=E.known(f,i)
		var locked=not E.available(f,i)
		var btn=nodes[pos]
		btn.disabled=locked or site<0
		btn.tooltip_text=E.NOTES[i] if i<E.NOTES.size() else item[1]+" · действует во всём городе"
		if item[3]>=0: btn.tooltip_text+="\nТребуется «"+E.TREE[item[3]][0]+"»."
		var line="Изучено" if done else "После «"+E.TREE[item[3]][0]+"»" if locked else "Исследуется" if i==active else "Выбрать"
		if locked and not done and E.school_topic(item[3]): line="Школа · "+E.TREE[item[3]][0]
		btn.text="%s\n%s\n%s\n%.1f / %d мес."%[item[0],item[1],line,a.progress[i]/15.,item[2]]
		btn.modulate=Color(accents[branch]) if done or i==active else Color.WHITE
		gauges[pos].get_theme_stylebox("fill").bg_color=Color(accents[branch])
		gauges[pos].value=100.*a.progress[i]/(item[2]*15.)
	status.text="Выберите тему для этого вуза. Другой вуз может помочь или исследовать свою тему."
	if tier==0: status.text="Выберите тему для школы. Завершённые открытия доступны всем университетам."
	if active>=0: status.text="Исследование «%s»   ·   %.1f мес. до открытия"%[E.TREE[active][0],(E.TREE[active][2]-a.progress[active]/15.)/maxi(1,team)/(1.25 if E.known(f,7) else 1.)]
	if active>=0 and team==0: status.text="Исследование приостановлено. Нужен профессор."
	if tier==0 and (site<0 or city.sites[site].worker<0): status.text="Нужны учитель и дорога к школе."
	if tier==2 and staff==0: status.text="Исследования приостановлены. Нужны университет, дорога и профессор."
	var defense=roundi(E.patrol(f)*100.)
	brief.text="Предприятия и торговля · среднее образование за %d урока. Высшее — ещё %d занятия.\nУчителя, священники, профессора и офицеры · высшее. Вакансии в общине %d.\nВыпускники с начала игры · среднее %d, высшее %d. Офицеры %d · износ дорог снижен на %d%%."%[E.course(f,0),E.course(f,1),empty,a.graduates[0],a.graduates[1],officers,defense]
	if tier==0:
		var teachers=options.filter(func(j):return city.sites[j].worker>=0).size()
		stats.text="Учителя %d/%d    ·    Без диплома %d    ·    Среднее образование %d    ·    Высшее %d"%[teachers,options.size(),levels[0],levels[1],levels[2]]
		brief.text="Школы продолжают вести уроки во время исследований.\nДля второй ступени выберите университет на карте или нажмите Shift+8."
	intake.text=" Приём в вуз · "+("вкл " if a.intake else "выкл ")
	intake.tooltip_text="Когда приём закрыт, студенты завершают текущий визит. Зачтённые занятия сохраняются."
	post.disabled=not E.known(f,4)
	reset_size()
	position=(get_viewport_rect().size-size)*.5
