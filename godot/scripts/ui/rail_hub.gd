extends Control
## Built on demand only while the simulation is stopped. No scrolling page,
## purchase dialog or account response can accept gameplay input.
const Style=preload("res://scripts/ui/arcade_shell_theme.gd")
const Stations=preload("res://scripts/world/station_variants.gd")
const Pass=preload("res://scripts/save/rail_pass.gd")
const Rules=preload("res://scripts/player/run_rules.gd")
const Social=preload("res://scripts/online/social_client.gd")
const TABS := {"events":"Events","pass":"Rail pass","kit":"Gear","me":"Profile"}
const PAGES := {"services":"Alerts and store","arena":"Live races","jobs":"Daily tasks","season":"Season rewards","badges":"Badges","locker":"Station album",
	"friends":"Friends","board":"Rankings","inbox":"Inbox","account":"Facebook","history":"Recent runs",
	"race":"Ticket race","tour":"Station tour","help":"How to play","purchase":"Confirm purchase","cloud":"Backup"}
const PARENT := {"services":"me","arena":"events","jobs":"pass","season":"pass","badges":"pass","locker":"pass","friends":"me","board":"me",
	"inbox":"me","account":"me","history":"me","race":"events","tour":"events","help":"events","purchase":"kit","cloud":"account"}
var game:Node
var shell:Control
var page := ""
var _safe := MarginContainer.new()
var _body := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _title := Style.display_label("",28,Style.PAPER)
var _wallet := Style.display_label("",19,Style.GOLD)
var _note := Style.label("",15,Style.GOLD,HORIZONTAL_ALIGNMENT_CENTER)
var _tabs := {}
var _p:Dictionary
var _entry:LineEdit
var _selected := ""
var _settings := false
var _busy := false
var _ticket := 1
var _network := Social.new()
var platform:=preload("res://scripts/online/android_services.gd").new()
var club:=preload("res://scripts/online/club.gd").new()
var _confirm := ""

func configure(owner:Node)->void:
	game=owner
	shell=game._ui_flow.shell
	name="RailHub"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	shade.color=Color("0d2034f8")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_safe)
	_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	_layout()
	var stack:=_column(_safe,9)
	var header:=_row(stack)
	var leave:=Style.button("",false,"arrow-left",Style.SKY)
	leave.name="RailBack"
	leave.pressed.connect(back)
	header.add_child(leave)
	_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_title.clip_text=true
	header.add_child(_title)
	header.add_child(_wallet)
	stack.add_child(_note)
	_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_scroll.name="RailScroll"
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(_scroll)
	_body.add_theme_constant_override("separation",Style.u(10))
	_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	var nav:=_row(stack)
	for id in TABS:
		var icon:String={"events":"flag","pass":"star","kit":"shopping-cart","me":"user"}[id]
		var tab:=Style.nav_button(TABS[id],icon,Style.SKY)
		tab.name="Tab_"+id
		tab.pressed.connect(_render.bind(id))
		nav.add_child(tab)
		_tabs[id]=tab
	var shortcuts:=_row(shell._home)
	shortcuts.name="Timetable"
	shortcuts.alignment=BoxContainer.ALIGNMENT_CENTER
	shell._home.move_child(shortcuts,shell._inventory.get_index())
	for id in ["events","pass"]:
		var go:=Style.button("EVENTS" if id=="events" else "RAIL PASS",true,"flag" if id=="events" else "star",Style.NAVY_LIGHT)
		go.name="Open_"+id
		go.custom_minimum_size.x=Style.u(152)
		go.pressed.connect(open.bind(id))
		shortcuts.add_child(go)
	var fb:=Style.button("Continue with Facebook",false,"user",Style.SKY)
	fb.name="FacebookLogin"
	fb.pressed.connect(open.bind("account"))
	shell._settings_stack.add_child(fb)
	add_child(_network)
	_network.changed.connect(_online_changed)
	add_child(club)
	club.attach(self,_network,game)
	add_child(platform)
	platform.attach(self,_network)
	_ticket=randi_range(100000,999999)

func _layout()->void:
	Style.apply_safe_area(self,_safe)

