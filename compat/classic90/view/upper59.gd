extends "res://view/small59.gd"
# Upper storey width, depth, lateral offset, stair, balcony, height, rooftop.
const UPPER=[[],[1.061,1.759,-.722,0,0,1.759,1],[2.024,.866,-.229,2,1,1.582,0],
 [1.043,1.742,.176,0,1,1.788,0],[1.967,1.118,-.269,1,0,1.672,2],
 [1.296,1.286,-.606,0,2,1.587,1],[2.038,1.595,-.224,2,0,1.738,0],
 [1.812,1.508,-.327,0,1,1.564,2],[1.188,.946,.081,1,0,1.693,1],
 [1.945,1.196,-.213,0,3,1.609,0]]
func stair_house():
	if plan==0:
		super.stair_house()
		return
	var a=UPPER[plan]
	var w=a[0]
	var d=a[1]
	var x=a[2]
	var high=a[5]
	var front=d-1.277
	var z=-1.277+d*.5
	var deck=.833
	var end=.726 if plan!=8 else .55
	var width=2.086
	chamber(-.24,(end-1.295)*.5,width,1.295+end,.065,deck-.065,NATIVE,.201,0,false,.352)
	facade(-.24,deck-.058,end+.026,width,WOOD)
	framed_opening(-.732,.509,end+.01,.302,.199)
	if plan in [1,3,6,9]: framed_opening(.469,.529,end+.01,.211,.179)
	box(-.24,deck-.01,(end-1.294)*.5,width+.067,.075,end+1.317,ROOF)
	# The upper landing joins a covered or open balcony to the stair.
	box(1.043,deck-.025,-.18,.496,.074,.444,WOOD)
	for s in [-1,1]: post(1.188,-.18+s*.151,.0,deck-.041,WOOD,.054)
	step_flight(1.046,.035,deck,a[3])
	if plan==6:
		for s in [-1,1]:
			var drop=.247 if s>0 else 0.
			var depth=d-.417 if s>0 else d
			var center=-1.277+depth*.5
			chamber(x+.524*s,center,.976,depth,deck,high-deck-drop,LIME if s<0 else BRICK,.048*s,0,false)
			roof(x+.524*s,center,.975,depth,high-drop,EARTH,.071 if s>0 else .128)
	else:
		chamber(x,z,w,d,deck,high-deck,LIME if plan in [2,8] else EARTH,.173,0,false,.263)
		framed_opening(x-.238,deck+.441,front+.016,.235,.204)
		roof(x,z,w,d,high,EARTH,.073+plan%3*.036)
	# Access along the outer edge of the upper floor.
	var aisle_depth=maxf(.08,front+.36)
	box(.824,deck-.008,front-aisle_depth*.5,.092,.07,aisle_depth,WOOD)
	for j in range(1,4): box(-1.012,.138+j*.133,end+.035,.067,.074,.043,BRICK)
	var balcony=end+.012
	if a[4]>=1:
		balcony+=.184
		box(-.226,deck+.002,end+.079,2.136,.066,.247,WOOD)
		for xpos in [-1.168,-.598,.352,.719]:
			rod(Vector3(xpos,.57,end),Vector3(xpos,.793,balcony),.057,WOOD)
	rail(-.26,deck+.016,balcony,1.972)
	if a[4]==2:
		for j in 5:
			box(-1.284,deck+.159,balcony-j*.169,.038,.259,.031,WOOD)
		box(-1.284,deck+.296,balcony-.336,.061,.05,.712,WOOD)
	if a[4]==3:
		shade62(-.217,(balcony+front)*.5,2.096,balcony-front+.095,deck+.021,.719,RED)
	elif plan in [2,4,6,7]:
		drape(-.588,deck+.148,balcony+.056,.562,.394,RED if plan!=4 else REED)
	if plan==3:
		var edge=x-w*.5+.103
		for t in [edge,edge+.513]: post(t,balcony,deck,high-.084,WOOD,.032)
		reed_top(edge+.259,(balcony+front)*.5,.672,balcony-front+.04,high-.085,true)
	if plan==8: drape(.311,deck+.133,balcony+.036,.446,.351,WOOL)
	if plan in [1,2,3,5,6,9]: goods59(x-.207,z,high+.057,plan)
	if a[6]==1:
		ladder(x-.367,front+.041,high-deck,false,deck+.022)
		wrapped_mat(x+.187,high+.057,z-.163,.308)
	if a[3]!=1:
		if plan==3 and "--quarter" in OS.get_cmdline_user_args() and not "--town-only" in OS.get_cmdline_user_args():
			kiln(-.851,1.078)
			woodpile(-1.264,1.011)
		else:
			kiln(.461,1.082)
			woodpile(-1.197,1.009)
	else:
		kiln(-.859,1.019)
		workshop=Vector2(.461,1.344)
	if workshop==Vector2.ZERO: workshop=Vector2(-.69,1.347)
	path59(1.35,end,.403)
	var bx=-.424
	if plan==1 and "--quarter" in OS.get_cmdline_user_args() and not "--town-only" in OS.get_cmdline_user_args(): bx=.187
	basket(bx,1.012,ground(bx,1.012),.828)
	pot(.273,.012,.867,.684)
