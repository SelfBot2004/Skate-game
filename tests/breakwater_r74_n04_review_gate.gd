extends SceneTree

const OLD := preload("res://examples/breakwater_r74/review/BreakwaterN03Review.tscn")
const NEW := "res://examples/breakwater_r74/review/BreakwaterN04Review.tscn"
const CANDIDATE := "res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"
var checks := 0
var errors: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(p:bool,why:String) -> void:
	checks+=1
	if not p: errors.append(why)

func settle(n:=4) -> void:
	for i in n:
		await process_frame

func click(n:Node,caption:String) -> bool:
	for b:Button in n.find_children("*","Button",true,false):
		if b.text==caption:
			b.pressed.emit()
			return true
	return false

func live_unchanged() -> bool:
	return current_scene.find_children("N04Arm*Carriageway","",true,false).is_empty() and current_scene.find_children("N03Arm*Carriageway","",true,false).is_empty() and current_scene.find_children("E02*Carriageway","",true,false).is_empty() and current_scene.find_children("N02EastCarriageway","",true,false).is_empty() and current_scene.find_children("P75StaffCourtID","",true,false).is_empty() and current_scene.find_children("R74Terrain","",true,false).is_empty()

func run() -> void:
	var vp := SubViewport.new()
	vp.size=Vector2i(1400,800)
	vp.world_3d=World3D.new()
	root.add_child(vp)
	var old := OLD.instantiate()
	vp.add_child(old)
	await settle()
	check(old.stations.size()==18 and old.basin_road_surface_paths.is_empty(),"existing N03 viewer changed")
	var earlier: Array=old.stations.duplicate(true)
	old.free()
	var res:=load(NEW) as PackedScene
	if res==null:
		quit(2); return
	var review:=res.instantiate()
	vp.add_child(review)
	for i in 8: await physics_frame
	check(review.stations.size()==19 and review.controls.size()==19,"expected exactly one appended review stop")
	check(review.stations.slice(0,18)==earlier,"old camera stations changed")
	check(review.camera==vp.get_camera_3d(),"wrong review camera owner")
	var scene:=review.produced_district as Node3D
	check(scene.scene_file_path==CANDIDATE,"incorrect canonical asset")
	check(scene.find_children("*","CharacterBody3D",true,false).is_empty(),"unexpected playable rider in held candidate")
	var art:=scene.get_node_or_null("N02EastUtilityArt")
	check(art!=null and int(art.get("pieces"))>=2,"native flush utility art not installed")
	var lamp:=scene.get_node_or_null("N02EastHeldLamp")
	check(lamp!=null and not lamp.find_children("*","MeshInstance3D",true,false).is_empty(),"passive east lamp not installed")
	var guards:=scene.get_node_or_null("N02EastRoadHolds")
	check(guards!=null and guards.find_children("*","StaticBody3D",true,false).size()==2,"two actual terminal holds expected")
	var terrain:=scene.get_node_or_null("R74Terrain")
	check(terrain!=null and terrain.get("e02_installed")==true,"new E02 formation missing")
	if terrain!=null:
		var spans: Variant=terrain.get("e02_spans")
		check(spans is Array and spans.size()==2,"both E02 paving sections required")
		if spans is Array and spans.size()==2:
			check(spans[0].y<spans[1].x and spans[0].x>=52.-.01 and spans[1].y<146.,"real gap at WST15 or terminal extents drifted")
	var e02_guards:=scene.get_node_or_null("E02ClosedRoadHolds")
	check(e02_guards!=null and e02_guards.find_children("*","StaticBody3D",true,false).size()==4,"expected four real E02 terminal guard bodies")
	check(terrain!=null and terrain.get("n03_installed")==true,"new N03 formation missing")
	if terrain!=null:
		var spans: Variant=terrain.get("n03_spans")
		check(spans is Array and spans==[Vector2(42,107),Vector2(118,132),Vector2(195,247),Vector2(348,384),Vector2(429,496)],"expected exact five approved N03 road sections")
		if spans is Array and spans.size()==5:
			for i in range(1,5):
				check(spans[i-1].y+2.50<spans[i].x,"native N03 cap closes held gap")
	var held:=scene.get_node_or_null("NetworkRoadHolds")
	check(held!=null and held.get("closed_ready")==true and held.find_children("*","StaticBody3D",true,false).size()==10,"ten actual N03 barrier bodies required")
	check(terrain!=null and terrain.get("n04_installed")==true,"new N04 formation missing")
	if terrain!=null:
		var spans: Variant=terrain.get("n04_spans")
		check(spans is Array and spans==[Vector2(17,26),Vector2(35,65),Vector2(76,110),Vector2(139,165)],"expected exact four approved N04 road sections")
		if spans is Array and spans.size()==4:
			for i in range(1,4):
				check(spans[i-1].y+2.50<spans[i].x,"native N04 cap closes held gap")
	var basin_guard:=scene.get_node_or_null("N04BasinHolds")
	check(basin_guard!=null and basin_guard.get("closed_ready")==true and basin_guard.find_children("*","StaticBody3D",true,false).size()==8,"eight actual N04 terminal guards required")
	check(scene.find_children("LockedServiceGate","",true,false).size()==1,"previous Y04 locked service gate missing")
	var id:=scene.get_node_or_null("P75StaffCourtID")
	check(id!=null and id.get("installed")==true,"prior real P75 marker no longer mounts")
	review.controls[14].pressed.emit()
	var marker:Vector3=id.global_position if id!=null else Vector3.ZERO
	if id!=null and id.get("plate") is Node3D:
		marker=id.get("plate").global_position
	check(not review.camera.is_position_behind(marker) and vp.get_visible_rect().grow(-20).has_point(review.camera.unproject_position(marker)),"P75 court marker no longer in inherited view")
	if review.controls.size()<19:
		print(JSON.stringify({"checks":checks,"errors":errors,"review_stations":review.controls.size()}))
		quit(1); return
	review.controls[18].pressed.emit()
	check(review.selected==18 and review.stations[18].name=="N04","appended control does not work")
	check(review.panel_note.text.contains("Closed") and review.panel_note.text.contains("No connection"),"viewer omits closure")
	var pixels:Array=[]
	for path:NodePath in review.basin_road_surface_paths:
		var mesh_node:=scene.get_node_or_null(path) as MeshInstance3D
		check(mesh_node!=null and mesh_node.mesh!=null,"missing road-owning mesh "+str(path))
		if mesh_node==null or mesh_node.mesh==null: continue
		var b:=mesh_node.global_transform*mesh_node.get_aabb()
		for x in [b.position.x,b.end.x]:
			for z in [b.position.z,b.end.z]:
				var p:=Vector3(x,b.get_center().y,z)
				var uv:Vector2=review.camera.unproject_position(p)
				pixels.append([uv.x,uv.y])
				check(not review.camera.is_position_behind(p) and vp.get_visible_rect().grow(-20).has_point(uv),"camera clips native road "+str(path))
	var k:=InputEventKey.new()
	k.pressed=true
	k.keycode=KEY_E
	review._unhandled_key_input(k)
	check(review.selected==0,"E did not wrap to District")
	k.keycode=KEY_Q
	review._unhandled_key_input(k)
	check(review.selected==18,"Q did not wrap to N04")
	vp.queue_free()
	await settle()
	check(ProjectSettings.get_setting("application/run/main_scene")=="res://main.tscn","main scene redirected")
	check(change_scene_to_file("res://main.tscn")==OK,"Ramp Lab launch failed")
	await settle()
	check(live_unchanged(),"private candidate leaked into Ramp Lab")
	check(click(current_scene,"Dock practice"),"public Dock practice button missing")
	await settle()
	check(current_scene.scene_file_path=="res://examples/map_assets/breakwater_practice.tscn" and live_unchanged(),"actual Dock practice redirected")
	check(click(current_scene,"Ramp lab"),"return to lab button missing")
	await settle()
	check(current_scene.scene_file_path=="res://main.tscn" and live_unchanged(),"actual return to Ramp Lab failed")
	print(JSON.stringify({"checks":checks,"errors":errors,"review_stations":19,"actual_frame_sample_count":pixels.size()}))
	quit(0 if errors.is_empty() else 1)