func _column(parent:Node,gap:int=5)->VBoxContainer:
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",Style.u(gap))
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	return box

func _row(parent:Node)->HBoxContainer:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",Style.u(7))
	parent.add_child(row)
	return row

func _text(parent:Node,value:String,point:int=16,tint:Color=Style.INK)->Label:
	var label:=Style.label(value,point,tint)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _card(title:String,detail:String="",accent:bool=false)->VBoxContainer:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",Style.box(Color("ffedbf") if accent else Style.PAPER,14,14))
	_body.add_child(panel)
	var content:=_column(panel,6)
	var headline:=Style.display_label(title,23,Style.INK)
	headline.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	content.add_child(headline)
	if not detail.is_empty(): _text(content,detail)
	return content

func _button(parent:Node,value:String,action:Callable,enabled:bool=true,gold:bool=false)->Button:
	var b:=Style.button(value,gold,"",Style.GOLD if gold else Style.NAVY_LIGHT)
	b.disabled=not enabled
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",Style.u(17 if value.length()<21 else 15))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _field(parent:Control,value:String,length:int,number:bool=false)->void:
	_entry=LineEdit.new()
	_entry.max_length=length
	_entry.text=value
	_entry.custom_minimum_size=Style.v(140,50)
	_entry.add_theme_font_size_override("font_size",Style.u(19))
	_entry.add_theme_font_override("font",Style.BODY_FONT)
	_entry.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER if number else LineEdit.KEYBOARD_TYPE_DEFAULT
	parent.add_child(_entry)

func _bar(parent:Node,done:int,total:int)->void:
	var track:=ProgressBar.new()
	track.show_percentage=false
	track.max_value=total
	track.value=clampi(done,0,total)
	track.custom_minimum_size.y=Style.u(9)
	track.add_theme_stylebox_override("background",Style.box(Color("c9d6df"),5,0))
	track.add_theme_stylebox_override("fill",Style.box(Color("008a79"),5,0))
	parent.add_child(track)

func open(id:String="events")->void:
	if game._running and not game._paused: return
	if not shell.can_leave(): return
	_settings=game._home_settings
	game._gesture.cancel_all()
	show()
	move_to_front()
	shell.hide()
	_render(id)

func _live()->void:
	_render("arena")
	if _network.signed_in() and not club.active():_network.send("board",{})

func back()->void:
	if page=="arena" and (club.active() or _network.joining()):
		club.leave()
	if _busy: return
	if not _confirm.is_empty():
		_render(page)
	elif PARENT.has(page) and not (_settings and page=="account"):
		_render(PARENT[page])
	else:
		hide()
		page=""
		shell.show()
		if not _settings:
			game._ui_flow.reset_projection()
			game._ui_flow.sync()

func _start(mode:String,stop:int=-1)->void:
	if not visible or _busy or game._paused: return
	if mode=="duel":
		if not _entry.text.is_valid_int() or int(_entry.text)<1 or int(_entry.text)>999999:
			_message("Enter a route number from 1 to 999999.")
			return
		_ticket=int(_entry.text)
	hide()
	shell.show()
	game._launch_event(mode,_ticket,stop)

func _message(msg:String)->void:
	_note.text=msg
	_note.visible=not msg.is_empty()

func _tx(key:String,arg:String="")->void:
	if _busy or not visible: return
	_busy=true
	var info:=Pass.transact(game._progress,key,arg)
	if not info.is_empty():
		game._progress_data=game._progress.data
		game._refresh_progress_status()
		game._field_audio.action("ui")
		var destination:="kit" if page=="purchase" else page
		_render(destination,info,true)
	else:
		_message("Unavailable. Check your progress, balance or storage.")
	_busy=false

