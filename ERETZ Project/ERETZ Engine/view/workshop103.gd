extends "res://view/stage99.gd"
func bench(v,w,d):
	for i in 5: box(v.x,v.y-.017,v.z+(i-2)*d/5.,w,.034,d/5.-.003,W)
	for s in [-1,1]:
		for j in [-1,1]: box(v.x+s*w*.409,.093,v.z+j*d*.367,.045,.186,.043,D)

func pose_worker(p,base,target,walk,phase_angle,span,lean):
	p.position=base
	var v=target-base
	p.rotation.y=atan2(v.x,v.z)
	p.pose(phase_angle,walk,-1.,0.,0.)
	p.body.rotation.x=lean
	var hold=p.to_local(to_global(target))
	for i in 2:
		var s=2*i-1
		var hand=hold+Vector3(s*span,0,0)
		var shoulder=p.body.transform*Vector3(.077*s,.116,0)
		var elbow=(shoulder+hand)*.5+Vector3(.046*s,-.055,-.025)
		p.span(p.arms[i][0],shoulder,elbow)
		p.span(p.arms[i][1],elbow,hand)
		p.get_child(p.get_child_count()-2+i).position=hand

func carry(a,b,u):
	var v=smoothstep(.13,.87,u)
	return a.lerp(b,v)+Vector3.UP*(.115*sin(PI*u))

