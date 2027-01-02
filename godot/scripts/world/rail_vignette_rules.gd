extends RefCounted
## Fictional authored scene cards. A card is eligible only when its complete
## staging is present; no voice is substituted merely because a route matches.
## Full interior and two-person prop-transfer choreography is not staged in
## the current endless-runner environment; those cards remain gated.
const CARDS := [
 {"id":"S01","roles":["P02","P03"],"props":["food_kiosk","wrapped_parcel"],"cue":"V02","stage":"boarding","staged":false},
 {"id":"S02","roles":["P30"],"props":["tea_kiosk"],"cue":"V36","stage":"boarding","staged":true},
 {"id":"S03","roles":["P15","P28"],"props":["station_clock"],"cue":"V17","stage":"boarding","staged":false},
 {"id":"S04","roles":["P29"],"props":["passenger_information","public_lift_facade"],"cue":"","stage":"boarding","staged":false},
 {"id":"S05","roles":["P29","P28"],"props":["luggage_suitcase"],"cue":"V40","stage":"boarding","staged":false},
 {"id":"S06","roles":["P23"],"props":["platform_wet","canopy_butterfly_teal"],"cue":"V29","stage":"boarding","staged":false},
 {"id":"S07","roles":["P30"],"props":["food_kiosk"],"cue":"","stage":"boarding","staged":false},
 {"id":"S08","roles":["P16"],"props":[],"cue":"V18","stage":"journey","staged":false},
 {"id":"S09","roles":["P14"],"props":[],"cue":"V16","stage":"journey","staged":false},
 {"id":"S10","roles":["P28"],"props":[],"cue":"V42","stage":"journey","staged":false},
 {"id":"S11","roles":["P28"],"props":["station_clock"],"cue":"","stage":"journey","staged":false},
 {"id":"S12","roles":["P20"],"props":["ground_river"],"cue":"V24","stage":"journey","staged":false},
 {"id":"S13","roles":["P20"],"props":[],"cue":"","stage":"journey","staged":false},
 {"id":"S14","roles":["P28"],"props":[],"cue":"","stage":"journey","staged":false},
 {"id":"S15","roles":["P01"],"props":["luggage_suitcase"],"cue":"V01","stage":"arrival","route":"01","staged":true},
 {"id":"S16","roles":["P13"],"props":["luggage_suitcase"],"cue":"V15","stage":"arrival","staged":false},
 {"id":"S17","roles":["P12"],"props":[],"cue":"V11","stage":"arrival","staged":false},
 {"id":"S18","roles":["P31"],"props":["waste_bin_pair"],"cue":"","stage":"arrival","staged":true},
 {"id":"S19","roles":["P32"],"props":["road_auto_rickshaw"],"cue":"V44","stage":"arrival","staged":false},
 {"id":"S20","roles":["P28","P29"],"props":["wrapped_parcel"],"cue":"","stage":"arrival","staged":false},
 {"id":"S21","roles":[],"props":[],"cue":"","stage":"interrupt","staged":true},
]
static func eligible(card:Dictionary,route:String,roles:Array,props:Array,stage:String)->bool:
	if not card.get("staged",false) or card.stage!=stage:return false
	if card.has("route") and card.route!=route:return false
	for role in card.roles:
		if not roles.has(role):return false
	for prop in card.props:
		if not props.has(prop):return false
	return true