func _render(id:String,notice:String="",retain:bool=false)->void:
	if page=="arena" and id!="arena" and (club.active() or _network.joining()):club.leave()
	var before:=_scroll.scroll_vertical
	page=id
	_confirm=""
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	_p=Pass.current(game._progress_data,Pass.today())
	_title.text=String(TABS.get(id,PAGES.get(id,"Rail pass"))).to_upper()
	_wallet.text="₹ %d" % int(game._progress_data.coins_wallet)
	_message(notice)
	var active:=id
	while PARENT.has(active): active=PARENT[active]
	for k in _tabs:
		_tabs[k].modulate=Color.WHITE if k==active else Color("aac4dc")
		_tabs[k].visible=not _settings
	match id:
		"services":platform.draw()
		"arena":club.draw()
		"events": _events()
		"pass": _pass_page()
		"kit": _gear()
		"me": _profile()
		"jobs","badges","season": _goals()
		"tour","locker": _stations()
		"board","history": _records()
		"race": _race()
		"inbox": _mail()
		"purchase": _purchase()
		"help": _help()
		"account","friends","cloud": _online()
	_scroll.set_deferred("scroll_vertical",before if retain else 0)

func _events()->void:
	var today:=_card("DAILY EXPRESS   /   60 s","Same track today. Your best score is %d. Resets at midnight IST." % _p.best_daily,true)
	_button(today,"START DAILY RUN",_start.bind("daily"),true,true).name="StartDaily"
	_button(_body,"Live races and weekly cup",_live,true,true).name="OpenLive"
	var quick:=_row(_body)
	_button(quick,"Race a friend",_render.bind("race"))
	_button(quick,"Station tour",_render.bind("tour"))
	_button(_body,"Controls and power-ups",_render.bind("help"))
	for key in ["monsoon","gantry","rush","quiet","roof","relay","hunt","endurance","practice","classic"]:
		var row:Array=Rules.MODES[key]
		var card:=_card(String(row[0]).to_upper(),row[1])
		_button(card,"Start   •   Best %d" % _p.scores[key],_start.bind(key)).name="Start_"+key

func _race()->void:
	var c:=_card("ONE TICKET, TWO RUNNERS","Pick a route number. Send it to a friend, or take turns on this phone. Compare scores after 60 seconds. Both runners use standard gear.",true)
	_field(c,str(_ticket),6,true)
	_button(c,"Race this route",_start.bind("duel"),true,true)
	_button(c,"Copy ticket",_copy_ticket)
	_button(_body,"Local results",_render.bind("board"))

func _copy_ticket()->void:
	if not _entry.text.is_valid_int() or int(_entry.text)<1 or int(_entry.text)>999999:
		_message("Choose a route number first.")
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set("Indian Subway Runner • Ticket race %d • 60 seconds" % int(_entry.text))
		_message("Copied. Share the ticket with a friend.")
	else: _message("Share the number above.")

func _pass_page()->void:
	var day:=Pass.login_day(_p)
	var c:=_card("CHECK-IN   /   DAY %d OF 7" % day,"Check in on consecutive days. Day 7 also earns a headstart.",true)
	_bar(c,day,7)
	_button(c,"Checked in" if _p.last_login==_p.day else "Claim ₹ %d" % Pass.LOGIN[day-1],_tx.bind("login",""),_p.last_login<_p.day,true).name="CheckIn"
	var weekly:=_card("WEEKLY DISTANCE","%d / 5,000 m   •   Resets Monday" % _p.weekly)
	_bar(weekly,_p.weekly,5000)
	_button(weekly,"Claimed" if _p.weekly_claim else "Claim ₹ 5,500",_tx.bind("weekly",""),_p.weekly>=5000 and not _p.weekly_claim)
	for row in [["jobs","Daily tasks"],["season","Season rewards   •   %d XP" % _p.xp],["badges","Achievements"],["locker","Station album   •   %d / 8" % Pass.station_count(_p.stamps)]]:
		_button(_body,row[1],_render.bind(row[0]))
	var draw:=_card("DAILY DRAW","Finish a run of 100 m or more for one free draw worth ₹ 250 to ₹ 2,500.")
	_button(draw,"Already drawn" if _p.draw>=_p.day else "Draw a prize",_tx.bind("draw",""),_p.d_runs>=1 and _p.draw<_p.day)
	var workshop:=_card("TICKET WORKSHOP","Earn a fragment every 300 m in a run. Completing a challenge adds one. You have %d." % _p.fragments)
	_bar(workshop,_p.fragments,12)
	_button(workshop,"Trade 12 for a headstart",_tx.bind("craft",""),_p.fragments>=12)

