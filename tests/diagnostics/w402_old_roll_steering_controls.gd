extends "res://tests/diagnostics/w402_uphill_incoming_probe.gd"
## Test-only feedback sign comparison, stock rider and old floor untouched.
func trial(direction:bool, feedback_is_fixed:bool) -> Dictionary:
	var a:=Vector2(11.50,.45) if direction else Vector2(18.65,.45)
	var b:=Vector2(18.65,.45) if direction else Vector2(11.50,.45)
	var pa:=at(a)
	var pb:=at(b)
	var heading:Vector3=(pb-pa).normalized()
	var r:=await make_rider(a,heading)
	if r==null:return {"pass":false,"no_spawn":true}
	var reports:= {"fixed":feedback_is_fixed,"direction":direction,"ground_losses":0,"off_swath":0,
		"walls":0,"peak_mps":0.0,"max_error_m":0.0,"complete":false,"ticks":0}
	for tick: int in range(1,901):
		var h:=r.global_position
		h.y=0.
		var distance:float=(pb-h).dot(heading)
		var v:=r.velocity.slide(Vector3.UP).length()
		if absf(distance)<=.10 and v<=.08:
			reports.complete=true
			break
		if distance<-.10:break
		var desired:=minf(2.2,sqrt(maxf(0.,6.2*(distance-.035))))
		r.throttle=clampf((desired-v)*1.7,-.88,.85)
		var error:float=(h-pa).dot(heading.cross(Vector3.UP))
		r.steer=clampf(error*.65*(1. if feedback_is_fixed else -1.),-.12,.12)
		await step()
		var t:=trace_at(r,tick)
		reports.ticks=tick
		reports.peak_mps=maxf(reports.peak_mps,float(t.stock_mps))
		reports.max_error_m=maxf(reports.max_error_m,absf(t.u-.45))
		reports.ground_losses+=int(not t.stock_floor)
		reports.walls+=int(t.stock_wall)
		reports.off_swath+=int(absf(t.u-.45)>=.5 or t.roof!="W402LowerFootwayPavement" or t.s<11.0 or t.s>19.3)
		if reports.off_swath>3:break
	reports.pass=reports.complete and reports.ground_losses==0 and reports.walls==0 and reports.off_swath==0 and reports.peak_mps>=2.2*.80
	floor_only_exclusions.erase(r.get_rid())
	r.queue_free()
	await step()
	return reports

func run() -> void:
	var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_OLD_ROLL_DECK")))
	if not original.actual_native_cut_matches or int(original.original_cut_quads)!=62:
		quit(2)
		return
	host_axis=Vector2(-376.,130.)
	host_dir=Vector2(.02499219116020307,.9996876464081228)
	active_host=Node3D.new()
	root.add_child(active_host)
	var triangles:Array=[]
	for f:Dictionary in original.triangles.Pavement:
		triangles.append([f.v[0].xyz,f.v[1].xyz,f.v[2].xyz])
	into_body("W402LowerFootwayPavement",triangles,false)
	for i: int in 4:await step()
	var rows:Array=[]
	for m:bool in [false,true]:
		for dir:bool in [false,true]:
			rows.append(await trial(dir,m))
	var pass_gate:bool=not rows[0].pass and not rows[1].pass and rows[2].pass and rows[3].pass
	print("W402_OLD_ROLL_STEERING ",JSON.stringify({"pass":pass_gate,"old_cut_exact":true,"pavement_faces":triangles.size(),"cases":rows}))
	quit(int(not pass_gate))
