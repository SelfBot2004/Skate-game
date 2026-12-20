extends "res://tests/w402_wide_held_stock.gd"
var observer_script: GDScript
var observed := false
var local_profile := ""
var kinematics: Array = []

func into_body(nm:String,rows:Array,flat:bool) -> void:
	var points:=PackedVector3Array()
	for f: Array in rows:
		var a:=row_vec(f[0])
		var b:=row_vec(f[1])
		var c:=row_vec(f[2])
		if flat:a.y=.975;b.y=.975;c.y=.975
		if local_profile.begins_with("plane_"):
			var angle:float=.030 if local_profile=="plane_3_percent" else .051
			a.y=.975+(su(a).y+6.82)*angle
			b.y=.975+(su(b).y+6.82)*angle
			c.y=.975+(su(c).y+6.82)*angle
		if (c-a).cross(b-a).y < 0.:
			points.append_array([a,c,b])
		else:
			points.append_array([a,b,c])
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(points)
	var support:=StaticBody3D.new()
	var solid:=CollisionShape3D.new()
	solid.shape=shape
	if nm=="MacroFormationCollision":
		support.name=nm
		active_host.add_child(support)
	else:
		var parent:=Node3D.new()
		parent.name=nm
		support.name="Collision"
		active_host.add_child(parent)
		parent.add_child(support)
	support.add_child(solid)

func make_rider(p:Vector2,direction:Vector3) -> SkateRider:
	if not observed:
		return await super.make_rider(p,direction)
	var v:=at(p)
	var floor_hit:=ground([v.x,v.z])
	if floor_hit.is_empty():return null
	var r:SkateRider=observer_script.new()
	r.heading=direction
	active_host.add_child(r)
	floor_only_exclusions.append(r.get_rid())
	r.global_position=floor_hit.position+Vector3.UP*.302
	for i: int in 24: await step()
	return r

func trace_at(r:SkateRider,tick:int) -> Dictionary:
	var q:Dictionary=super.trace_at(r,tick)
	kinematics.append([r.global_position,r.velocity,r.heading,r.is_on_floor(),r.is_on_wall(),r.landings])
	if observed and r.has_meta("w402_probe"):
		q["observer"]=r.get_meta("w402_probe")
	return q

func run() -> void:
	var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_FIXTURE")))
	observer_script=load(OS.get_environment("W402_INCOMING_OBSERVER"))
	if observer_script==null:
		push_error("Missing portable generated rider observer")
		quit(2)
		return
	host_axis=Vector2(-376.,130.)
	host_dir=Vector2(.02499219116020307,.9996876464081228)
	var report:Array=[]
	var parity_faults:Array=[]
	var gate_failures:Array=[]
	var profiles:Array[String]=["native_exact","flat_same_xz"]
	if OS.get_environment("W402_CREST_PLANE_CONTROL")=="1":
		profiles=["plane_3_percent","plane_5_1_percent"]
	for scenario: String in profiles:
		local_profile=scenario
		var flat:bool=scenario=="flat_same_xz"
		active_host=Node3D.new()
		root.add_child(active_host)
		var terrain:Array=[]
		for f:Dictionary in fixture.native.baseline_macro_native_faces:
			if int(f.native_face_index) not in [19074,19075,19678,19679,19680,19681,19682]:terrain.append(f.xyz)
		terrain.append_array(fixture.candidate.retained_terrain_xyz)
		into_body("MacroFormationCollision",terrain,flat)
		into_body("W402WideMouth",fixture.mouth.candidate_faces,flat)
		for n: int in 4: await step()
		for speed:float in [1.10,2.20,3.30]:
			for inward:bool in [true,false]:
				var a:=Vector2(15.75,-6.82)
				var b:=Vector2(15.75,-2.18)
				var control:Array=[]
				for mode:bool in [false,true]:
					observed=mode
					kinematics.clear()
					var row:=await stop_case(a if inward else b,b if inward else a,speed,"wide")
					row["profile"]=local_profile
					row["inward"]=inward
					row["observed"]=observed
					report.append(row)
					if observed:
						if control!=kinematics:parity_faults.append([local_profile,speed,inward,control.size(),kinematics.size()])
					else:control=kinematics.duplicate(true)
		active_host.queue_free()
		await step()
	var strict_unchanged:bool=FileAccess.get_sha256("res://scripts/rider.gd")==STOCK_SHA and Engine.physics_ticks_per_second==60
	var payload:Dictionary={"scope":"LOCAL_EXACT_NATIVE_W402_CONTACT_DIAGNOSTICS_NO_STOCK_FIX",
	  "original_rider_sha":STOCK_SHA,"physics_hz":Engine.physics_ticks_per_second,"original_unchanged":strict_unchanged,
	  "instrumented_kinematics_match_stock":parity_faults.is_empty(),"parity_faults":parity_faults,
	  "strict_existing_gate_failures":failures,"cases":report}
	var out:=FileAccess.open(OS.get_environment("W402_INCOMING_REPORT"),FileAccess.WRITE)
	if out!=null:out.store_string(JSON.stringify(payload))
	var observed_flags:=0
	for row:Dictionary in report:
		if row.observed:observed_flags+=row.floor_losses
	print("W402_INCOMING_RUN ",JSON.stringify({"count":report.size(),"observed_floor_losses":observed_flags,"parity_faults":parity_faults,"stock_sha_verified":strict_unchanged}))
	quit(int(not strict_unchanged or not parity_faults.is_empty()))