func _goal(title:String,done:int,total:int,amount:int,claimed:bool,key:String,i:int)->void:
	var c:=_card(title,"%d / %d" % [mini(total,done),total])
	_bar(c,done,total)
	_button(c,"Claimed" if claimed else "Claim ₹ %d" % amount,_tx.bind(key,str(i)),not claimed and done>=total,true)

func _goals()->void:
	if page=="jobs":
		_text(_body,"Each task also earns 60 XP. New tasks at midnight IST.",16,Style.PAPER)
		for i in range(3):
			var task:=Pass.job(_p.day,i)
			_goal(task[1],_p["d_"+task[0]],task[2],400,bool(_p.daily_mask&(1<<i)),"job",i)
	elif page=="badges":
		for i in range(Pass.BADGES.size()):
			var row:Array=Pass.BADGES[i]
			_goal(row[1]+"  /  "+String(row[0]).capitalize(),Pass.badge_value(_p,i),row[2],row[3],bool(_p.badges&(1<<i)),"badge",i)
	else:
		_text(_body,"%d days left. Earn XP on runs over 100 m and from daily tasks. Even tiers also grant a score booster." % (28-posmod(_p.day+3,28)),16,Style.PAPER)
		for i in range(Pass.TRACK.size()):
			_goal("Tier %d   •   XP" % (i+1),_p.xp,Pass.TRACK[i],Pass.PRIZES[i],bool(_p.tiers&(1<<i)),"tier",i)

func _stations()->void:
	var tour:=page=="tour"
	_text(_body,"Run 500 m at each stop in order. Finish the tour for ₹ 25,000." if tour else "Reach 100 m in a run to stamp its starting formation.",16,Style.PAPER)
	for i in range(8):
		var done:bool=i<_p.tour if tour else bool(_p.stamps&(1<<i))
		var c:=_card("%02d    %s" % [i+1,Stations.ROWS[i].name],"Stamped" if done else "Waiting for a run",tour and i==_p.tour)
		if not tour or i==_p.tour: _button(c,"Start here",_start.bind("classic",i))
	if tour: _button(_body,"Claimed" if _p.tour_claim else "Claim tour bonus",_tx.bind("tour",""),_p.tour==8 and not _p.tour_claim)

func _gear()->void:
	var c:=_card("EQUIPPED   /   "+String(_p.kit).to_upper(),"Balanced starts with a board. Flight charges the jet first. Manual holds a full charge until you double tap the track.",true)
	for item in Pass.OPTIONS:
		_button(c,String(item).capitalize(),_tx.bind("kit",item),_p.kit!=item)
	_text(_body,"Daily and ticket races use standard equipment. Prices use earned coins.",15,Style.PAPER)
	var stock:=_card("SCORE BOOSTERS   ×%d" % _p.booster,"Double your score for the first 20 seconds of the next eligible run. Bonuses do not stack.")
	_button(stock,"Disarm" if _p.armed else "Use on next run",_tx.bind("arm",""),_p.booster>0)
	for key in Pass.ITEMS:
		var upgrade:bool=key in ["board","jet"]
		var title:String={"board":"Board","jet":"Jet","headstarts":"Headstart","booster":"Score booster"}[key]
		var details:="One extra use"
		if upgrade: details="Level %d / 4   •   Charge in %d coins" % [_p[key],(12 if key=="board" else 16)-_p[key]]
		var row:=_card(title,details)
		var price:=Pass.price(_p,key)
		var full:bool=upgrade and _p[key]>=Pass.MAX_LEVEL
		_button(row,"Max level" if full else "₹ %d   •   %s" % [price,"Upgrade" if upgrade else "Buy one"],_ask.bind(key),not full and game._progress_data.coins_wallet>=price)

func _ask(key:String)->void:
	_selected=key
	_render("purchase")

