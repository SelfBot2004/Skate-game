extends "res://tests/diagnostics/w402_uphill_incoming_probe.gd"
func run() -> void:
	var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_FIXTURE")))
	observer_script=load("res://tests/diagnostics/w402_normal_load_generated.gd")
	if observer_script==null:quit(2);return
	host_axis=Vector2(-376.,130.)
	host_dir=Vector2(.02499219116020307,.9996876464081228)
	var rows:Array=[]
	for mode:String in ["stock","normal_load_default_snap","normal_load_min_snap_margin","normal_load_shallow_witness"]:
		OS.set_environment("E03_NORMAL_MODE",mode)
		observed=mode!="stock"
		active_host=Node3D.new()
		root.add_child(active_host)
		var terrain:Array=[]
		for f:Dictionary in fixture.native.baseline_macro_native_faces:
			if int(f.native_face_index) not in [19074,19075,19678,19679,19680,19681,19682]:terrain.append(f.xyz)
		terrain.append_array(fixture.candidate.retained_terrain_xyz)
		into_body("MacroFormationCollision",terrain,false)
		into_body("W402WideMouth",fixture.mouth.candidate_faces,false)
		for n: int in 4: await step()
		for speed:float in [1.10,2.20,3.30]:
			for inward:bool in [true,false]:
				var a:=Vector2(15.75,-6.82)
				var b:=Vector2(15.75,-2.18)
				var row:=await stop_case(a if inward else b,b if inward else a,speed,"wide")
				row["mode"]=mode
				row["inward"]=inward
				rows.append(row)
		active_host.queue_free()
		await step()
	var output:=FileAccess.open(OS.get_environment("W402_NORMAL_LOAD_REPORT"),FileAccess.WRITE)
	var report:Dictionary={"scope":"EXACT_LOCAL_W402_NORMAL_LOAD_DIAGNOSTICS_NOT_RUNTIME","fixed_hz":Engine.physics_ticks_per_second,"cases":rows,"all_strict_flags":failures}
	if output!=null:output.store_string(JSON.stringify(report))
	print("W402_NORMAL_LOAD_MODES ",JSON.stringify({"cases":rows.size(),"failed":failures.size(),"fixed_hz":Engine.physics_ticks_per_second}))
	quit(int(Engine.physics_ticks_per_second!=60))
