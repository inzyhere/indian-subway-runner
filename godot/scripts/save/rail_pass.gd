extends RefCounted
## Pure transactions on the existing two-slot save. Counters are always
## awarded in the same write as the run or the claim that earned them.
const Rules = preload("res://scripts/player/run_rules.gd")
const MAX := 1000000000
const STATS := ["metres","coins","jumps","rolls","powers","switches","roof","wins","runs"]
const JOBS := [
	["metres","Travel 750 m",750], ["coins","Pick up 60 coins",60],
	["jumps","Jump 8 times",8], ["rolls","Roll 6 times",6],
	["powers","Use 3 power-ups",3], ["switches","Switch lanes 25 times",25],
	["roof","Get 12 roof coins",12], ["runs","Finish 3 runs over 100 m",3]
]
const BADGES := [
	["metres","Long distance",10000,5000], ["roof","Skyline",75,3000],
	["wins","Challenge regular",5,5000], ["combo","Coin chain",15,2000],
	["rolls","Under the wire",50,2000], ["jumps","High flyer",100,2500],
	["powers","Power collector",20,3000], ["stations","All eight stations",8,15000],
	["switches","Track dancer",200,3500], ["coins","First thousand",1000,5000]
]
const TRACK := [100,250,450,700,1000,1350,1750,2200]
const PRIZES := [250,500,750,1200,1800,2500,4000,10000]
const LOGIN := [150,250,400,600,800,1200,3000]
const OPTIONS := ["balanced","flight","manual"]
const ITEMS := {"board":450,"jet":650,"booster":500,"headstarts":850}
const MAX_LEVEL := 4
const COUNT_KEYS := ["day","season","last_login","streak","draw","daily_mask","tiers",
	"xp","badges","stamps","fragments","board","jet","booster","armed","combo","best_daily",
	"tour","tour_claim","notice","rank","total_xp","weekly","week","weekly_claim"]

static func today() -> int:
	return int((Time.get_unix_time_from_system()+19800.0)/86400.0)

static func empty() -> Dictionary:
	var p := {"name":"Runner","kit":"balanced","board_scores":[],"recent":[],"scores":{}}
	for k in COUNT_KEYS: p[k]=0
	for k in STATS:
		p[k]=0
		p["d_"+k]=0
	for mode in Rules.MODES: p.scores[mode]=0
	return p

static func good_name(value:Variant) -> bool:
	if not value is String or value.length()<1 or value.length()>16 or value.strip_edges()!=value: return false
	for c in value:
		if c not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 _-": return false
	return true

static func _num(v:Variant, limit:int=MAX) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and v>=0 and v<=limit and v==floor(v)

static func valid(value:Variant) -> bool:
	if not value is Dictionary or not good_name(value.get("name")) or not value.get("kit") in OPTIONS: return false
	if not value.get("scores") is Dictionary: return false
	for k in empty():
		if k in ["name","kit","scores","recent","board_scores"]: continue
		if not _num(value.get(k)): return false
	if value.board>MAX_LEVEL or value.jet>MAX_LEVEL or value.armed>1 or value.streak>7 or value.tour>8: return false
	if value.stamps>255 or value.tiers>255 or value.daily_mask>7 or value.badges>=1<<BADGES.size(): return false
	for mode in Rules.MODES:
		if mode in ["monsoon","gantry","live"] and not value.scores.has(mode):continue
		if not _num(value.scores.get(mode)): return false
	for key in ["recent","board_scores"]:
		var rows:Variant = value.get(key)
		if not rows is Array or rows.size()>10: return false
		for row in rows:
			if not row is Dictionary or not good_name(row.get("name")) or not Rules.MODES.has(row.get("mode")): return false
			if not _num(row.get("seed"),4294967295) or not _num(row.get("score")) or not _num(row.get("distance")) or not _num(row.get("day")): return false
	return true

static func normalize(raw:Dictionary) -> Dictionary:
	var p := empty()
	for k in p:
		if k in ["scores","recent","board_scores"]: continue
		p[k]=String(raw[k]) if k in ["name","kit"] else int(raw[k])
	for mode in p.scores: p.scores[mode]=int(raw.scores.get(mode,0))
	for k in ["recent","board_scores"]:
		p[k]=raw[k].duplicate(true)
		for row in p[k]:
			for field in ["score","distance","day","seed"]: row[field]=int(row[field])
	return p

static func current(data:Dictionary, now:int) -> Dictionary:
	var p := normalize(data.passport) if data.has("passport") else empty()
	# Never reopen a claimed period when an offline clock moves back.
	now=maxi(now,p.day)
	if now>p.day:
		p.day=now
		p.daily_mask=0
		p.best_daily=0
		for k in STATS: p["d_"+k]=0
	var week := int((now+3)/7)
	if week>p.week:
		p.week=week
		p.weekly=0
		p.weekly_claim=0
	var season := int((now+3)/28)
	if season>p.season:
		p.season=season
		p.tiers=0
		p.xp=0
	return p

static func station_count(mask:int) -> int:
	var count := 0
	for i in range(8): count += (mask>>i)&1
	return count

static func job(day:int, slot:int) -> Array:
	return JOBS[posmod(day*3+slot*5,JOBS.size())]

static func badge_value(p:Dictionary, index:int) -> int:
	var k:String=BADGES[index][0]
	return station_count(p.stamps) if k=="stations" else int(p[k])

static func login_day(p:Dictionary) -> int:
	if p.last_login==p.day: return p.streak
	return p.streak%7+1 if p.last_login==p.day-1 else 1