func _purchase()->void:
	var price:=Pass.price(_p,_selected)
	var row:=_card("Spend ₹ %d?" % price,"Item   •   %s\nBalance afterwards   •   ₹ %d" % [_selected.capitalize(),int(game._progress_data.coins_wallet)-price])
	_button(row,"Confirm",_tx.bind("buy",_selected),true,true)
	_button(row,"Cancel",back)

func _profile()->void:
	var row:=_card(("★ " if platform.info.get("supporter",false) else "")+"RANK %d   /   %s" % [_p.rank+1,_p.name],"%d m   •   %d challenge wins   •   %d XP" % [_p.metres,_p.wins,_p.total_xp],true)
	_field(row,_p.name,16)
	_button(row,"Save nickname",_rename)
	_button(_body,"Alerts and store",_open_platform)
	for key in ["account","friends","board","history","inbox","badges"]:
		var text:String=PAGES[key]
		if key=="inbox" and not _p.notice: text+="   •   1 new"
		_button(_body,text,_render.bind(key))
	_text(_body,"Your progress stays on this device unless you sign in and choose a sharing or backup action.",15,Style.PAPER)

func _open_platform()->void:
	_render("services")
	if _network.signed_in():_network.send("entitlements",{})

func _rename()->void:
	if Pass.good_name(_entry.text.strip_edges()): _tx("name",_entry.text.strip_edges())
	else: _message("Use 1 to 16 letters A–Z, numbers, spaces, _ or -.")

func _records()->void:
	var board:=page=="board"
	var rows:Array=_p.board_scores if board else _p.recent
	_text(_body,"Top 10 finished races on this phone. Compare scores on the same ticket." if board else "Your last 10 runs on this phone.",16,Style.PAPER)
	if board:
		_button(_body,"Play a ticket race",_render.bind("race"))
		_button(_body,"Online scores",_render.bind("friends"))
	if rows.is_empty(): _card("No results yet","Your next eligible run will appear here.")
	for row in rows:
		var label:String=Rules.MODES[row.mode][0]
		var c:=_card("%s    •    %d" % [row.name,row.score],"%s   /   %d m" % [label,row.distance])
		if row.mode=="duel": _button(c,"Retry ticket %d" % row.seed,_retry_ticket.bind(int(row.seed)))

func _retry_ticket(ticket:int)->void:
	_ticket=ticket
	_render("race")

func _mail()->void:
	var c:=_card("Welcome aboard","Your first score booster is ready. Equip it under Gear.")
	_button(c,"Collected" if _p.notice else "Collect booster",_tx.bind("welcome",""),not _p.notice,true)
	_card("Season timetable","Tasks refresh daily. Weekly prizes reset on Monday. A season lasts 28 days. Claim rewards before they expire.")

func _help()->void:
	for row in [["Jump and roll","Swipe up to clear low barriers. Swipe down to roll or dive from a jump."],["Move in the air","Swipe left or right to switch one lane. Two quick swipes can cross the whole track."],["Train roofs","Enter at the sloped end. Jump between roofs. Follow the upper coin line onto bridges."],["Gear","Coins charge your board and jet. A board absorbs one impact. Change your loadout in Gear."],["Coins and gifts","Five fast coins start a score chain. Gifts can be opened after your run. A magnet attracts nearby coins."],["Challenge rules","The clock pauses with the game. A crash ends the attempt. A clear or expired timer takes you directly to results."]]:
		_card(row[0],row[1])
	_button(_body,"Start training",_start.bind("practice"),true,true)

func _online_changed(msg:String)->void:
	if visible and page in ["account","friends","cloud"]:
		_render(page,msg)

