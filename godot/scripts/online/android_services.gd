extends Node
## Native notifications and a non-consumable cosmetic. Never grant a purchase
## from the local Play callback. Wait for the account service's verification.
var native:Object
var hub:Control
var net:Node
var price:=""
var info:Dictionary={}
var _pending:Dictionary={}
var _until:=0
var _elapsed:=0.0

func attach(ui:Control,client:Node)->void:
	hub=ui
	net=client
	if Engine.has_singleton("RailPlatform"):native=Engine.get_singleton("RailPlatform")
	net.reply.connect(_received)

func _process(delta:float)->void:
	if native==null:return
	_elapsed+=delta
	if _elapsed<0.35:return
	_elapsed=0.0
	if _until>0 and Time.get_ticks_msec()>_until:
		info={}
		price=""
		_until=0
	if not _pending.is_empty():
		if not net.busy() and net.signed_in():
			var task:=_pending
			_pending={}
			net.send(task.endpoint,task.body)
		return
	var queued:String=native.pollRail()
	if queued.is_empty():return
	var value:Variant=JSON.parse_string(queued)
	if value is Dictionary and value.get("value") is String:
		_apply(String(value.get("type","")),value.value)

func _apply(kind:String,value:String)->void:
	match kind:
		"token":
			if net.signed_in():_pending={"endpoint":"notify","body":{"enabled":true,"registration":value}}
		"off":
			if net.signed_in():_pending={"endpoint":"notify","body":{"enabled":false}}
		"receipt":
			if net.signed_in():_pending={"endpoint":"purchase","body":{"product":"rail_supporter","receipt":value}}
		"price":
			price=value
			_refresh("")
		"notice":_refresh(value)

func _received(op:String,value:Dictionary,error:String)->void:
	if op in ["logout","delete","confirm","device"] or not net.signed_in():
		info={}
		price=""
		_pending={}
		if op in ["logout","delete"] and native!=null:native.alerts(false)
		return
	if op not in ["notify","purchase","entitlements"]:return
	if not error.is_empty():
		_refresh("Could not verify. Refresh your account and try again.")
		return
	if op=="notify":
		_refresh("Friend alerts on." if value.get("enabled",false) else "Friend alerts off.")
	elif op=="entitlements":
		info=value
		_until=Time.get_ticks_msec()+3600000
		_refresh("")
	elif value.get("supporter",false):
		info.supporter=true
		_refresh("Supporter badge unlocked.")

func _refresh(note:String)->void:
	if hub.visible and hub.page=="services":hub._render("services",note,true)

func _buy()->void:
	if native==null or price.is_empty() or not net.signed_in() or info.get("supporter",false):return
	if info.get("billing",false) and info.get("account","").length()==64:
		native.purchaseBadge(info.account)

func draw()->void:
	var local:VBoxContainer=hub._card("Daily reminder","An optional reminder on this device. Turn it back on after restarting your phone.")
	if native!=null:
		hub._button(local,"Remind me daily",func():native.reminders(true))
		hub._button(local,"Turn reminders off",func():native.reminders(false))
	else:hub._text(local,"Requires the Android services build.")
	if not net.signed_in():
		var account:VBoxContainer=hub._card("Online settings","Connect first to manage friend alerts and Google Play.")
		hub._button(account,"Account",hub._render.bind("account"))
		return
	hub._button(hub._body,"Refresh account",net.send.bind("entitlements",{}))
	var alerts:VBoxContainer=hub._card("Friend alerts","Share this device's notification token to receive requests and approvals. Turning alerts off removes the registration.")
	if native!=null:
		hub._button(alerts,"Enable alerts",func():native.alerts(true),info.get("push",false))
		hub._button(alerts,"Disable alerts",func():native.alerts(false))
	var badge:VBoxContainer=hub._card("Supporter badge","Optional profile star. No gameplay advantage. Purchases require a linked Facebook account.")
	if info.get("supporter",false):
		hub._text(badge,"★  Supporter")
	elif info.get("billing",false) and native!=null:
		hub._button(badge,"Check price or restore",func():native.checkStore())
		if not price.is_empty():hub._button(badge,"Buy on Google Play  •  "+price,_buy)
	else:hub._text(badge,"Purchases unavailable.")
