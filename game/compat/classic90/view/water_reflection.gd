extends SubViewport
# One mirrored view shared by all connected and enclosed water at sea level.
# Layer 2 contains the water pass itself, underwater fish and camera overlays.
var eye=Camera3D.new()
func _ready():
	name="WaterReflection"
	transparent_bg=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	positional_shadow_atlas_size=0
	eye.cull_mask=1
	add_child(eye)
	eye.current=true
func sync(source:Camera3D,height:float,quality:int):
	var screen=source.get_viewport().get_visible_rect().size
	var scale=minf([.28,.42,.58][quality],1152./maxf(screen.x,1.))
	var wanted=Vector2i((screen*scale).round()).max(Vector2i(16,16))
	if size!=wanted: size=wanted
	eye.projection=source.projection
	eye.keep_aspect=source.keep_aspect
	eye.fov=source.fov
	eye.size=source.size
	eye.near=source.near
	eye.far=source.far
	var view=source.global_transform
	var flip=Vector3(1,-1,1)
	view.origin.y=2.*height-view.origin.y
	view.basis=Basis(view.basis.x*flip,-view.basis.y*flip,view.basis.z*flip)
	eye.global_transform=view
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
