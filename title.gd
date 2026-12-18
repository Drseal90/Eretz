extends Control

func _ready():
	var photo=TextureRect.new()
	photo.texture=ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://coast.png")))
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(photo)
	photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade=TextureRect.new()
	var gradient=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color("091e24ed"),Color("091e2400")])
	gradient.fill_to=Vector2(.78,0)
	shade.texture=gradient
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=VBoxContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	panel.anchor_left=.08
	panel.anchor_right=.08
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	panel.add_theme_constant_override("separation",16)
	for line in [["E R E T Z     /     43",21,"edd09a"],["Знакомство",62,"fff6e2"],["Расчистка · Ресурсы · Дороги",23,"e4eee5"]]:
		var label=Label.new()
		label.text=line[0]
		label.add_theme_font_size_override("font_size",line[1])
		label.add_theme_color_override("font_color",Color(line[2]))
		panel.add_child(label)
	panel.add_spacer(false).custom_minimum_size.y=20
	var start=Button.new()
	start.name="Play"
	start.text="Play"
	start.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	start.custom_minimum_size=Vector2(213,62)
	start.add_theme_font_size_override("font_size",26)
	for state in ["normal","hover","pressed","focus"]:
		var skin=StyleBoxFlat.new()
		skin.set_corner_radius_all(7)
		skin.bg_color=Color("f1ce8a") if state=="normal" else Color("ffdfaa")
		if state=="focus": skin.draw_center=false
		start.add_theme_stylebox_override(state,skin)
		start.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("132e32"))
	panel.add_child(start)
	start.grab_focus()
	start.pressed.connect(launch.bind(start))

func launch(button:Button):
	button.disabled=true
	button.text="Загрузка…"
	await RenderingServer.frame_post_draw
	get_tree().change_scene_to_file("res://main.tscn")

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"): get_tree().quit()


