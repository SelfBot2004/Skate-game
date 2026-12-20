extends "res://tests/diagnostics/w402_uphill_incoming_probe.gd"
## Exact dyadic shifts in X/Z only. Shapes and worlds independently rebased.
const OFFSET := Vector3(-384.,0.,128.)
const FIXTURE_SHA := "1a6ebb353d4545ebbbb23979bb1b691d48125eed9ca949c8e05e982bdb8ed472"
const OLD_AXIS := Vector2(-376.,130.)
var shape_rebase := false
var world_rebase := false
var failures_geometry := 0
var checked_vertices := 0

func at(p:Vector2) -> Vector3:
	var authored := world(OLD_AXIS,host_dir,p.x,p.y,0.)
	return authored-OFFSET if world_rebase else authored

func into_body(nm:String,rows:Array,flat:bool) -> void:
	super.into_body(nm,rows,flat)
	var body := (active_host.get_node(nm) if nm=="MacroFormationCollision" else active_host.get_node(nm+"/Collision")) as StaticBody3D
	var shape := body.get_child(0).shape as ConcavePolygonShape3D
	var original := shape.get_faces()
	var shift := OFFSET if shape_rebase else Vector3.ZERO
	var world_shift := OFFSET if world_rebase else Vector3.ZERO
	var rebuilt := PackedVector3Array()
	for v:Vector3 in original:
		var v1:=v-shift
		rebuilt.append(v1)
		if (v1+(shift-world_shift))+world_shift != v: failures_geometry+=1
		checked_vertices+=1
	if shape_rebase:shape.set_faces(rebuilt)
	body.position=shift-world_shift

func run() -> void:
	var input := OS.get_environment("W402_WIDE_FIXTURE")
	if FileAccess.get_sha256(input)!=FIXTURE_SHA or FileAccess.get_sha256("res://scripts/rider.gd")!=STOCK_SHA or Engine.physics_ticks_per_second!=60:
		push_error("Unexpected fixture, rider or step")
		quit(2)
		return
	var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(input))
	host_dir=Vector2(.02499219116020307,.9996876464081228)
	var supports:Array=[]
	for f:Dictionary in fixture.native.baseline_macro_native_faces:
		if int(f.native_face_index) not in [19074,19075,19678,19679,19680,19681,19682]:supports.append(f.xyz)
	supports.append_array(fixture.candidate.retained_terrain_xyz)
	var report:Array=[]
	var invalid:Array=[]
	for geometry: bool in [false,true]:
		for planet:bool in [false,true]:
			shape_rebase=geometry
			world_rebase=planet
			host_axis=OLD_AXIS-Vector2(OFFSET.x,OFFSET.z) if planet else OLD_AXIS
			active_host=Node3D.new()
			root.add_child(active_host)
			into_body("MacroFormationCollision",supports,false)
			into_body("W402WideMouth",fixture.mouth.candidate_faces,false)
			for n:int in 4:await step()
			for speed:float in [1.1,2.2,3.3]:
				for inward:bool in [true,false]:
					var a:=Vector2(15.75,-6.82)
					var b:=Vector2(15.75,-2.18)
					var r:=await stop_case(a if inward else b,b if inward else a,speed,"wide")
					r.merge({"shape_rebase":geometry,"world_rebase":planet,"inward":inward})
					report.append(r)
					if not r.completed or not r.get("stockspeed_reached",false) or r.wall_frames!=0 or r.out_of_band_frames!=0 or not r.support_frames.has("MacroFormationCollision") or not r.support_frames.has("W402WideMouth"):
						invalid.append([geometry,planet,speed,inward])
			active_host.queue_free()
			await step()
	var failing: bool = failures_geometry>0 or not invalid.is_empty() or report[0].floor_losses!=7 or report[2].floor_losses!=9 or report[4].floor_losses!=6
	var payload := {"scope":"COMPACT_W402_COORDINATE_FRAME_FACTORIAL_DIAGNOSTIC_NO_FIX", "godot":Engine.get_version_info().string,"physics_hz":Engine.physics_ticks_per_second,"fixture_sha":FIXTURE_SHA,"stock_sha":STOCK_SHA,"exact_reprojected_vertex_checks":checked_vertices,"changed_vertices":failures_geometry,"invalid":invalid,"results":report}
	var output := FileAccess.open(OS.get_environment("W402_FRAME_REPORT"),FileAccess.WRITE)
	if output==null:
		quit(3)
		return
	output.store_string(JSON.stringify(payload))
	print("W402_FRAME ",JSON.stringify({"completed":report.size(),"invalid":invalid,"exact_reprojected_vertex_checks":checked_vertices,"changed_vertices":failures_geometry,"failed":failing}))
	quit(int(failing))
