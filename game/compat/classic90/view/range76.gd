extends "res://view/range75.gd"
const Manor=preload("res://view/estate76.gd")
func relief(factor,tint,strength):
	if home.rank==6:
		var a=home.ESTATE[plan] if plan else [1.206,2.194,1.558,0,1]
		for p in Manor.details(plan,a):
			var finish=[STONE,CHALK,WOOD,DARK,LINEN,TAN][p[6]]
			mass(p[0],p[1],p[2],p[3],p[4],p[5],finish)
		# Vine walk returns towards the entry without crossing the gate.
		cover(1.278,1.391,1.237,.783,.04,1.266,VINE)
		cover(1.47,.399,.853,1.311,.036,1.265,VINE)
	super.relief(factor,tint,strength)
