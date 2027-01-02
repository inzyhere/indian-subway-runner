extends SceneTree
const Roster=preload("res://scripts/world/character_roster_v19.gd")
const Store=preload("res://scripts/save/progress_store.gd")
var checks:=0
func check(condition:bool,message:String)->void:
	checks+=1
	if not condition:
		push_error(message)
		quit(1)
		assert(condition,message)
func _initialize()->void:
	check(Roster.IDS.size()==32,"exactly 32 unique character IDs")
	check(Roster.FREE==["r01","r02"],"Aarav and Zoya only free")
	var seen:Dictionary={}
	var counts:Dictionary={}
	for id in Roster.IDS:
		check(not seen.has(id),"unique identity")
		seen[id]=true
		var cost:=Roster.price(id)
		counts[cost]=int(counts.get(cost,0))+1
		check(Roster.has(id),"known id")
		check(Roster.owner_for(id)!=id,"no self-chaser")
		if cost>0:
			check(cost>=500000 and cost<=3000000,"locked price range")
			var current:Dictionary={"coins_wallet":cost,"owned_outfits":["classic","r01","r02"],"selected_outfit":"r01"}
			var next:=Roster.purchase_candidate(current,id,cost)
			check(not next.is_empty() and next["coins_wallet"]==0 and next["owned_outfits"].has(id) and next["selected_outfit"]==id,"exact coin debit and ownership")
			check(current["coins_wallet"]==cost and not current["owned_outfits"].has(id),"pure transaction side effect")
			check(Roster.purchase_candidate(next,id,cost).is_empty(),"no double debit")
			check(Roster.purchase_candidate(current,id,cost-1).is_empty(),"reject forged quote")
			current["coins_wallet"]=cost-1
			check(Roster.purchase_candidate(current,id,cost).is_empty(),"reject insufficient wallet")
		else:
			check(Roster.FREE.has(id),"no extra free entry")
	check(int(counts.get(0,0))==2,"exactly two free")
	for cost in [500000,1000000,1500000,2000000,2500000,3000000]:
		check(int(counts.get(cost,0))==5,"five characters in each paid tier")
	var old={"coins_wallet":654321,"owned_outfits":["classic","metro","aarav"],"selected_outfit":"metro"}
	var migrated:=Roster.migrate_payload(old)
	check(migrated["coins_wallet"]==654321,"wallet preserved")
	check(migrated["owned_outfits"].has("metro") and migrated["owned_outfits"].has("r01") and migrated["owned_outfits"].has("r02"),"old owned IDs preserved +2 free")
	check(migrated["selected_outfit"]=="r01","new default")
	check(not migrated["owned_outfits"].has("r03"),"no paid grant")
	check(Roster.purchase_candidate(old,"unknown",0).is_empty(),"reject unspecified SKU")
	# No manifest yet, so incomplete assets must never be purchasable in live game.
	if not Roster.verified_ready():
		var live:=Store.defaults()
		live["coins_total"]=3000000;live["coins_wallet"]=3000000
		check(Store.purchase_candidate(live,"r03",500000).is_empty(),"staged roster is not active")
	print("V19_ROSTER_ECONOMY_OK checks=",checks)
	quit(0)
