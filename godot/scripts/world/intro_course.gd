extends RefCounted
## Authored arcade opening. Collision geometry remains the same as the
## procedural route, and a bypass is available for either hurdle.
const LOW_CENTER := 34.0
const HIGH_CENTER := 78.0
const END := 79.0
const FIRST_PROCEDURAL_CENTER := 132.0
const EVENTS := [
	{"center":12.0,"lane":0,"kind":"train"},
	{"center":12.0,"lane":2,"kind":"metro"},
	{"center":LOW_CENTER,"lane":1,"kind":"low"},
	{"center":53.0,"lane":0,"kind":"metro","ratio":1.48},
	{"center":53.0,"lane":2,"kind":"train","ratio":1.60},
	{"center":HIGH_CENTER,"lane":1,"kind":"high"},
]


# Eight opening formations. The introductory skill checks retain their
# unobstructed flank alternatives and consistent action timing. Train types
# and staggered distances vary while actor staging stays parked/clear.
const FORMATIONS := [
	["train","metro",12.0,12.0,"metro","train",1.48,1.60],
	["metro","engine",14.0,11.0,"train","metro",1.52,1.44],
	["engine","train",10.0,16.0,"metro","train",1.60,1.48],
	["train","engine",15.0,10.0,"train","metro",1.46,1.55],
	["metro","metro",11.5,15.5,"engine","train",1.48,1.61],
	["engine","metro",12.0,17.0,"train","metro",1.58,1.42],
	["train","train",16.0,13.0,"metro","engine",1.50,1.62],
	["metro","train",17.0,11.0,"engine","metro",1.41,1.59],
]

static func events(index:int)->Array:
	var row:Array=FORMATIONS[posmod(index,FORMATIONS.size())]
	return [
		{"center":row[2],"lane":0,"kind":row[0]},
		{"center":row[3],"lane":2,"kind":row[1]},
		{"center":LOW_CENTER,"lane":1,"kind":"low"},
		{"center":53.0,"lane":0,"kind":row[4],"ratio":row[6]},
		{"center":53.0,"lane":2,"kind":row[5],"ratio":row[7]},
		{"center":HIGH_CENTER,"lane":1,"kind":"high"}
	]
