extends RefCounted
## The challenge clock advances only on playable physics ticks. Menus,
## the story handoff and background time cannot consume a timed run.
const MODES := {
	"live":["Live race","Race the shared course. Pausing forfeits the run."],
	"monsoon":["Monsoon crossing","Clear blue flood barriers and reach 650 m."],
	"gantry":["Signal sprint","Duck under yellow gantries and reach 750 m."],
	"classic":["Endless","Follow the coin trails. Go as far as you can."],
	"daily":["Daily express","Same course for everyone today. Score for 60 seconds."],
	"rush":["Last local","Collect 35 coins before the 45 second whistle."],
	"quiet":["Silent platform","Travel 400 m without touching a coin. Follow the clear lane."],
	"roof":["Roof rally","Get 15 coins from train roofs or the bridge in 75 seconds."],
	"relay":["Three stops","Run 180 m, then collect 12 coins, then jump 3 times. You have 90 seconds."],
	"duel":["Ticket race","Share a route number. Race the same 60 second course and compare scores."],
	"practice":["Training","Learn the opening jump and roll. Follow the cues to 250 m."],
	"hunt":["Parcel hunt","Pick up any two power-ups in 90 seconds."],
	"endurance":["Night shift","Reach 1,200 m with no board or jet assistance."]
}
const LIMIT := {"live":60,"daily":60,"rush":45,"roof":75,"relay":90,"duel":60,"hunt":90}
var mode := "classic"
var rival:=""
var ticket := 1
var ticks := 0
var stage := 0
var baseline := 0
var jumps := 0
var rolls := 0
var powers := 0
var switches := 0
var result := ""
var stamp := 0
var day := 0
var streak := 0
var peak := 0
var last_coin := -999
var combo_bonus := 0
var best_split := 0
var progress := 0
var target := 0
var cue := ""

func fixed_course() -> bool:
	return mode in ["daily","duel","live"]

func seed_for(today:int) -> int:
	if mode=="daily": return 700000 + posmod(today * 7919, 899999)
	if mode in ["duel","live"]: return clampi(ticket,1,999999)
	if mode=="practice": return 3851
	return -1

func reset(station:int, today:int) -> void:
	ticks=0
	rival=""
	stage=0
	baseline=0
	jumps=0
	rolls=0
	powers=0
	switches=0
	result=""
	stamp=station
	day=today
	streak=0
	peak=0
	last_coin=-999
	combo_bonus=0
	best_split=0
	progress=0
	target=0
	cue=""

func coin() -> int:
	streak = streak+1 if ticks-last_coin <= 48 else 1
	last_coin=ticks
	peak=maxi(peak,streak)
	var extra := mini(100,streak * 2) if streak%5==0 else 0
	combo_bonus += extra
	return extra

func remaining() -> int:
	return maxi(0, int(LIMIT.get(mode,0)) - ticks/60)

func advance(metres:int, coins:int, roof:int, score:int) -> void:
	if not result.is_empty(): return
	ticks+=1
	match mode:
		"daily","duel","live":
			progress=ticks/60
			target=60
			cue="DAILY" if mode=="daily" else "RACE"
		"monsoon","gantry":
			progress=metres
			target=650 if mode=="monsoon" else 750
			cue="FLOOD" if mode=="monsoon" else "SIGNALS"
		"rush":
			progress=coins
			target=35
			cue="COINS"
		"quiet":
			progress=metres
			target=400
			cue="NO COINS"
			if coins>0: result="coin"
		"roof":
			progress=roof
			target=15
			cue="ROOF"
		"relay":
			if stage==0 and metres>=180:
				stage=1
				baseline=coins
			if stage==1 and coins-baseline>=12:
				stage=2
				baseline=jumps
			if stage==0:
				progress=metres
				target=180
				cue="1/3 DIST"
			elif stage==1:
				progress=coins-baseline
				target=12
				cue="2/3 COINS"
			else:
				progress=jumps-baseline
				target=3
				cue="3/3 JUMP"
		"practice":
			progress=metres
			target=250
			cue="SWIPE UP" if metres<35 else ("SWIPE DOWN" if metres<79 else "CHANGE LANE")
		"hunt":
			progress=powers
			target=2
			cue="POWERS"
		"endurance":
			progress=metres
			target=1200
			cue="DISTANCE"
		_:
			return
	if result.is_empty() and progress>=target and (mode!="relay" or stage==2):
		result="complete"
	if result.is_empty() and LIMIT.has(mode) and remaining()<=0:
		result="time"
	if fixed_course(): best_split=score

func line() -> String:
	if mode=="classic" or cue.is_empty(): return ""
	if fixed_course(): return ("%s   %d s" % [cue,remaining()])+rival
	var clock := "   %d s" % remaining() if LIMIT.has(mode) else ""
	return "%s   %d / %d%s" % [cue,progress,target,clock]

func stats(roof:int,seed_value:int) -> Dictionary:
	return {"mode":mode,"seed":seed_value,"day":day,"stamp":stamp,"won":result=="complete",
		"jumps":jumps,"rolls":rolls,"powers":powers,"switches":switches,"combo":peak,"roof":roof}

func headline() -> String:
	match result:
		"complete": return "CHALLENGE CLEAR"
		"coin": return "COIN TOUCHED"
		"time": return "TIME UP"
	return ""
