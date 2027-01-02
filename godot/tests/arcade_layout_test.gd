extends SceneTree
const Shell=preload("res://scenes/ui/arcade_shell.tscn")
const Hud=preload("res://scenes/ui/arcade_hud.tscn")
const Menu=preload("res://scripts/ui/arcade_menu.gd")
const Style=preload("res://scripts/ui/arcade_shell_theme.gd")
const Store=preload("res://scripts/save/progress_store.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const RosterV19=preload("res://scripts/world/character_roster_v19.gd")
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
var failures:=0
var checks:=0
var purchases:Array[String]=[]

func _initialize()->void:
	call_deferred("_run")

func require(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func _settle()->void:
	await process_frame
	await process_frame
	await process_frame

func _check_buttons(node:Node,left:float,right:float,context:String)->void:
	if node is BaseButton and node.is_visible_in_tree():
		var button:=node as BaseButton
		var rect:=button.get_global_rect()
		require(rect.size.x>=Style.u(48)-1 and rect.size.y>=Style.u(48)-1,context+" target "+String(button.name)+" "+str(rect.size))
		require(rect.position.x>=left-2.0 and rect.end.x<=right+2.0,context+" horizontal safe bounds "+String(button.name)+" "+str(rect))
	for child in node.get_children():
		if child is Control:
			_check_buttons(child,left,right,context)

func _run()->void:
	# Actual Android APIs are called by apply_safe_area on device; exercise same conversion with synthetic cutout geometries.
	var window:=Rect2i(0,0,1080,2400)
	var holes:Array[Rect2i]=[Rect2i(500,20,80,80)]
	var margins:=Style.safe_margins(Vector2(720,1600),window,window,holes)
	require(margins.y>=88 and margins.x==21 and margins.z==21,"top interior punchhole reserves nearest edge")
	var inset:=Style.safe_margins(Vector2(720,1600),window,Rect2i(0,110,1080,2230),holes)
	require(inset.y>=95 and inset.y<=96 and inset.w>=61 and inset.w<=62,"already excluded cutout does not apply twice; gesture inset retained")
	require(Style.minimum_touch_logical(Vector2(1080,2400),480)==96,"48dp at 480 dpi maps to 96 logical")
	root.content_scale_size=Vector2i(720,1280)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	require(Style.INK==Color("#143452") and Style.SKY==Color("#0EA5E9") and Style.GOLD==Color("#FACC15") and Style.PAPER==Color("#F8FAFC") and Style.GREEN==Color("#22C55E"),"V11 bright arcade semantic palette")
	var primary:=Style.button("RUN",true)
	require(primary.get_theme_color("font_color")==Style.INK,"emerald primary dark text")
	primary.free()
	var secondary:=Style.button("SETTINGS",false,"",Style.SKY)
	require(secondary.get_theme_color("font_color")==Style.INK,"bright cyan action navy text")
	secondary.free()
	var shell:=Shell.instantiate()
	var hud:=Hud.instantiate()
	var menu:=Menu.new()
	root.add_child(shell)
	root.add_child(hud)
	root.add_child(menu)
	menu.configure()
	menu.purchase_requested.connect(func(id:String): purchases.append(id))
	var data:=Store.defaults()
	data["coins_total"]=999999999
	data["coins_wallet"]=400
	data["best_score"]=999999999
	data["best_distance_m"]=99999999
	data["runs"]=999999
	data["skin_tokens"]=2
	for height in [1280,1440,1560,1600]:
		root.size=Vector2i(720,height)
		await _settle()
		menu.hide_screen(true)
		hud.hide()
		shell.show_home(999999999,999999999)
		shell.update_home(999999999,999999999,99,99)
		await _settle()
		var nav:=shell.get_node("SafeArea/Home/BottomNavigation") as GridContainer
		require(nav.columns==4 and nav.get_child_count()==4,"icon-first four-tab home nav at "+str(height))
		var home:Control=shell.get_node("SafeArea/Home")
		var run:Control=home.get_node("TapToRun")
		require(run.get_global_rect().end.y<=nav.get_global_rect().position.y,"run and nav do not overlap "+str(height))
		var inventory:=home.get_node("InventoryActions") as HBoxContainer
		var gifts:=inventory.get_node("Gifts") as Button
		require(gifts.size.x<home.size.x*.48 and inventory.get_global_rect().end.y<=run.get_global_rect().position.y,"compact gifts stay above primary CTA "+str(height))
		_check_buttons(shell,0,shell.size.x,"home "+str(height))
		shell.hide()
		hud.show()
		hud.update_run(999999999,2,999999999)
		hud.update_context(99999999,0,0,5)
		hud.update_magnet(9,12)
		hud.update_gear(2,1,0,12,3.5,0.0)
		await _settle()
		var top:Control=hud.get_node("SafeArea/TopRow")
		require(top.get_node("LeftStack").get_global_rect().end.x<=top.get_node("RightStack").get_global_rect().position.x+1,"HUD columns remain separate "+str(height))
		var gauge:Control=hud._gear_gauge
		require(gauge.get_global_rect().end.y<=hud.size.y and gauge.get_global_rect().end.x<hud.size.x*0.5,"gear circle stays inside bottom-left safe area "+str(height))
		require(gauge.get_global_rect().position.y>top.get_global_rect().end.y,"gear avoids top score/power telemetry "+str(height))
		_check_buttons(hud,0,hud.size.x,"HUD "+str(height))
		hud.hide()
		for page in (["characters","store","missions","records","map"] if Chapters.enabled() else ["characters","store","missions","records"]):
			menu.show_screen(page,data)
			await _settle()
			_check_buttons(menu,0,menu.size.x,page+" "+str(height))
			require(menu._body.get_global_rect().end.x<=menu.size.x+1.0,page+" scroll content fits horizontal screen")
			if page in ["characters","store"]:
				for label in menu.find_children("SkinStatus","Label",true,false):
					var status:=label as Label
					require(status.size.x>Style.u(80),page+" status has readable horizontal space")
					require(status.get_line_count()<=2,page+" status is at most two lines, not single-glyph wrapping")
				require(menu._scroll.scroll_vertical==0,page+" fresh navigation starts at top")

			if page=="characters":
				require(menu._preview_world.render_target_update_mode!=SubViewport.UPDATE_DISABLED and menu._preview_actor.visible,"preview live only on character page")
			else:
				require(menu._preview_world.render_target_update_mode==SubViewport.UPDATE_DISABLED,"preview parked on "+page)
		menu.hide_screen(true)
	# Real warmed GLBs, arrows and separate swipe strip.
	menu.show_screen("characters",data)
	await _settle()
	var original:String=menu._preview_id
	menu._browse_relative(1)
	require(menu._preview_id!=original and menu._preview_actor==menu._preview_actors[menu._preview_id],"Next runner selects actual prewarmed rig")
	menu._browse_relative(-1)
	require(menu._preview_id==original,"Previous runner reverses browse")
	var press:=InputEventScreenTouch.new()
	press.index=0
	press.pressed=true
	menu._on_carousel_input(press)
	var swipe:=InputEventScreenDrag.new()
	swipe.index=0
	swipe.relative=Vector2(-80,0)
	menu._on_carousel_input(swipe)
	press.pressed=false
	menu._on_carousel_input(press)
	require(menu._preview_id!=original,"Separate swipe strip navigates without hijacking model rotation")
	require(menu._preview_camera.current and menu._preview_camera.position.length()>0.0,"real preview fitted camera")
	menu.show_screen("store",data)
	await _settle()
	var paid_id:="r03" if RosterV19.verified_ready() else "metro"
	var target:=menu.find_child("SelectSkin_"+paid_id,true,false) as Button
	if RosterV19.verified_ready():
		require(target!=null and target.disabled,"new 5L offer blocks an insufficient earned wallet")
		data["coins_wallet"]=RosterV19.price(paid_id)
		menu.refresh(data)
		await _settle()
		target=menu.find_child("SelectSkin_"+paid_id,true,false) as Button
	require(target!=null and not target.disabled,"paid skin offer uses real balance")
	target.pressed.emit()
	require(menu._confirm_overlay.visible and purchases.is_empty(),"paid purchase asks before emitting transaction")
	require(menu.handle_back() and not menu._confirm_overlay.visible and purchases.is_empty(),"Android Back cancels transaction dialogue")
	target.pressed.emit()
	menu._confirm_accept_button.pressed.emit()
	menu._confirm_accept_button.pressed.emit()
	require(purchases==[paid_id],"confirmed purchase emits one request only; UI never debits wallet")
	require(menu._wallet.text==str(int(data["coins_wallet"])),"UI leaves wallet authoritative")
	menu.hide_screen(true)
	menu.queue_free()
	hud.queue_free()
	shell.queue_free()
	await process_frame
	print("ARCADE_LAYOUT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
