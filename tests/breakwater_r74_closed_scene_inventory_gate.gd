extends SceneTree
## Checks the private scene through Godot's actual scene entry point and verifies
## the public UI still performs its independent Ramp Lab / Dock practice loop.
const CLOSED := "res://examples/breakwater_r74/BreakwaterR74ClosedSectorsQA.tscn"
const LAB := "res://main.tscn"
const LIVE_DOCK := "res://examples/map_assets/breakwater_practice.tscn"
var issues: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		issues.append(detail)

func find_named(scene: Node, label: String) -> Array[Node]:
	return scene.find_children(label, "", true, false)

func single_parented(scene: Node, label: String, owner: Node) -> Node:
	var matches := find_named(scene, label)
	expect(matches.size() == 1, "expected exactly one " + label)
	if matches.size() != 1:
		return null
	expect(matches[0].get_parent() == owner, label + " outside expected terrain owner")
	return matches[0]

func collider_ready(node: Node) -> bool:
	if not node is StaticBody3D or (node.collision_layer & 1) == 0:
		return false
	for cs in node.find_children("*", "CollisionShape3D", false, false):
		if not cs.disabled and cs.shape != null:
			return true
	return false

func button_by_text(scene: Node, label: String) -> Button:
	for n in scene.find_children("*", "Button", true, false):
		if n.text == label:
			return n
	return null

func settle() -> void:
	for _n in 4:
		await process_frame

func run() -> void:
	var scene_path := CLOSED
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		scene_path = args[0]
	var load_error := change_scene_to_file(scene_path)
	expect(load_error == OK, "closed scene selectable by exact path")
	await settle()
	if load_error != OK or current_scene == null:
		print(JSON.stringify({"checks": checks, "issues": issues}))
		quit(1)
		return
	var closed := current_scene
	var terrain := closed.get_node_or_null("R74Terrain")
	expect(terrain != null and terrain.get("generated") == true, "only authority must generate")
	expect(terrain != null and terrain.get("survey_ok") == true, "survey preflight must accept both sectors")
	var macro := single_parented(closed, "MacroFormationCollision", terrain)
	var macro_view := single_parented(closed, "MacroFormation", terrain)
	var workshop := single_parented(closed, "WorkshopApronSurface", terrain)
	var approach := single_parented(closed, "VA_Y04HeldApproachSurface", terrain)
	expect(macro_view is MeshInstance3D and macro_view.mesh != null, "macro view missing")
	expect(collider_ready(macro), "macro collision missing")
	expect(collider_ready(workshop), "workshop collision missing")
	expect(collider_ready(approach), "approach collision missing")
	expect(find_named(closed, "Y04Terrain").is_empty(), "unexpected second terrain script")
	var world_envs := closed.find_children("*", "WorldEnvironment", true, false)
	var architecture := find_named(closed, "R71Architecture")
	var workshops := find_named(closed, "WorkshopDressing")
	var gate := closed.get_node_or_null("WorkshopDressing/LockedServiceGate")
	var closure := closed.get_node_or_null("StageK316/BowlClosure")
	expect(world_envs.size() == 1, "unexpected second world environment")
	expect(architecture.size() == 1 and architecture[0].get_parent() == closed, "missing/duplicated architecture owner")
	expect(find_named(closed, "Architecture").is_empty(), "unexpected duplicate standalone workshop architecture")
	expect(workshops.size() == 1 and workshops[0].get("installed") == true, "missing/duplicated workshop fit-out")
	expect(gate != null and gate.find_children("LockedGateLeaf*", "StaticBody3D", false, false).size() >= 2, "missing locked service leaves")
	expect(collider_ready(closure), "missing bowl closure")
	expect(closed.get_viewport().get_camera_3d() != null, "closed review has no active camera")
	expect(closed.find_children("*", "CharacterBody3D", true, false).is_empty(), "closed scene gained rider")
	var closed_counts := {
		"mesh_nodes": closed.find_children("*", "MeshInstance3D", true, false).size(),
		"static_bodies": closed.find_children("*", "StaticBody3D", true, false).size(),
		"review_cameras": closed.find_children("*", "Camera3D", true, false).size(),
		"macro_colliders": find_named(closed, "MacroFormationCollision").size()
	}
	expect(ProjectSettings.get_setting("application/run/main_scene") == LAB, "changed live project entry")
	expect(change_scene_to_file(LAB) == OK, "live entry scene load failed")
	await settle()
	var enter := button_by_text(current_scene, "Dock practice")
	expect(current_scene.scene_file_path == LAB and current_scene.get("dock_practice") == false, "wrong live entry")
	expect(enter != null, "missing Dock practice UI")
	expect(find_named(current_scene, "R74Terrain").is_empty(), "private district appears in live entry")
	if enter != null:
		enter.pressed.emit()
		await settle()
		expect(current_scene.scene_file_path == LIVE_DOCK and current_scene.get("dock_practice") == true, "live UI selects wrong dock")
		expect(find_named(current_scene, "R74Terrain").is_empty(), "private district appears in live practice")
		var go_back := button_by_text(current_scene, "Ramp lab")
		expect(go_back != null, "missing Ramp lab return UI")
		if go_back != null:
			go_back.pressed.emit()
			await settle()
			expect(current_scene.scene_file_path == LAB, "live return does not reach original lab")
	var result := {
		"checks": checks, "issues": issues, "closed_scene_counts": closed_counts,
		"entry_scene": ProjectSettings.get_setting("application/run/main_scene"),
		"roundtrip_final_scene": current_scene.scene_file_path
	}
	print(JSON.stringify(result))
	quit(0 if issues.is_empty() else 1)
