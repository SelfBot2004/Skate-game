extends SceneTree

const OLD := preload("res://examples/breakwater_r74/review/BreakwaterP75RoadReview.tscn")
const NEW := "res://examples/breakwater_r74/review/BreakwaterN02EastReview.tscn"
const CANDIDATE := "res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn"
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
	return current_scene.find_children("N02EastCarriageway","",true,false).is_empty() and current_scene.find_children("P75StaffCourtID","",true,false).is_empty() and current_scene.find_children("R74Terrain","",true,false).is_empty()

func run() -> void:
	var vp := SubViewport.new()
	vp.size=Vector2i(1400,800)
	vp.world_3d=World3D.new()
	root.add_child(vp)
	var old := OLD.instantiate()
	vp.add_child(old)
	await settle()
	check(old.stations.size()==15 and old.east_road_surface_paths.is_empty(),"existing P75 viewer changed")
	var earlier: Array=old.stations.duplicate(true)
	old.free()
	var res:=load(NEW) as PackedScene
	if res==null:
		quit(2); return
	var review:=res.instantiate()
	vp.add_child(review)
	for i in 8: await physics_frame
	check(review.stations.size()==16 and review.controls.size()==16,"expected exactly one appended review stop")
	check(review.stations.slice(0,15)==earlier,"old camera stations changed")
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
	var id:=scene.get_node_or_null("P75StaffCourtID")
	check(id!=null and id.get("installed")==true,"prior real P75 marker no longer mounts")
	review.controls[14].pressed.emit()
	var marker:Vector3=id.global_position if id!=null else Vector3.ZERO
	if id!=null and id.get("plate") is Node3D:
		marker=id.get("plate").global_position
	check(not review.camera.is_position_behind(marker) and vp.get_visible_rect().grow(-20).has_point(review.camera.unproject_position(marker)),"P75 court marker no longer in inherited view")
	review.controls[15].pressed.emit()
	check(review.selected==15 and review.stations[15].name=="N02 East","appended control does not work")
	check(review.panel_note.text.contains("Closed") and review.panel_note.text.contains("traffic"),"viewer omits closure")
	var pixels:Array=[]
	for path:NodePath in review.east_road_surface_paths:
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
	check(review.selected==15,"Q did not wrap to N02 East")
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
	print(JSON.stringify({"checks":checks,"errors":errors,"review_stations":16,"actual_frame_samples":pixels}))
	quit(0 if errors.is_empty() else 1)