func _online()->void:
	if not _network.signed_in():
		var c:=_card("PLAY AS GUEST","Your offline runs and purchases stay on this phone. Facebook is optional. Sign in to use friend codes, online scores or backup.",true)
		if _network.enabled() and not _network.pending():_button(c,"Connect this device",_network.device)
		if not _network.enabled():
			_text(c,"Facebook sign-in is unavailable in this build.")
		elif _network.pending():
			_field(c,"",8,true)
			_button(c,"Confirm browser code",func(): _network.send("confirm",{"pin":_entry.text}))
			_button(c,"Cancel sign-in",_cancel_login)
		else:
			_text(c,"The browser requests a Facebook ID. The game server stores an account ID and a generated friend code. Nothing is posted to Facebook.")
		if not _network.pending():
			_button(c,"Continue with Facebook",_network.send.bind("begin",{}),_network.enabled()).name="FacebookConnect"
		_button(c,"Back",back)
		return
	if page=="friends":
		_friends()
	elif page=="cloud":
		var c:=_card("MANUAL BACKUP","Uploads your progress, nickname and settings. Restoring replaces local progress and restarts the game. Backups are tied to this game edition.")
		_button(c,"Download latest backup",_network.send.bind("load",{}))
		_button(c,"Save progress online",_warning.bind("save"))
		if _network.backup.has("data"):
			var data:Dictionary=_network.backup.data
			_text(c,"Backup   •   %d runs   •   ₹ %d" % [int(data.get("runs",0)),int(data.get("coins_wallet",0))])
			_button(c,"Restore backup",_warning.bind("restore"))
	else:
		var c:=_card("CONNECTED","Your friend code is "+_network.code+". You stay signed in until the game closes or your session expires.",true)
		_button(c,"Friends and rankings",_render.bind("friends"))
		_button(c,"Cloud backup",_render.bind("cloud"),not game._paused)
		_button(c,"Sign out",_network.send.bind("logout",{}))
		_button(_body,"Delete online account",_warning.bind("delete"))

func _cancel_login()->void:
	_network.forget()
	_render(page)

func _warning(action:String)->void:
	_render(page)
	_confirm=action
	var box:=_card("Confirm "+action,{"restore":"Replace your progress on this phone?","save":"Send your current progress and replace the online copy?","delete":"Remove your online backup, friends and scores? Local progress stays here."}[action],true)
	_body.move_child(box.get_parent(),0)
	_button(box,"Confirm",_confirmed)
	_button(box,"Cancel",back)

func _confirmed()->void:
	var action:=_confirm
	_confirm=""
	if action=="delete":
		_network.send("delete",{})
	elif action=="save":
		if int(game._progress_data.active_run)!=0 or game._paused: return
		_network.send("save",{"data":game._progress_data,"edition":_edition(),"revision":int(_network.backup.get("revision",0))})
	elif action=="restore":
		var saved:Dictionary=_network.backup.get("data",{})
		if game._paused or _network.backup.get("edition")!=_edition() or not game.ProgressStore._valid_payload(saved) or int(saved.active_run)!=0:
			_message("Incompatible or incomplete backup.")
			return
		if game._progress.commit(game.ProgressStore._normalize_payload(saved)):
			game._progress_data=game._progress.data
			game.get_tree().reload_current_scene()
			return
		_message("Restore failed. Check storage.")
		return
	_render(page)

func _edition()->String:
	return "journey" if game._progress_data.has("owned_boards") else "standard"

func _friends()->void:
	var c:=_card("YOUR CODE   /   "+_network.code,"Exchange a code with a friend. Only a friend code and your submitted score appear in rankings.")
	_field(c,"",10)
	_button(c,"Send request",func(): _network.send("request",{"code":_entry.text.strip_edges().to_upper()}))
	_button(c,"Refresh",_network.send.bind("social",{}))
	var social:=_network.standings
	for item in social.get("requests",[]):
		var request:=_card("Request from "+String(item))
		_button(request,"Accept",_network.send.bind("accept",{"code":item}))
		_button(request,"Decline",_network.send.bind("remove",{"code":item}))
	for item in social.get("friends",[]):
		var friend:=_card("Friend   •   "+String(item))
		_button(friend,"Remove",_network.send.bind("remove",{"code":item}))
	var scores:=_card("DAILY EXPRESS","Submitted scores are unverified. Post today's best under your friend code.")
	_button(scores,"Publish %d" % _p.best_daily,_network.send.bind("publish",{"score":_p.best_daily,"day":_p.day}),_p.best_daily>0)
	for category in ["global","circle"]:
		var board:=_card("Top 20" if category=="global" else "Your friends")
		for row in social.get(category,[]): _text(board,"%s     •     %d" % [row.code,row.score])
