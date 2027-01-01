extends Node3D
## Visual-only spring, camera impulse and six pre-warmed foot-contact emitters.
## The deterministic motor and collision volumes are never modified.
var bank:=0.0
var bank_velocity:=0.0
var _camera_impulse:=0.0
var _phase:=0.0
var _clock:=0.0
var _emitters:Array[GPUParticles3D]=[]
var _busy:=PackedFloat32Array()
var _cursor:=0
var dust_events:=0
var landing_events:=0
func set_quality(preset:String)->void:
	for emitter in _emitters:
		emitter.amount=3 if preset=="low" else (8 if preset=="high" else 6)
func configure(enable_particles:bool)->void:
	if not enable_particles:
		return
	var tex:=Image.create(32,32,false,Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var r:float=(Vector2(x,y)/15.5-Vector2.ONE).length()
			tex.set_pixel(x,y,Color(1,1,1,(1.0-smoothstep(.05,1.0,r))*.75))
	var draw:=StandardMaterial3D.new()
	draw.albedo_texture=ImageTexture.create_from_image(tex)
	draw.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	draw.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	draw.vertex_color_use_as_albedo=true
	var quad:=QuadMesh.new()
	quad.size=Vector2(.42,.42)
	quad.material=draw
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color(.76,.67,.53,.30),Color(.62,.53,.40,0)])
	var ramp:=GradientTexture1D.new()
	ramp.gradient=gradient
	var pm:=ParticleProcessMaterial.new()
	pm.direction=Vector3(0,.23,1)
	pm.spread=35
	pm.initial_velocity_min=.65
	pm.initial_velocity_max=1.65
	pm.gravity=Vector3(0,-1.8,0)
	pm.scale_min=.25
	pm.scale_max=.66
	pm.color_ramp=ramp
	for i in range(6):
		var p:=GPUParticles3D.new()
		p.name="FootDust%d"%i
		p.emitting=false
		p.one_shot=true
		p.amount=6
		p.lifetime=.30
		p.explosiveness=1.0
		p.fixed_fps=30
		p.local_coords=false
		p.visibility_aabb=AABB(Vector3(-2,-1,-2),Vector3(4,2,5))
		p.process_material=pm
		p.draw_passes=1
		p.draw_pass_1=quad
		p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_emitters.append(p)
		_busy.append(0)
func reset()->void:
	bank=0
	bank_velocity=0
	_camera_impulse=0
	_phase=0
	_clock=0
	_cursor=0
	dust_events=0
	landing_events=0
	_busy.fill(0)
	for p in _emitters:
		p.emitting=false
func tick(dt:float,lateral:float,speed:float,grounded:bool,sliding:bool,landing:float)->void:
	_clock+=dt
	var target:=0.0 if sliding else deg_to_rad(18.0)*clampf(lateral/25.0,-1.0,1.0)
	var omega:=22.0
	var error:=bank-target
	var b:=bank_velocity+omega*error
	var decay:=exp(-omega*dt)
	bank=target+(error+b*dt)*decay
	bank_velocity=(bank_velocity-omega*b*dt)*decay
	if landing>0:
		landing_events+=1
		_camera_impulse=maxf(_camera_impulse,clampf(landing/10.0,0.0,1.0))
	_camera_impulse*=exp(-12.0*dt)
	_phase=fposmod(_phase+dt*lerpf(7.0,14.0,clampf(speed/36.0,0.0,1.0)),TAU)
func camera_offset(speed:float,grounded:bool,hit:float)->Vector3:
	var s:=clampf(speed/36.0,0.0,1.0)
	var shake:=maxf(_camera_impulse,hit)
	return Vector3(cos(_phase*2.0)*shake*.024,(sin(_phase)*.012*s if grounded else 0.0)+sin(_phase*3.0)*shake*.042,0)
func target_fov(speed:float)->float:
	return lerpf(60.0,86.0,smoothstep(22.0,36.0,speed))
func foot_plant(pos:Vector3,grounded:bool,dusty:bool)->void:
	if not grounded or not dusty or _emitters.is_empty():
		return
	for attempt in range(_emitters.size()):
		var i:=(_cursor+attempt)%_emitters.size()
		if _clock<_busy[i]:
			continue
		var p:=_emitters[i]
		p.global_position=pos
		p.restart()
		p.emitting=true
		_busy[i]=_clock+p.lifetime+.08
		_cursor=(i+1)%_emitters.size()
		dust_events+=1
		return
