extends RefCounted
## Opt-in measured frame telemetry. Fixed histogram, no per-frame log or heap growth.
var bins:=PackedInt32Array()
var frames:=0
var elapsed:=0.0
var over_33:=0
var max_draw_calls:=0
var max_primitives:=0
var peak_static_bytes:=0
var max_process_ms:=0.0
var max_physics_ms:=0.0
var enabled:=false
var measured_viewport:=RID()
var peak_render_cpu_ms:=0.0
var peak_render_gpu_ms:=0.0
func _init()->void:
	bins.resize(101)
	bins.fill(0)
func reset()->void:
	bins.fill(0)
	frames=0
	elapsed=0
	over_33=0
	max_draw_calls=0
	max_primitives=0
	peak_static_bytes=0
	max_process_ms=0
	max_physics_ms=0
	peak_render_cpu_ms=0
	peak_render_gpu_ms=0
func observe(dt:float)->void:
	if not enabled:
		return
	var ms:=dt*1000.0
	bins[clampi(int(ceil(ms)),0,100)]+=1
	frames+=1
	elapsed+=dt
	if ms>33.34:
		over_33+=1
	if frames%30==0:
		max_draw_calls=maxi(max_draw_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		max_primitives=maxi(max_primitives,int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		peak_static_bytes=maxi(peak_static_bytes,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		max_process_ms=maxf(max_process_ms,Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
		max_physics_ms=maxf(max_physics_ms,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
		if measured_viewport.is_valid():
			peak_render_cpu_ms=maxf(peak_render_cpu_ms,RenderingServer.viewport_get_measured_render_time_cpu(measured_viewport))
			peak_render_gpu_ms=maxf(peak_render_gpu_ms,RenderingServer.viewport_get_measured_render_time_gpu(measured_viewport))
func percentile(p:float)->int:
	var threshold:=maxi(1,int(ceil(frames*p)))
	var count:=0
	for i in range(bins.size()):
		count+=bins[i]
		if count>=threshold:
			return i
	return 100 if frames>0 else 0
func report()->String:
	return "FRAME_BUDGET frames=%d seconds=%.2f fps=%.2f p95_1ms_bucket_capped100=%d p99_1ms_bucket_capped100=%d over33=%d peak_draws=%d peak_primitives=%d static_bytes=%d peak_process_ms=%.2f peak_physics_ms=%.2f render_cpu_ms=%.2f render_gpu_ms=%.2f" % [frames,elapsed,frames/maxf(0.001,elapsed),percentile(.95),percentile(.99),over_33,max_draw_calls,max_primitives,peak_static_bytes,max_process_ms,max_physics_ms,peak_render_cpu_ms,peak_render_gpu_ms]
