extends SceneTree
const REVIEW := preload("res://examples/breakwater_r74/review/BreakwaterWeighbridgeDetailReview.tscn")
const PREV := preload("res://examples/breakwater_r74/review/BreakwaterWeighbridgeReview.tscn")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var vp := SubViewport.new()
	vp.size=Vector2i(1400,800)
	vp.world_3d=World3D.new()
	root.add_child(vp)
	var prior := PREV.instantiate()
	vp.add_child(prior)
	await process_frame
	var previous:int=prior.stations.size()
	prior.free()
	var detail := REVIEW.instantiate()
	vp.add_child(detail)
	for k: int in 8:
		await physics_frame
		await process_frame
	var series: Array[String]=[]
	var points: Array[String]=[]
	var ok: bool = previous==11 and detail.stations.size()==13
	for row: Array in [[11,Vector3(-185.06,2.28,160.1)],[12,Vector3(-173.,1.1,155.5)]]:
		detail.select_stop(row[0])
		await process_frame
		var pos:Vector2=detail.camera.unproject_position(row[1])
		series.append(detail.panel_title.text)
		points.append(str(pos))
		ok = ok and not detail.camera.is_position_behind(row[1]) and Rect2(25,25,1350,750).has_point(pos)
	var map := detail.produced_district as Node
	for name in ["B10WindowFitout","B10RoofKit","B10NorthServiceDetails","B10InteriorDetails","Y08IsolationEquipment","Y08ClosedDeckFinish"]:
		ok = ok and map.has_node(name)
	ok = ok and map.find_children("*","CharacterBody3D",true,false).is_empty()
	print("DETAIL_REVIEW ",JSON.stringify({"passed":ok,"prior":previous,"detail":detail.stations.size(),"stations":series,"frame_points":points}))
	quit(0 if ok else 1)
