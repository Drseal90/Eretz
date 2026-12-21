extends "res://view/range76.gd"
const Royal=preload("res://view/royal77.gd")
func palace():
	super.palace()
	for p in Royal.parts(plan):
		var tone=[STONE,"fff0cd",WOOD,DARK,MADDER,LINEN,LIGHT][p[6]]
		mass(p[0],p[1],p[2],p[3],p[4],p[5],tone)
	relief(Royal.HEIGHT[plan],"ffeac1",.42)
