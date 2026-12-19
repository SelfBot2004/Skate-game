extends SceneTree
## Closed scene assembly/entry verification; deliberately independent of ride,
## exact grade and collision ray gates. No public entry or map names added.
const LAB := "res://main.tscn"
const DOCK := "res://examples/map_assets/breakwater_practice.tscn"
const OLD_BEND := "res://examples/breakwater_r74/BreakwaterR74BendQA.tscn"
var checks := 0
var errors: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		errors.append(note)

func _wait() -> void:
	for _n in 4:
		await process_frame

func _count(node: Node, cls: String) -> int:
	return node.find_children("*",cls,true,false).size()

func _named(node: Node, label: String) -> Array[Node]:
	return node.find_children(label,"",true,false)

func _button(node: Node, label: String) -> Button:
	for child in node.find_children("*","Button",true,false):
		if child.text == label:
			return child
	return null

func _inventory(node: Node) -> Dictionary:
	return {
		"macro_colliders":_named(node,"MacroFormationCollision").size(),
		"architectures":_named(node,"R71Architecture").size()+_named(node,"Architecture").size(),
		"environments":_count(node,"WorldEnvironment"),
		"meshes":_count(node,"MeshInstance3D"),
		"static_bodies":_count(node,"StaticBody3D"),
		"rigid_bodies":_count(node,"RigidBody3D"),
		"cameras":_count(node,"Camera3D"),
		"hero_guard_preserved":_named(node,"BowlClosure").size(),
		"workshop_gate_preserved":_named(node,"LockedServiceGate").size(),
		"riders":_count(node,"CharacterBody3D")
	}

func _live_clean(node: Node, ids: PackedStringArray) -> bool:
	for id in ids:
		if not _named(node,id).is_empty():
			return false
	return true

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3 or args[1] not in ["district","standalone"]:
		printerr("Usage: -- res://candidate.tscn district|standalone NewLandmark AnotherLandmark ...")
		quit(2)
		return
	var scene_file := args[0]
	var district := args[1] == "district"
	var ids := PackedStringArray(args.slice(2))
	var baseline_mesh := load(OLD_BEND) as PackedScene
	var control := baseline_mesh.instantiate()
	root.add_child(control)
	await _wait()
	var before := _inventory(control)
	_check(before.macro_colliders == 1 and before.architectures == 1,"CP11 control must have one terrain and one architecture")
	for id in ids:
		_check(_named(control,id).is_empty(),"candidate feature already exists in CP11: "+id)
	control.queue_free()
	await _wait()
	_check(change_scene_to_file(scene_file) == OK,"new preview entry could not load")
	await _wait()
	if current_scene == null:
		quit(1)
		return
	var preview := current_scene
	var state := _inventory(preview)
	var status := str(preview.get_meta("status","")).to_lower()
	_check(status.contains("closed") or status.contains("held") or status.contains("not_approved_for_production"),"new preview has no explicit closed status")
	_check(state.riders==0,"preview should not start a rider")
	_check(state.rigid_bodies==0,"preview should not spawn movable physics objects")
	_check(state.environments <= 1,"only one world environment")
	if district:
		_check(state.macro_colliders==1 and state.architectures==1,"single macro and architecture ownership not preserved")
		_check(state.hero_guard_preserved==1 and state.workshop_gate_preserved==1,"previous H03 or Y04 guard missing")
		_check(state.meshes>=before.meshes,"district lost meshes")
	_check(preview.get_viewport().get_camera_3d() != null,"no rendered review camera")
	var named := {}
	for id in ids:
		var matches := _named(preview,id)
		_check(matches.size()==1,"expected one candidate feature "+id)
		if matches.size()==1:
			var n := matches[0]
			named[id]={"node":str(preview.get_path_to(n)),"meshes":int(n is MeshInstance3D)+_count(n,"MeshInstance3D"),"colliders":int(n is CollisionObject3D)+_count(n,"CollisionObject3D")}
			_check(named[id].meshes+named[id].colliders>0,"empty candidate feature "+id)
	ids.append_array(["R74Terrain","MacroFormationCollision","StageK316","WorkshopDressing","BendClosure"])
	_check(ProjectSettings.get_setting("application/run/main_scene")==LAB,"live project entry changed")
	_check(change_scene_to_file(LAB)==OK,"live entry failed")
	await _wait()
	var enter := _button(current_scene,"Dock practice")
	_check(enter!=null and current_scene.scene_file_path==LAB,"existing Ramp Lab dock access failed")
	_check(_live_clean(current_scene,ids),"private feature appeared in Ramp Lab")
	if enter != null:
		enter.pressed.emit()
		await _wait()
		_check(current_scene.scene_file_path==DOCK and current_scene.get("dock_practice")==true,"existing dock practice entry changed")
		_check(_live_clean(current_scene,ids),"private feature appeared in Dock practice")
		var back := _button(current_scene,"Ramp lab")
		_check(back!=null,"Ramp lab return button missing")
		if back!=null:
			back.pressed.emit()
			await _wait()
			_check(current_scene.scene_file_path==LAB,"failed live roundtrip")
	print(JSON.stringify({"checks":checks,"errors":errors,"candidate":scene_file,"candidate_nodes":named,"cp11_counts":before,"candidate_counts":state,"last_entry":current_scene.scene_file_path}))
	quit(0 if errors.is_empty() else 1)
