extends SceneTree
## Independent scene/entry and optional camera review. This is not a road
## surface ray/ride or stopping gate and never tests an open crossing.
const REVIEW := "res://examples/breakwater_r74/review/BreakwaterN02Review.tscn"
const N02 := "res://examples/breakwater_r74/BreakwaterR74N02QA.tscn"
const WHOLE := "res://examples/breakwater_r74/review/BreakwaterWholeDistrictReview.tscn"
const LAB := "res://main.tscn"
const DOCK := "res://examples/map_assets/breakwater_practice.tscn"
var checks := 0
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, error: String) -> void:
	checks+=1
	if not ok:
		errors.append(error)

func named(n: Node,id: String) -> Array[Node]:
	return n.find_children(id,"",true,false)

func click(n: Node,caption: String) -> bool:
	for b in n.find_children("*","Button",true,false):
		if b.text==caption:
			b.pressed.emit()
			return true
	return false

func settle() -> void:
	for j in 4:
		await process_frame

func private_absent(s: Node) -> bool:
	for p in ["N02Carriageway","N02LeftKerb","N02RightKerb","N02TieInCaps","R74Terrain","H03Bowl"]:
		if not named(s,p).is_empty():
			return false
	return true

func run() -> void:
	var resource := load(REVIEW) as PackedScene
	if resource == null:
		quit(2)
		return
	var vp := SubViewport.new()
	vp.size=Vector2i(1280,720)
	vp.world_3d=World3D.new()
	root.add_child(vp)
	var viewer := resource.instantiate()
	vp.add_child(viewer)
	await settle()
	var district := viewer.produced_district as Node3D
	check(district != null and district.scene_file_path==N02,"wrong district scene")
	check(str(district.get_meta("status","")).contains("CLOSED") or str(district.get_meta("status","")).contains("HELD"),"unlabelled road review scope")
	check(named(district,"MacroFormationCollision").size()==1 and named(district,"R71Architecture").size()==1,"duplicated macro or architecture")
	check(district.find_children("*","WorldEnvironment",true,false).size()==1,"duplicated environment")
	check(district.find_children("*","CharacterBody3D",true,false).is_empty(),"unexpected native rider")
	check(named(district,"N02EndStop").size()==1 and named(district,"BendClosure").size()==1,"old bend barrier missing")
	check(named(district,"LockedServiceGate").size()==1 and named(district,"H03ClosedPerimeter").size()==1,"previous workshop or bowl hold missing")
	var furniture := district.get_node_or_null("N02HeldFurniture")
	check(furniture!=null,"held service light group missing")
	if furniture != null:
		for t in 6:
			await physics_frame
		check(furniture.get("installed")==true and furniture.get("assets").size()==2, "missing/duplicate held service lights")
	var holds := district.get_node_or_null("N02ClosedProtections")
	check(holds!=null,"road terminal and crossing hold group missing")
	if holds != null:
		check(holds.get("generated")==true and holds.get("installed").size()==6,"closed terminals and crossing holds missing")
	var terrain := district.get_node_or_null("R74Terrain")
	check(terrain != null and terrain.get("n02_installed")==true,"native N02 not installed")
	var road := terrain.get_node_or_null("N02Carriageway") as MeshInstance3D
	check(road!=null and road.mesh!=null,"new carriageway missing")
	for id in ["N02LeftKerb","N02RightKerb","N02LeftFootway","N02RightFootway","N02LeftFeather","N02RightFeather","N02TieInCaps"]:
		check(terrain.get_node_or_null(id)!=null,"road component missing: "+id)
	check(vp.get_camera_3d()==viewer.camera,"wrong active camera")
	check(viewer.controls.size()==10,"N02 should append one tenth button")
	check(viewer.stations[9].name=="N02","wrong optional tab")
	viewer.controls[9].pressed.emit()
	check(viewer.selected==9 and viewer.controls[9].button_pressed,"N02 tab not selected")
	check(viewer.panel_note.text.contains("PC12") and viewer.panel_note.text.contains("closed"),"closure not stated in viewer")
	var frame := []
	if road!=null:
		var bb := road.get_aabb()
		for x in [bb.position.x,bb.end.x]:
			for z in [bb.position.z,bb.end.z]:
				var at := road.to_global(Vector3(x,bb.get_center().y,z))
				var pt: Vector2 = viewer.camera.unproject_position(at)
				frame.append([pt.x,pt.y])
				check(not viewer.camera.is_position_behind(at) and vp.get_visible_rect().grow(-12).has_point(pt),"road bounds not in camera frame: "+str(at))
	var shortcuts := InputEventKey.new()
	shortcuts.pressed=true
	shortcuts.keycode=KEY_E
	viewer._unhandled_key_input(shortcuts)
	check(viewer.selected==0,"E shortcut doesn't wrap after N02")
	shortcuts.keycode=KEY_Q
	viewer._unhandled_key_input(shortcuts)
	check(viewer.selected==9,"Q shortcut doesn't wrap to N02")
	vp.queue_free()
	await settle()
	check(ProjectSettings.get_setting("application/run/main_scene")==LAB,"main project redirected to QA")
	check(change_scene_to_file(LAB)==OK,"Ramp Lab launch failed")
	await settle()
	check(private_absent(current_scene),"private terrain in Ramp Lab")
	check(click(current_scene,"Dock practice"),"existing Dock practice button missing")
	await settle()
	check(current_scene.scene_file_path==DOCK and private_absent(current_scene),"live Dock practice redirected")
	check(click(current_scene,"Ramp lab"),"existing return button missing")
	await settle()
	check(current_scene.scene_file_path==LAB and private_absent(current_scene),"return to Ramp Lab failed")
	print(JSON.stringify({"checks":checks,"errors":errors,"frame_points_px":frame,"last_live_scene":current_scene.scene_file_path,"optional_stations":10}))
	quit(0 if errors.is_empty() else 1)
