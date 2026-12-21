extends "res://view/range74.gd"
const Plan75=preload("res://view/plan75.gd")
func span68(x,z,w,d,base_y,h,col,band=false):
	if home.rank==5 and plan==6 and h>2.63:
		# Two pale linen shelters with a slot of sky between them.
		super.span68(x,z,.771,d,base_y,h,LINEN,false)
		return
	super.span68(x,z,w,d,base_y,h,col,band)
	if home.rank==5 and plan==9 and h>2.7:
		for sign_x in [-1,1]:
			mass(sign_x*.954,z,.597,d,h+.039,h+.074,LINEN,LINEN)
func relief(factor,tint,strength):
	if home.rank==4:
		if plan==6:
			# Low coping around the sunken storage terrace.
			mass(.357,-1.221,1.004,.168,1.457,1.612,CLAY,TAN)
			mass(.788,-.739,.145,.972,1.457,1.61,CLAY,TAN)
			for i in vertices.size():
				if vertices[i].x<-.235 and vertices[i].y>1.883 and normals[i].y>.8:
					colors[i]=Color("913c24")
		var strip=Plan75.parapet(plan)
		mass(strip[0],-1.232,.856,.18,strip[1]-.1,strip[1]+.351,CLAY,EARTH)
		mass(strip[0],-1.232,.907,.196,strip[1]+.344,strip[1]+.412,TAN,EARTH)
		for i in vertices.size():
			var v=vertices[i]
			v.x*=Plan75.WIDTH
			v.z=v.z*Plan75.DEPTH+Plan75.OFFSET
			vertices[i]=v
			normals[i]=(normals[i]/Vector3(Plan75.WIDTH,1.,Plan75.DEPTH)).normalized()
	if home.rank==5:
		var a=home.COURT[plan] if plan else [4,.008,2,2,2.03]
		for p in Plan75.returns(plan,a[1],a[4]):
			var mat=[CHALK,WOOD,STONE,LINEN][p[6]]
			mass(p[0],p[1],p[2],p[3],p[4],p[5],mat,LINEN if p[6]==2 else mat)
		# Deep central lane, stopping at the threshold.
		mass(0,(a[1]+1.2)*.5,1.256,1.2-a[1],.036,.041,"945433","935735")
		for i in vertices.size():
			var v=vertices[i]
			v.z=v.z*Plan75.GALLERY_DEPTH+Plan75.GALLERY_OFFSET
			vertices[i]=v
			normals[i]=(normals[i]/Vector3(1.,1.,Plan75.GALLERY_DEPTH)).normalized()
	super.relief(factor,tint,strength)
