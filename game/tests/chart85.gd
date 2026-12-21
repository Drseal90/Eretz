extends SceneTree
func _init():
	var w=preload("res://tools/sea_stand.gd").make(true,true)
	var f=preload("res://view/sea.gd").field(w,true,true)
	for z in range(12,33):
		var line=""
		for x in range(87,96):
			var i=w.index_of(Vector2i(x,z))
			line+=str(mini(9,int(f.shore[i]))) if w.terrain[i]==10 else ("#" if w.terrain[i]==3 else ".")
		print(z," ",line)
	quit()


