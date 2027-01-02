extends Control
## A paused-world camera. The game renderer supplies the frame. Restore the
## exact prior view on Back and keep a bounded album in app-private storage.
const Style=preload("res://scripts/ui/arcade_shell_theme.gd")
const FOLDER:="user://track_photos"
const LIMIT:=12
var game:Node
var shell:Control
var framing:=false
var capturing:=false
var _prior:Transform3D
var _fov:=60.0
var _yaw:=0.0
var _safe:=MarginContainer.new()
var _preview:=TextureRect.new()
var _line:=Style.label("",16,Style.PAPER,HORIZONTAL_ALIGNMENT_CENTER)
var _controls:=VBoxContainer.new()
var _files:=PackedStringArray()
var _current:=0

func configure(owner:Node)->void:
	game=owner
	shell=game._ui_flow.shell
	name="TrackCamera"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_preview)
	_preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_safe)
	_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)
	_layout()
	var stack:=VBoxContainer.new()
	_safe.add_child(stack)
	_line.add_theme_stylebox_override("normal",Style.box(Style.INK,10,8))
	_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_line)
	stack.add_child(Style.spacer())
	stack.add_child(_controls)
	var enter:=Style.button("PHOTO MODE",false,"star",Style.NAVY_LIGHT)
	enter.name="PhotoMode"
	shell._settings_stack.add_child(enter)
	enter.pressed.connect(open)
	# Framing is restricted to a truly paused 3D chase. The album is
	# available from home settings even when no run has been played.
	shell._settings_stack.visibility_changed.connect(func():
		enter.text="PHOTO MODE" if game._paused and game._running else "PHOTO ALBUM")

func _layout()->void:
	Style.apply_safe_area(self,_safe)

func open()->void:
	if visible or not game._home_settings: return
	framing=game._paused and game._running
	_prior=game._camera.transform
	_fov=game._camera.fov
	_yaw=0.0
	_current=0
	_files=DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray()
	_files.sort()
	_files.reverse()
	shell.hide()
	show()
	move_to_front()
	_build()

func _build()->void:
	for c in _controls.get_children():
		_controls.remove_child(c)
		c.queue_free()
	_preview.visible=not framing
	_preview.texture=null
	var row:=HBoxContainer.new()
	_controls.add_child(row)
	if framing:
		_line.text="PHOTO MODE   •   Run paused"
		var zoom:=HSlider.new()
		zoom.min_value=32
		zoom.max_value=85
		zoom.value=game._camera.fov
		zoom.custom_minimum_size.y=Style.touch_target()
		zoom.value_changed.connect(func(degrees:float): game._camera.fov=degrees)
		_controls.add_child(zoom)
		_button(row,"Left",_rotate.bind(-12.0))
		_button(row,"Right",_rotate.bind(12.0))
		_button(row,"Save",_capture,true)
	else:
		_change(0)
		_button(row,"Previous",_change.bind(-1))
		_button(row,"Next",_change.bind(1))
	_button(_controls,"Back to settings",back)

func _button(parent:Control,label:String,action:Callable,primary:bool=false)->void:
	var b:=Style.button(label,primary)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)

func _rotate(by:float)->void:
	_yaw=clampf(_yaw+by,-72.0,72.0)
	var focus:Vector3=game._player.position+Vector3.UP
	var offset:Vector3=_prior.origin-focus
	game._camera.position=focus+offset.rotated(Vector3.UP,deg_to_rad(_yaw))
	game._camera.look_at(focus,Vector3.UP)

func _capture()->void:
	if not framing or capturing or not game._paused: return
	if DisplayServer.get_name()=="headless":
		_line.text="A display is required to save photos."
		return
	capturing=true
	_safe.hide()
	await RenderingServer.frame_post_draw
	_safe.show()
	capturing=false
	if game._app_backgrounded or not visible: return
	var frame:=get_viewport().get_texture().get_image()
	if frame==null or frame.is_empty() or DirAccess.make_dir_recursive_absolute(FOLDER)!=OK:
		_line.text="Could not capture. Check free space."
		return
	var path:="shot_%d.png" % int(Time.get_unix_time_from_system()*1000.0)
	if frame.save_png(FOLDER.path_join(path))!=OK:
		_line.text="Photo was not saved. Check free space."
		return
	_files.insert(0,path)
	if _files.size()>LIMIT:
		DirAccess.remove_absolute(FOLDER.path_join(_files[-1]))
		_files.resize(LIMIT)
	_line.text="Saved   •   Settings keeps your latest 12 photos"

func _change(by:int)->void:
	if _files.is_empty():
		_line.text="Pause a run and open Photo mode in Settings to save your first shot."
		return
	_current=posmod(_current+by,_files.size())
	var frame:=Image.load_from_file(FOLDER.path_join(_files[_current]))
	if frame==null:
		_line.text="Could not open photo."
		return
	_preview.texture=ImageTexture.create_from_image(frame)
	_line.text="ON THIS PHONE   •   %d / %d" % [_current+1,_files.size()]

func back()->void:
	if capturing: return
	if framing:
		game._camera.transform=_prior
		game._camera.fov=_fov
	_preview.texture=null
	hide()
	shell.show()
