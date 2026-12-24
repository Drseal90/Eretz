extends RefCounted
# Координаты выхода породы на карте more_stend. Двор ставится у подошвы.
const VEINS={
	"gold":[[31,6],[5,3],[48,17]],
	"silver":[[26,7],[41,7],[55,12]],
	"ashlar":[[5,4],[35,10],[59,9]],
	"basalt":[[45,16],[27,8],[4,2]],
	"forge":[[35,11],[30,5],[49,19]],
	"gypsum":[[34,5],[6,2],[54,13]],
	"ochre":[[40,13],[47,15],[25,2]],
	"pit":[[4,5],[36,9],[50,18]]
}
const BANK=["claybank","sand","salt"]
static func reason(h,start,k):
	if k=="iron125": k="forge"
	if k in BANK:
		for y in range(-3,5):
			for x in range(-3,5):
				var p=start+Vector2i(x,y)
				if not h.w.in_bounds(p): continue
				var terrain=h.w.terrain_at(p)
				if terrain==h.homes.T.SEA or (k!="salt" and terrain in [h.homes.T.WATER,h.homes.T.SPRING]): return ""
		return "Солеварне нужен морской берег" if k=="salt" else "Нужен берег в пределах 3 клеток"
	if k in VEINS:
		for a in VEINS[k]:
			var p=Vector2i(a[0],a[1])
			if not h.w.in_bounds(p) or h.ground(h.w.index_of(p)).y<=.26: continue
			if (Vector2(start)+Vector2(.5,.5)).distance_to(Vector2(p))<=3.35: return ""
		return "Нужен склон с этой породой · ищите золотые метки"
	return ""

static func draw(h,k):
	if k=="iron125": k="forge"
	if k not in VEINS: return
	for a in VEINS[k]:
		var p=Vector2i(a[0],a[1])
		if not h.w.in_bounds(p): continue
		var pos=h.ground(h.w.index_of(p))
		if pos.y<=.26 or h.land.camera.is_position_behind(pos): continue
		var screen=h.land.camera.unproject_position(pos)
		h.overlay.draw_circle(screen,10,Color("472c22"))
		h.overlay.draw_circle(screen,7,Color("ffce49"))
		h.overlay.draw_circle(screen,3,Color("fffad9"))
