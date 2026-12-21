extends RefCounted
# Building coordinates before the common vertical scale. Last field is a finish.
enum {STONE, LIME, WOOD, DARK, TOP, CLAY}
static func details(plan,a):
	var parts=[]
	var edge=-1.785+a[0]
	var high=a[2]
	var low=[.79,.83,1.944,.84,.84,1.445][plan]
	# Projecting stone courses at the rear, with two independent eaves.
	for bay in 2:
		var start=-1.785 if bay==0 else edge
		var span=a[0] if bay==0 else 1.77-edge
		var x=start+span*.5
		var h=high if bay==0 else low
		parts.append([x,-1.803,span-.018,.137,.053,.245,STONE])
		parts.append([x,-1.806,span-.017,.151,h-.147,h-.054,WOOD])
		parts.append([x,-1.813,span-.014,.168,h-.054,h+.058,TOP])
		var count=3 if span>1.87 else 2
		for i in count:
			var u=x+((i+.5)/count-.5)*(span-.114)
			var width=minf(.313,(span-.19)/count*.61)
			var drop=.408 if h>1. else .366
			parts.append([u,-1.791,width,.086,h-drop-.087,h-drop+.092,DARK])
			parts.append([u,-1.838,width+.088,.101,h-drop-.136,h-drop-.079,STONE])
		for side in [-1,1]:
			parts.append([x+side*(span*.5-.061),-1.826,.143,.202,.025,h+.09,LIME])
		if h>1.3:
			parts.append([x,-1.815,span-.018,.172,.733,.854,CLAY])
	# A raised windbreak returning along the tall wing only.
	var length=[1.564,.982,.895,.914,1.664,1.131][plan]
	var rise=[.425,.447,.526,.578,.523,.488][plan]
	var z=-1.756+length*.5
	parts.append([-1.779,z,.18,length,high-.166,high+rise,LIME])
	parts.append([-1.779,z,.219,length+.036,high+rise-.045,high+rise+.052,TOP])
	parts.append([-1.454,-1.816,.787,.168,high+.023,high+rise,STONE])
	parts.append([-1.454,-1.816,.825,.189,high+rise-.041,high+rise+.054,TOP])
	# Frame the domestic gate with a sheltered timber lintel.
	for s in [-1,1]:
		parts.append([s*.446,1.707,.239,.316,.036,1.073,STONE])
		parts.append([s*.446,1.707,.298,.353,.996,1.112,TOP])
	parts.append([0,1.712,1.241,.393,1.062,1.169,WOOD])
	parts.append([0,1.712,1.307,.438,1.157,1.241,TOP])
	return parts