# Columns, end of gallery, left aisle, access, crown, gallery return, outer gate
const COURT=[[],[3,.223,1,0,1.968,0,0],[4,-.084,2,1,2.127,0,1],
 [5,-.174,0,2,1.953,0,0],[3,.153,3,0,2.069,0,1],
 [4,-.092,1,1,2.077,1,0],[5,.161,2,0,2.233,0,1],
 [4,-.147,2,2,2.041,1,0],[3,.217,1,1,2.131,0,1],
 [5,.108,0,0,2.087,0,0]]
func pillared_house():
	if plan==0:
		super.pillared_house()
		return
	var a=COURT[plan]
	var height=a[4]
	var z=a[1]
	var count=a[0]
	var deck=.961
	var width=2.659
	var front=-.536
	var stonework=plan in [2,6,8]
	chamber(0,-.934,width,.796,.066,deck-.066,NATIVE,-.058,0,false,.319)
	chamber(0,-.934,width,.796,deck,height-deck,LIME,.097,0,false,.302)
	for s in [-1,1]: framed_opening(s*.722,1.457,front+.016,.327,.244)
	box(0,deck-.039,(z+front)*.5,width,.081,z-front+.171,ROOF)
	facade(0,deck-.059,z+.055,width,WOOD)
	# Double loggia with the centre free at ground level.
	for j in count:
		var x=2.456*(float(j)/(count-1)-.5)
		if absf(x)>.25: post(x,z,.018,deck-.073,NATIVE,.081)
		post(x,z,deck,height-.081,WOOD,.054)
		for s in [-1,1]:
			if absf(x+.151*s)<1.28:
				rod(Vector3(x,height-.344,z),Vector3(x+s*.195,height-.101,z),.051,WOOD)
	box(0,height-.091,z,width,.091,.126,WOOD)
	for s in [-1,1]:
		rail(s*.619,deck,z+.045,1.133)
		if plan!=3 or s<0:
			if plan==1: drape(s*.701,.959,z+.099,.866,.692,WOOL,1)
			else: drape(s*.658,1.148,z+.099,.478 if plan!=9 else .918,.442,WOOL if plan==7 else RED)
	if plan in [2,7]:
		roof(0,-.929,width,.811,height,LIME,.159)
		roof(0,(z+front)*.5,width,z-front+.092,height-.018,EARTH,.07)
	else:
		roof(0,(z-1.189)*.5,width,z+1.478,height,EARTH,.116 if not stonework else .169)
	if plan==6:
		for s in [-1,1]: box(1.252*s,height+.122,z+.074,.164,.237,.153,CUT)
	goods59(-.727,-.929,height+.058,plan)
	if plan in [1,3,5,7,9]: wrapped_mat(.703,height+.056,-.922,.474)
	var length=1.172-z
	var middle=z+length*.5
	match a[2]:
		0: bench(-1.076,.537,.213,.672,.213)
		1,3: stall59(-1.024,middle,.597,length,.861,false,a[2]==3)
		2: stall59(-1.024,middle,.597,length,.817,true)
	if a[5]==1:
		# Continuous deck and upper shade over a side bay.
		box(-1.024,deck-.023,middle,.645,.065,length,ROOF)
		for px in [-1.26,-.784]: post(px,1.073,deck,1.878,WOOD,.043)
		rail(-1.024,deck,1.081,.506)
		# Shade is carried by the continuous upper return in plan75.
	screen_wall(-1.325,.617,.093,1.242,.381)
	screen_wall(1.325,.617,.093,1.242,.337)
	if a[3]==2:
		stall59(1.017,middle,.568,length,.806,true)
		ladder(.477,z+.08,deck)
	else:
		step_flight(1.012,z+.056,deck,a[3])
	portal(1.242,1.35,.333,.278 if not stonework else .372,a[6]==1)
	path59(1.423,front,.439)
	workshop=Vector2(-.464,.376)
	mill(-.486,.837)
	if "--quarter" in OS.get_cmdline_user_args():
		pass
	elif a[3]==1:
		kiln(.51,.485)
	elif a[3]==2:
		kiln(.476,.866)
	else: kiln(.521,.718)
	basket(-.889,1.334,ground(-.889,1.334),.716)
