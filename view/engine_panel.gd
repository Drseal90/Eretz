extends PanelContainer
var file_path="user://nature-engines.cfg"
const LABELS=["Горы","Растения","Животные"]
const NAMES={"mixed":"Два хребта","limestone":"Известняк","red":"Красные горы","sandstone":"Песчаник","weathered":"Выветривание","coast":"Побережье","spring":"Цветение","dry":"Засуха","natural":"Обычный ритм","forage":"Кормление","active":"Активность"}
var game
var rows=[]
var note=Label.new()
var status=Label.new()
var pulse=0.

func button(row:Control,title:String,wide:int,handler:Callable)->Button:
	var b=Button.new()
	b.text=title
	b.focus_mode=Control.FOCUS_NONE
	b.custom_minimum_size=Vector2(wide,33)
	b.add_theme_font_size_override("font_size",15)
	b.pressed.connect(handler)
	row.add_child(b)
	return b

func setup(owner_game):
	game=owner_game
	position=Vector2(22,22)
	var bg=StyleBoxFlat.new()
	bg.bg_color=Color("112c2cf2")
	bg.set_corner_radius_all(12)
	bg.set_content_margin_all(16)
	add_theme_stylebox_override("panel",bg)
	var v=VBoxContainer.new()
	add_child(v)
	v.add_theme_constant_override("separation",9)
	var header=HBoxContainer.new()
	v.add_child(header)
	var title=Label.new()
	title.text="ERETZ    /    Движки природы"
	title.add_theme_color_override("font_color",Color("f4cf93"))
	title.add_theme_font_size_override("font_size",20)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	button(header,"Скрыть  F1",95,hide)
	for i in 3:
		var row=HBoxContainer.new()
		v.add_child(row)
		var buttons=[]
		for j in 4:
			buttons.append(button(row,"",[125,158,106,99][j],change.bind(i,["off","preset","quality","debug"][j])))
		rows.append(buttons)
	var footer=HBoxContainer.new()
	v.add_child(footer)
	button(footer,"Сохранить",114,save_profile)
	button(footer,"Загрузить",110,load_profile)
	button(footer,"Пауза  /  ход",130,game.pause_nature)
	button(footer,"К животным  0",134,game.animal_camera)
	v.add_child(status)
	v.add_child(note)
	status.add_theme_font_size_override("font_size",14)
	note.add_theme_font_size_override("font_size",14)
	note.add_theme_color_override("font_color",Color("edca96"))
	note.text="Слой   ·   Профиль   ·   Качество   ·   Диагностика"
	refresh()

func _process(delta):
	if not is_visible_in_tree(): return
	pulse+=delta
	if pulse>.25:
		pulse=0.
		refresh()

func refresh():
	var land=game.world3d
	for i in 3:
		var e=land.engines()[i]
		rows[i][0].text=("●  " if e.enabled and land.nature_mode else "○  ")+LABELS[i]
		rows[i][1].text=NAMES[e.preset]+"  F"+str(i+2)
		rows[i][2].text=["Низкое","Среднее","Высокое"][e.quality]
		rows[i][3].text="Цвета" if e.debug else "Анализ"
	var activity={"shelter":"укрытие","flap":"взмахи","glide":"планирование"}
	status.text="Влажность скал %d%%    ·    Цветение %d    ·    %s" % [roundi(land.relief.strata.wetness*100),land._blooms.size(),("Пауза" if land.nature_paused else (activity[land.motion.phase_label] if land.wildlife else "Животные выкл."))]

func change(i:int,action:String):
	game.world3d.configure_engine(i,action)
	note.text=["Склоны от пологих до отвесных","Кроны и трава","Птицы, насекомые и наземные животные"][i] if game.world3d.engines()[i].debug else "Слой   ·   Профиль   ·   Качество   ·   Диагностика"
	game._view_refresh()

func save_profile():
	var cfg=ConfigFile.new()
	cfg.set_value("nature","v1",game.world3d.settings())
	note.text="Профили сохранены" if cfg.save(file_path)==OK else "Ошибка записи"

func load_profile():
	var cfg=ConfigFile.new()
	if cfg.load(file_path)==OK and game.world3d.restore_engines(cfg.get_value("nature","v1",[])):
		note.text="Профили загружены"
		game._view_refresh()
	else: note.text="Нет сохранённых настроек или файл повреждён"

