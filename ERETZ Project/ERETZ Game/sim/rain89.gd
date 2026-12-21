extends RefCounted
# Единица объёма — мера. В этом прототипе сутки занимают 15 секунд при ×1.
const DAY = 15.0
# Домашний питьевой запас хранится отдельно от дождевой чаши и груза в пути.
const HOME_JUGS=24.
static func drinking(s):
	return maxf(0.,HOME_JUGS-s.get("used",0.)-s.get("lack",0.))
const DEPTH = 12.0
const CAP = 24.0
const RESERVE = 120.0
static func eligible(rank):
	return rank>=4 and rank<=7
# Открытые чаши одинаковой глубины заполняются на одинаковую долю.
static func collect(s,rain,seconds,capacity):
	var amount=DEPTH*3.9*(capacity/RESERVE)*clampf(rain,0.,1.)*maxf(seconds,0.)/DAY
	s.spill+=maxf(0.,s.stock+amount-capacity)
	s.stock=minf(capacity,s.stock+amount)
	return amount

static func collect_home(s,rain,seconds):
	var amount=collect(s,rain,seconds,CAP)
	s.precipitation=s.get("precipitation",0.)+amount

static func collect_public(s,rain,seconds):
	collect(s,rain,seconds,RESERVE)

static func fresh(amount=0.0):
	return {stock=amount,precipitation=0.,spill=0.,own=0.,fetched=0.,lack=0.}
# Состояние поездки хранится в семье, включая уже набранный объём.
static func depart(s,accessible,need=4.):
	if s.has("trip"): return
	s.own=0.
	s.fetched=0.
	s.lack=need
	var local=s.stock>.00001
	if local or accessible:
		s.trip={domestic=local,drawn=false,cargo=0.,order=0}

static func scoop(s,common):
	if not s.has("trip") or s.trip.drawn: return 0.
	var source=s if s.trip.get("domestic",false) else common
	var volume=minf(s.lack,source.stock)
	source.stock-=volume
	s.trip.cargo=volume
	s.trip.drawn=true
	return volume

static func deliver(s):
	if not s.has("trip") or not s.trip.drawn: return
	if s.trip.get("domestic",false): s.own+=s.trip.cargo
	else: s.fetched+=s.trip.cargo
	s.lack=maxf(0.,s.lack-s.trip.cargo)
	s.erase("trip")
	s.retry=.75 if s.get("spare96",false) else 1.5


# Разные стадии расходования предыдущего кувшина при загрузке новой карты.
static func demand(s,c,dt):
	if not s.has("used"):
		s.used=(4. if s.stock>.00001 else 12.)*posmod(c.x*37+c.y*19,101)/101.
		s.per_day=3.6+.1*posmod(c.x+3*c.y,9)
	s.used=minf(HOME_JUGS-s.lack,s.used+dt*s.per_day/DAY)
	s.retry=maxf(0.,s.get("retry",0.)-dt)
	if s.has("trip") or s.retry>0.: return false
	return s.lack>.00001 or s.used>=(4. if s.stock>.00001 else 12.)

static func request(s,accessible):
	if s.has("trip"): return
	if s.lack>.00001:
		var missing=s.lack
		var prior=s.own
		var fetched=s.fetched
		depart(s,accessible,missing)
		s.own+=prior
		s.fetched=fetched
	elif s.used>=4.:
		var batch=minf(s.used,4. if s.stock>.00001 else 12.)
		s.used-=batch
		depart(s,accessible,batch)
	s.retry=1.5


const FLOOR_Y=-.56
const WATER_DEPTH=.54
static func water_y(amount):
	return FLOOR_Y+WATER_DEPTH*clampf(amount/RESERVE,0.,1.)
static func tread(amount):
	if amount<=.001: return -1
	return clampi(3-floori(4.*amount/RESERVE),0,3)
static func step_y(i):
	return FLOOR_Y+WATER_DEPTH*(1.-i*.25)+.014
static func step_z(i):
	return .859-i*.202
