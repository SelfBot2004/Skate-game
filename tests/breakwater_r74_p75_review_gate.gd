extends SceneTree
const REVIEW := preload("res://examples/breakwater_r74/review/BreakwaterP75RoadReview.tscn")
const PREV := preload("res://examples/breakwater_r74/review/BreakwaterWeighbridgeDetailReview.tscn")

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var vp:=SubViewport.new()
	vp.size=Vector2i(1400,800)
	vp.world_3d=World3D.new()
	root.add_child(vp)
	var prior:=PREV.instantiate()
	vp.add_child(prior)
	await process_frame
	var before:=int(prior.stations.size())
	prior.free()
	var viewer:=REVIEW.instantiate()
	vp.add_child(viewer)
	for i in 9:
		await physics_frame
		await process_frame
	var check:bool=before==13 and viewer.stations.size()==15
	if not check:
		printerr("P75 close review scene did not build all prior and new stations")
		quit(1)
		return
	var model:=viewer.produced_district as Node3D
	var terrain:=model.get_node("R74Terrain")
	var east:Vector3=terrain.p75_road_center_at(280.)
	var west:Vector3=terrain.p75_road_center_at(220.)
	var scans:Array=[]
	for case: Array in [[13,west],[13,east],[14,Vector3(-57.,.35,129.)]]:
		viewer.select_stop(case[0])
		await process_frame
		var pos:Vector2=viewer.camera.unproject_position(case[1])
		check = check and not viewer.camera.is_position_behind(case[1]) and Rect2(25,25,1350,750).has_point(pos)
		scans.append([case[0],str(pos)])
	check=check and model.find_children("*","CharacterBody3D",true,false).is_empty()
	print("P75_REVIEW ",JSON.stringify({"passed":check,"preceding_stations":before,"current_stations":viewer.stations.size(),"anchors":scans}))
	quit(0 if check else 1)
