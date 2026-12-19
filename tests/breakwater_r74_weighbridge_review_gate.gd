extends SceneTree
## Independent scene/entry and optional camera review. This is not a road
## surface ray/ride or stopping gate and never tests an open crossing.
const REVIEW := "res://examples/breakwater_r74/review/BreakwaterWeighbridgeReview.tscn"
const WEIGH :=  "res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn"
const N02_REVIEW := "res://examples/breakwater_r74/review/BreakwaterN02Review.tscn"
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
	for p in ["N02Carriageway","N02LeftKerb","N02RightKerb","N02TieInCaps","R74Terrain","H03Bowl","Y08WeighHardstand","Y08WeighDeck","B10EastLanding"]:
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
	check(district != null and district.scene_file_path==WEIGH,"wrong weighbridge district scene")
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
	check(terrain.get("weighbridge_installed")==true,"weighbridge terrain not installed")
	for id in ["Y08WeighHardstand","Y08WeighDeck","B10EastLanding"]:
		check(terrain.get_node_or_null(id)!=null,"native weighbridge component missing: "+id)
	var office := district.get_node_or_null("R71Architecture/B10") as Node3D
	check(office!=null and office.global_position.is_equal_approx(Vector3(-193.5,.874,157.0)),"B10 plan origin or floor drift")
	if office != null:
		check(not named(office,"ClosedPreviewDoor").is_empty(),"B10 missing held personnel door")
	var y08 := district.get_node_or_null("Y08ClosedYardHolds")
	check(y08!=null and y08.get("ready_held")==true,"Y08 enclosure absent or uninstalled")
	if y08 != null:
		check(y08.get("installed").size()==4,"four-sided enclosure expected")
		for p in ["Y08WestStaffVehicleDivider","Y08NorthClosedBoundary","Y08EastTerminal","Y08SouthServiceBoundary"]:
			var wall := y08.get_node_or_null(p) as StaticBody3D
			check(wall!=null and wall.find_children("*","CollisionShape3D",false,false).size()==1,"physical Y08 hold missing: "+p)
	check(district.has_node("B10StaffIsolationPlate/EnamelFace"),"real B10 staff notice plate missing")
	var finish := district.get_node_or_null("B10Y08Finish")
	check(finish!=null and finish.get("installed")==true,"final office/yard visual finish not installed")
	if finish!=null:
		check(finish.get("wall_count")>0,"brick wall finish did not bind")
		check(finish.get("disabled_lamps")==3,"weigh mast lenses not isolated")
	check(district.find_children("*","VehicleBody3D",true,false).is_empty(),"unexpected operational vehicle")
	var old := (load(N02_REVIEW) as PackedScene).instantiate()
	check(old.get("enable_weighbridge_station")==false,"old optional road viewer would gain a station")
	old.free()
	check(vp.get_camera_3d()==viewer.camera,"wrong active camera")
	check(viewer.controls.size()==11,"weighbridge should append one eleventh button")
	check(viewer.stations[9].name=="N02","older optional tab sequence changed")
	check(viewer.stations[10].name=="B10 / Y08","wrong optional tab")
	viewer.controls[10].pressed.emit()
	check(viewer.selected==10 and viewer.controls[10].button_pressed,"weighbridge tab not selected")
	check(viewer.panel_note.text.contains("No crossing") and viewer.panel_note.text.contains("through traffic"),"closure not stated in viewer")
	var frame := []
	for box: Rect2 in [Rect2(-202,151,44,13)]:
		for y in [0.9,4.9]:
			for x in [box.position.x,box.end.x]:
				for z in [box.position.y,box.end.y]:
					var at := Vector3(x,y,z)
					var pt: Vector2 = viewer.camera.unproject_position(at)
					frame.append([pt.x,pt.y])
					check(not viewer.camera.is_position_behind(at) and vp.get_visible_rect().grow(-12).has_point(pt),"office and yard not in camera frame: "+str(at))
	var shortcuts := InputEventKey.new()
	shortcuts.pressed=true
	shortcuts.keycode=KEY_E
	viewer._unhandled_key_input(shortcuts)
	check(viewer.selected==0,"E shortcut doesn't wrap to District")
	shortcuts.keycode=KEY_Q
	viewer._unhandled_key_input(shortcuts)
	check(viewer.selected==10,"Q shortcut doesn't wrap to Weighbridge")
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
	print(JSON.stringify({"checks":checks,"errors":errors,"frame_points_px":frame,"last_live_scene":current_scene.scene_file_path,"optional_stations":11}))
	quit(0 if errors.is_empty() else 1)