static func _pay(next:Dictionary, amount:int) -> void:
	var inc := mini(MAX-int(next.coins_total),amount)
	next.coins_total=int(next.coins_total)+inc
	next.coins_wallet=int(next.coins_wallet)+inc

static func _xp(p:Dictionary, amount:int) -> void:
	p.xp=mini(MAX,p.xp+amount)
	p.total_xp=mini(MAX,p.total_xp+amount)
	p.rank=mini(30,int(p.total_xp/500))

static func record(next:Dictionary, stats:Dictionary, metres:int, coins:int, score:int) -> void:
	if stats.is_empty(): return
	var p := current(next,int(stats.day))
	var mode:String=stats.mode
	var won:bool=stats.won
	var row := {"name":p.name,"day":p.day,"mode":mode,"distance":metres,"score":score,"seed":stats.seed}
	p.recent.push_front(row)
	p.recent.resize(mini(10,p.recent.size()))
	if metres>=100:
		p.stamps |= 1<<int(stats.stamp)
		p.weekly=mini(MAX,p.weekly+metres)
		if metres>=500 and p.tour<8 and int(stats.stamp)==p.tour: p.tour+=1
		p.fragments=mini(MAX,p.fragments+int(metres/300)+int(won))
		_xp(p,mini(180,int(metres/10)+int(coins/3)+40*int(won)))
	p.combo=maxi(p.combo,stats.combo)
	p.scores[mode]=maxi(p.scores[mode],score)
	if mode=="daily": p.best_daily=maxi(p.best_daily,score)
	if mode in ["daily","duel"] and won:
		p.board_scores.append(row.duplicate(true))
		p.board_scores.sort_custom(func(a:Dictionary,b:Dictionary): return int(a.score)>int(b.score))
		p.board_scores.resize(mini(10,p.board_scores.size()))
	for k in STATS:
		var amount := int(stats.get(k,0))
		if k=="metres": amount=metres
		if k=="coins": amount=coins
		if k=="wins": amount=int(won)
		if k=="runs": amount=int(metres>=100)
		p[k]=mini(MAX,p[k]+amount)
		p["d_"+k]=mini(MAX,p["d_"+k]+amount)
	next.passport=p

static func price(p:Dictionary, kind:String) -> int:
	return int(ITEMS[kind])*(int(p[kind])+1) if kind in ["board","jet"] else int(ITEMS[kind])

static func transact(store:RefCounted, action:String, arg:String="", now:int=-1) -> String:
	if store.read_only or int(store.data.active_run)>0: return ""
	var next:Dictionary=store.data.duplicate(true)
	var p := current(next,today() if now<0 else now)
	var i := arg.to_int() if arg.is_valid_int() else -1
	var payout := 0
	var message := "Saved"
	match action:
		"login":
			if p.last_login>=p.day: return ""
			p.streak=login_day(p)
			p.last_login=p.day
			payout=LOGIN[p.streak-1]
			if p.streak==7: next.headstarts=mini(MAX,int(next.headstarts)+1)
		"draw":
			if p.draw>=p.day or p.d_runs<1: return ""
			p.draw=p.day
			var rng := RandomNumberGenerator.new()
			rng.seed=int(next.seed)+p.day*7919
			payout=PRIZES[rng.randi_range(0,5)]
		"job":
			if i<0 or i>=3 or p.daily_mask&(1<<i): return ""
			var task:=job(p.day,i)
			if p["d_"+task[0]] < task[2]: return ""
			p.daily_mask|=1<<i
			payout=400
			_xp(p,60)
		"badge":
			if i<0 or i>=BADGES.size() or p.badges&(1<<i) or badge_value(p,i)<BADGES[i][2]: return ""
			p.badges|=1<<i
			payout=BADGES[i][3]
		"tier":
			if i<0 or i>=TRACK.size() or p.tiers&(1<<i) or p.xp<TRACK[i]: return ""
			p.tiers|=1<<i
			payout=PRIZES[i]
			if i%2==1: p.booster=mini(MAX,p.booster+1)
		"weekly":
			if p.weekly<5000 or p.weekly_claim: return ""
			p.weekly_claim=1
			payout=5500
		"tour":
			if p.tour<8 or p.tour_claim: return ""
			p.tour_claim=1
			payout=25000
		"craft":
			if p.fragments<12 or int(next.headstarts)>=MAX: return ""
			p.fragments-=12
			next.headstarts=int(next.headstarts)+1
			message="Headstart assembled"
		"welcome":
			if p.notice>0: return ""
			p.notice=1
			p.booster=mini(MAX,p.booster+1)
			message="One score booster added"
		"name":
			if not good_name(arg): return ""
			p.name=arg
		"kit":
			if arg not in OPTIONS: return ""
			p.kit=arg
		"arm":
			if p.booster<1: return ""
			p.armed=1-p.armed
		"buy":
			if not ITEMS.has(arg): return ""
			var cost := price(p,arg)
			if next.coins_wallet<cost: return ""
			if arg in ["jet","board"] and p[arg]>=MAX_LEVEL: return ""
			if arg=="headstarts":
				if next.headstarts>=MAX: return ""
				next.headstarts+=1
			else:
				if p[arg]>=MAX: return ""
				p[arg]+=1
			next.coins_wallet-=cost
			message="Purchased for ₹ %d" % cost
		_: return ""
	if payout>0:
		if int(next.coins_total)>MAX-payout: return ""
		_pay(next,payout)
		message="Received ₹ %d" % payout
	next.passport=p
	return message if store.commit(next) else ""
