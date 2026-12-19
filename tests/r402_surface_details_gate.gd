extends "res://tests/breakwater_premade_asset_pass.gd"
const TARGET := "res://examples/breakwater_r74/r402_details/BreakwaterR402DetailsQA.tscn"

func run() -> void:
	var p:=load(TARGET) as PackedScene
	var scene:=p.instantiate() as Node3D
	var detail:=scene.get_node("R402SurfaceDetails")
	detail.defer_fixture=true
	root.add_child(scene)
	for i in 8: await physics_frame
	var before:=geometry(scene)
	var protection:=PackedVector2Array()
	for s:float in [5.,6.2,7.097,8.2,9.1,10.138,11.8,13.,18.9,19.5,20.7,30.1,32.0,32.5,34.]:
		for u:float in [-4.1,-3.02,-1.49,0.14,1.75,3.38,4.73,5.5]:
			var v:Vector3=detail.sample_station(s,u)
			protection.append(Vector2(v.x,v.z))
	var old: Array=cast_columns(scene,{"pc36_pc40_and_guard_approaches":protection}).values()[0]
	detail.install_details()
	for i in 6: await physics_frame
	check(detail.ready_geometry,["ready",detail.fixture_error])
	check(detail.get_child_count()==4,"exactly four modeled details")
	var after:=geometry(scene)
	check(before.size()==after.size(),"all old collision body counts identical")
	for key:String in before:
		check(before[key]==after.get(key),["all collision signatures exactly retained",key])
	check(detail.find_children("*","CollisionObject3D",true,false).is_empty(),"render-only components")
	check(scene.get_node("RoadBatchHolds").closed_ready,"all inherited physical road holds active")
	var new: Array=cast_columns(scene,{"pc36_pc40_and_guard_approaches":protection}).values()[0]
	check(new==old,"existing crossing and approach floor unchanged")
	var space:=scene.get_world_3d().direct_space_state
	var ray_count:=0
	var min_relief:=INF
	var max_relief:=0.
	var count_mesh:=0
	var locations: Array=[]
	for feature:Dictionary in detail.footprints:
		var support: String="R402Middle"+feature.owner
		var component:=detail.get_node(feature.id)
		var this_count:=0
		for m:MeshInstance3D in component.find_children("*","MeshInstance3D",true,false):
			count_mesh+=1
			check(m.mesh!=null and m.material_override!=null,["renderable detail mesh",feature.id])
			var verts: PackedVector3Array=m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for i in range(0,verts.size(),3):
				var centroid: Vector3=(verts[i]+verts[i+1]+verts[i+2])/3.
				for pnt:Vector3 in [verts[i],verts[i+1],verts[i+2],centroid]:
					var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(pnt+Vector3.UP*.22,pnt-Vector3.UP*.23,1))
					check(not hit.is_empty() and hit.collider.get_parent().name==support,["exact native support",feature.id,pnt,hit.get("collider")])
					if not hit.is_empty():
						var relief:float=pnt.y-hit.position.y
						min_relief=minf(min_relief,relief)
						max_relief=maxf(max_relief,relief)
						check(relief>.001 and relief<.011,["flush visual offset",feature.id,pnt,relief])
					ray_count+=1
					this_count+=1
		var center:Vector3=detail.sample_station(feature.s,feature.u)
		locations.append({"id":feature.id,"world_xyz":[center.x,center.y,center.z],"native_rays":this_count})
	print("R402_DETAILS_GATE "+JSON.stringify({"checks":checks,"errors":errors.slice(0,50),"error_count":errors.size(),
		"features":locations,"retained_collision_signatures":before.size(),"protected_columns":protection.size(),"mesh_count":count_mesh,
		"native_support_rays":ray_count,"min_visual_relief_mm":min_relief*1000.,"max_visual_relief_mm":max_relief*1000.,
		"roads_opened":0,"added_road_m":0,"new_collision_shapes":after.size()-before.size()}))
	quit(0 if errors.is_empty() else 1)
