extends SceneTree
const Rules=preload("res://scripts/world/rail_vignette_rules.gd")
func _initialize()->void:
	assert(Rules.CARDS.size()==21)
	var ids:Dictionary={}
	for row in Rules.CARDS:
		assert(not ids.has(row.id));ids[row.id]=true
		assert(not Rules.eligible(row,"99",[],[],"badstage"))
		if not row.staged:assert(not Rules.eligible(row,"01",row.roles,row.props,row.stage))
	var chai:Dictionary=Rules.CARDS[1]
	assert(not Rules.eligible(chai,"01",["P30"],[],"boarding"))
	assert(Rules.eligible(chai,"01",["P30"],["tea_kiosk"],"boarding"))
	assert(not Rules.eligible(Rules.CARDS[14],"02",["P01"],["luggage_suitcase"],"arrival"))
	print("V20_VIGNETTE_RULES_OK 21 cards")
	quit()
