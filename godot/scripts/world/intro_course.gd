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
