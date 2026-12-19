extends SceneTree
const BASE := preload("res://examples/breakwater_r74/BreakwaterR74P75RoadQA.tscn")
const CANDIDATE := preload("res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn")

func _initialize() -> void:
	run.call_deferred()

func old_faces(t:Node,pattern:String) -> PackedVector3Array:
	var bodies:=t.find_children(pattern,"StaticBody3D",true,false)
	if bodies.size()!=1:return PackedVector3Array()
	var shapes:=bodies[0].find_children("*","CollisionShape3D",true,false)
	if shapes.size()!=1 or not shapes[0].shape is ConcavePolygonShape3D:return PackedVector3Array()
	return (shapes[0].shape as ConcavePolygonShape3D).get_faces()

func wait_native() -> void:
	for i in 8:
		await physics_frame
		await process_frame

func run() -> void:
	var base:=BASE.instantiate()
	root.add_child(base)
	await wait_native()
	var base_hits:=old_faces(base.get_node("R74Terrain"),"MacroFormationCollision")
	base.free()
	if base_hits.is_empty():
		quit(2)
		return
	var all_good:=true
	var rows:Array=[]
	for span:Vector2 in [Vector2(285.,345.),Vector2(288.,350.),Vector2(288.,380.)]:
		var active:=CANDIDATE.instantiate()
		var terrain:=active.get_node("R74Terrain")
		terrain.set("n02_east_span",span)
		root.add_child(active)
		await wait_native()
		var matches:=old_faces(terrain,"MacroFormationCollision")==base_hits
		var absent:=not bool(terrain.get("n02_east_installed")) and not terrain.has_node("N02EastCarriageway")
		absent=absent and active.find_children("L_N02_11","StaticBody3D",true,false).is_empty()
		var older:=bool(terrain.get("p75_road_installed")) and bool(terrain.get("p75_installed"))
		all_good=all_good and matches and absent and older
		rows.append({"span":str(span),"no_new_cuts":matches,"no_east_road_or_furniture":absent,"previous_cp18_stays":older})
		active.free()
	print("N02_EAST_DECLINE ",JSON.stringify({"passed":all_good,"prior_triangles":base_hits.size()/3,"policies":rows}))
	quit(0 if all_good else 1)
