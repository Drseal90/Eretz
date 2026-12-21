extends Control
# Separate world, no duplicate scene logic. Only redraw on a change in the view.
var window:SubViewport
var camera:Camera3D
var model:Node3D
var picked=0
var tile:TextureRect
var anchor=Vector2.ZERO
var radius=10.
var last_basis=Basis.IDENTITY
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window=SubViewport.new()
	window.size=Vector2i(384,384)
	window.own_world_3d=true
	window.transparent_bg=true
	window.msaa_3d=Viewport.MSAA_4X
	window.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(window)
	camera=Camera3D.new()
	window.add_child(camera)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffeed7")
	env.ambient_light_energy=.57
	camera.environment=env
	var sun=DirectionalLight3D.new()
	window.add_child(sun)
	sun.rotation_degrees=Vector3(-54,-31,0)
	sun.light_energy=.84
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=16.
	model=Node3D.new()
	window.add_child(model)
	tile=TextureRect.new()
	tile.mouse_filter=MOUSE_FILTER_IGNORE
	tile.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tile.texture=window.get_texture()
	add_child(tile)
func focus(t,cam,pos):
	var best=1.0
	var target=null
	var unit=t.host.get_ref().get_viewport().get_visible_rect().size.y/maxf(.1,cam.size if cam.projection==Camera3D.PROJECTION_ORTHOGONAL else t.host.get_ref().land.orbit.span())
	for c in t.nodes:
		var l=t.plots[c]
		if l>3: continue
		var n=t.nodes[c]
		if n.lod<2 or cam.is_position_behind(n.global_position): continue
		var pt=cam.unproject_position(n.global_position+Vector3.UP*[0.,.38,.46,.56][l])
		var r=maxf(6.,unit*t.size(l)*.55)
		var dist=pt.distance_to(pos)/r
		if dist<best:
			best=dist
			anchor=pt
			radius=r
			target=n
	if not target:
		hide()
		return
	var source=target.get_instance_id()
	var b=cam.global_transform.basis.orthonormalized()
	if not visible or picked!=source or not last_basis.is_equal_approx(b) or model.basis!=target.global_transform.basis:
		last_basis=b
		if picked!=source:
			picked=source
			for piece in model.get_children(): piece.free()
			for original in target.original:
				if str(original.name)=="Interior": continue
				var piece=MeshInstance3D.new()
				piece.mesh=original.mesh
				piece.material_override=original.material_override
				piece.transform=original.transform
				model.add_child(piece)
		model.transform=target.global_transform
		camera.set_orthogonal(target.side*1.53,.05,30.)
		camera.transform=Transform3D(b,model.position+b.z*8.+Vector3.UP*(.49 if target.rank==3 else .413))
		window.render_target_update_mode=SubViewport.UPDATE_ONCE
	var s=get_viewport_rect().size
	var w=minf(204.,minf(s.x,s.y)*.32)
	tile.size=Vector2.ONE*w
	tile.position=Vector2(anchor.x+radius+16. if anchor.x+radius+w+28.<s.x else anchor.x-radius-w-16.,clampf(anchor.y-w*.5,10.,s.y-w-10.))
	show()
	queue_redraw()
func _draw():
	var frame=StyleBoxFlat.new()
	frame.bg_color=Color("39291eea")
	frame.border_color=Color("dfbb7c")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(14)
	draw_style_box(frame,tile.get_rect())
	for i in 4:
		draw_arc(anchor,radius,i*PI*.5+.38,i*PI*.5+1.19,12,Color("452c1e"),3.,true)
		draw_arc(anchor,radius,i*PI*.5+.38,i*PI*.5+1.19,12,Color("ffe7a8"),1.5,true)
