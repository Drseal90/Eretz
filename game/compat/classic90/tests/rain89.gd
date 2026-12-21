extends SceneTree
const R=preload("res://sim/rain89.gd")
var checks=0
var failures=0
func check(value,title):
	checks+=1
	if not value:
		push_error(title)
		failures+=1
func _initialize():
	var s=R.fresh()
	var town=R.fresh()
	for intensity in [0.,.2,.6,1.]:
		R.collect_home(s,intensity,15.)
		R.collect_public(town,intensity,15.)
		check(is_equal_approx(s.stock/R.CAP,town.stock/R.RESERVE),"same fill fraction")
	check(is_equal_approx(s.stock,16.848),"direct rain")
	var before=s.stock
	R.collect_home(s,0.,450.)
	check(s.stock==before,"dry weather")
	R.collect_home(s,1.,15.)
	check(s.stock==24. and is_equal_approx(s.stock+s.spill,s.precipitation),"overflow")
	var a=R.fresh()
	var b=R.fresh()
	for i in 360: R.collect_home(a,.6,1./24.)
	R.collect_home(b,.6,15.)
	check(is_equal_approx(a.stock,b.stock),"frame rate")
	var old={stock=2.,roof=3.,yard=4.,spill=0.}
	R.collect_home(old,0.,15.)
	check(old.stock==2. and old.precipitation==0.,"old save no runoff")
	var family=R.fresh(5.5)
	family.used=4.
	R.request(family,true)
	var shared=R.fresh(10.)
	check(family.stock==5.5 and family.trip.domestic and family.trip.cargo==0.,"leave with empty jug")
	R.deliver(family)
	check(family.has("trip") and family.own==0.,"no delivery before dip")
	check(R.scoop(family,shared)==4. and family.stock==1.5 and family.own==0.,"dip at home")
	family=bytes_to_var(var_to_bytes(family))
	check(R.scoop(family,shared)==0. and family.stock==1.5,"no double dip on reload")
	R.deliver(family)
	check(family.own==4. and not family.has("trip") and family.lack==0.,"bring water inside")
	family.used=4.
	R.request(family,true)
	check(family.trip.domestic and family.stock==1.5,"use remainder first")
	R.scoop(family,shared)
	R.deliver(family)
	check(family.stock==0. and family.lack==2.5 and shared.stock==10.,"partial domestic return")
	s=family
	R.request(s,true)
	check(not s.trip.domestic and s.trip.cargo==0. and s.own==1.5,"leave for square")
	var walking=bytes_to_var(var_to_bytes(s))
	R.scoop(walking,shared)
	check(walking.trip.cargo==2.5 and shared.stock==7.5 and walking.fetched==0.,"draw only shortfall")
	var saved=bytes_to_var(var_to_bytes([walking,shared]))
	s=saved[0]
	shared=saved[1]
	check(R.scoop(s,shared)==0. and shared.stock==7.5,"no double charge on reload")
	R.deliver(s)
	check(s.fetched==2.5 and s.lack==0. and not s.has("trip") and shared.stock==7.5,"delivery")
	R.depart(s,false)
	check(not s.has("trip") and s.lack==4. and shared.stock==7.5,"no route")
	var second=R.fresh()
	R.depart(s,true)
	R.depart(second,true)
	check(shared.stock==7.5,"unreserved")
	R.scoop(second,shared)
	R.scoop(s,shared)
	check(second.trip.cargo==4. and s.trip.cargo==3.5 and shared.stock==0.,"first arrival")
	R.deliver(second)
	R.deliver(s)
	check(s.lack==.5 and second.lack==0.,"partial")
	R.depart(s,true)
	R.scoop(s,shared)
	R.deliver(s)
	check(s.fetched==0. and s.lack==4.,"dry tank")
	for rank in range(1,8):
		check(R.eligible(rank)==(rank in [4,5,6,7]),"rank "+str(rank))
	R.collect_public(shared,0.,15.)
	check(shared.stock==0.,"no automatic refill")
	R.collect_public(shared,.5,15.)
	check(is_equal_approx(shared.stock,23.4),"rain enters public tank")
	R.collect_public(shared,1.,150.)
	check(shared.stock==120. and shared.spill>0.,"shared")
	var phases={}
	for c in [Vector2i(18,18),Vector2i(10,28),Vector2i(9,24)]:
		var household=R.fresh()
		for tick in 600:
			if R.demand(household,c,.025):
				phases[tick]=c
				break
	check(phases.size()==3,"different departure times")
	var need=R.fresh(1.)
	need.used=4.
	need.per_day=4.
	R.request(need,false)
	check(need.trip.domestic and need.stock==1.,"home without public access")
	R.scoop(need,shared)
	R.deliver(need)
	check(need.lack==3. and not need.has("trip"),"keep need when tank dry")
	check(not R.demand(need,Vector2i.ZERO,.1),"no immediate retry")
	check(R.demand(need,Vector2i.ZERO,1.5),"retry once eligible")
	R.request(need,true)
	check(not R.demand(need,Vector2i.ZERO,15.),"avoid duplicate during queue")
	R.scoop(need,R.fresh(2.))
	R.deliver(need)
	check(need.fetched==2. and need.lack==1. and need.own==1.,"shortage after partial return")
	R.request(need,true)
	R.scoop(need,R.fresh(5.))
	R.deliver(need)
	check(need.fetched==3. and need.lack==0. and need.own==1.,"finish previous request")
	for amount in [0.,1.,29.9,30.,59.9,60.,89.9,90.,120.]:
		var level=R.tread(amount)
		var expected=-1 if amount==0 else (0 if amount>=90 else (1 if amount>=60 else (2 if amount>=30 else 3)))
		check(level==expected,"step "+str(amount))
		if level>=0:
			var reach=R.step_y(level)-R.water_y(amount)
			check(reach>0. and reach<.16,"safe reach "+str(amount))
	print("RAIN89 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
