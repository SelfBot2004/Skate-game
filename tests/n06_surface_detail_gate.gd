extends "res://tests/breakwater_premade_asset_pass.gd"
const TARGET:="res://examples/breakwater_r74/n06_surface_detail/BreakwaterN06SurfaceDetailQA.tscn"
func run()->void:
	var scene:Node3D=(load(TARGET) as PackedScene).instantiate()
	var detail:=scene.get_node("N06SurfaceDetail")
	detail.defer_fixture=true
	root.add_child(scene)
	for i in 9: await physics_frame
	var old:=geometry(scene)
	var pre:=PackedVector2Array()
	for s:float in [145.5,148.9,150.1,154.1,158.2,161.6,164.,166.5,168.9,172.2,174.3,176.2,178.]:
		for u:float in [-5.25,-4.37,-3.8,-2.17,-.51,.04,1.54,3.60,4.55,5.65]:
			var id: String="N06CompactParallelService" if s<166. else "N06CompactEastOfLamp"
			var p:Vector3=detail.at(id,Vector2(s,u),0.)
			pre.append(Vector2(p.x,p.z))
	var before: Array=cast_columns(scene,{"holds":pre}).holds
	detail.install()
	for i in 5: await physics_frame
	var after:=geometry(scene)
	check(detail.detail_ready,["required native reprofiles",detail.detail_error])
	check(detail.placed.size()==8,"8 render-only pieces for six features")
	check(detail.find_children("*","CollisionObject3D",true,false).is_empty(),"no custom collision")
	check(old==after,"all original collision bodies unchanged")
	check(cast_columns(scene,{"holds":pre}).holds==before,"both corridors and lamp/cap gap unchanged")
	check(scene.get_node("RoadBatchHolds").closed_ready,"physical road closures unchanged")
	var hits:=0
	var low:=INF
	var high:=0.
	var space:=scene.get_world_3d().direct_space_state
	for f:Dictionary in detail.placed:
		var v:PackedVector3Array=f.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(v.size()>0,["has rendered faces",f.mesh.name])
		for i in range(0,v.size(),3):
			var tri: Array[Vector3]=[v[i],(v[i]+v[i+1]+v[i+2])/3.]
			for p:Vector3 in tri:
				var q:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.17,p-Vector3.UP*.21,1))
				check(not q.is_empty() and q.collider.get_parent().name==f.span+"Carriageway",["exact existing asphalt support",f.mesh.name,p,q.get("collider")])
				if not q.is_empty():
					var h:float=p.y-q.position.y
					low=minf(low,h)
					high=maxf(high,h)
					check(h>.001 and h<.0085,["flush visual relief",f.mesh.name,h])
				hits+=1
	print("N06_SURFACE_GATE "+JSON.stringify({"checks":checks,"error_count":errors.size(),"errors":errors.slice(0,30),
		"native_support_rays":hits,"collision_signatures":old.size(),"protected_controls":pre.size(),
		"min_lift_mm":low*1000.,"max_lift_mm":high*1000.,"pieces":detail.placed.size(),"new_roads_m":0,"opened_roads":0}))
	quit(0 if errors.is_empty() else 1)
