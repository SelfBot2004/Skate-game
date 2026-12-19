extends "res://tests/breakwater_premade_asset_pass.gd"
const ENTRY := "res://examples/breakwater_r74/r401_street_details/BreakwaterR401StreetDetailsQA.tscn"
func run()->void:
	var scene:Node3D=(load(ENTRY) as PackedScene).instantiate()
	var details:=scene.get_node("R401StreetDetails")
	details.defer_fixture=true
	root.add_child(scene)
	for i in 8: await physics_frame
	var prior:=geometry(scene)
	var controls:=PackedVector2Array()
	for s:float in [10.0,12.9,13.5,14.75,18.1,23.9,25.2,30.1,35.8,38.45,39.2,42.0]:
		for u:float in [-5.5,-3.795,-3.32,-1.95,-.13,.14,1.65,3.48,3.79,5.32]:
			var pos:Vector3=details.surface(s,u)
			controls.append(Vector2(pos.x,pos.z))
	var old: Array=cast_columns(scene,{"site":controls}).site
	details.install()
	for i in 5: await physics_frame
	check(details.fixture_ready,["correct fixture",details.fixture_error])
	var layers:=geometry(scene)
	check(prior==layers,"all exact previous terrain and static collision signatures")
	check(cast_columns(scene,{"site":controls}).site==old,"good prior floor contacts and caps")
	check(scene.get_node("RoadBatchHolds").closed_ready,"old permanent native hold surfaces")
	check(details.find_children("*","CollisionObject3D",true,false).is_empty(),"dressing changes no collision")
	check(details.installed.size()==16 and details.dashes.size()==3,"exact three markings and thirteen edges")
	var support:=0
	var highest:=0.
	var lowest:=INF
	var world:=scene.get_world_3d().direct_space_state
	for f:Dictionary in details.installed:
		var mesh:MeshInstance3D=f.mesh
		var uv:PackedVector2Array=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var v:PackedVector3Array=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(v.size()>0 and uv.size()==v.size(),["actual rendered mesh",mesh.name])
		for i in range(0,v.size(),3):
			var a:=v[i]
			var b:=v[i+1]
			var c:=v[i+2]
			check((b-a).cross(c-a).y<0.,["clockwise Godot front face",mesh.name,i])
			var positions:Array[Vector3]=[(a+b+c)/3.,a]
			for p:Vector3 in positions:
				var h:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.16,p-Vector3.UP*.2,1))
				check(not h.is_empty() and h.collider.get_parent().name=="R401SouthDual"+f.role,["exact support",mesh.name,p,h.get("collider")])
				if not h.is_empty():
					var delta:float=p.y-h.position.y
					highest=maxf(highest,delta)
					lowest=minf(lowest,delta)
					check(delta>.001 and delta<.009,["visually flush",mesh.name,delta])
				support+=1
	print("R401_MARKS_GATE "+JSON.stringify({"checks":checks,"error_count":errors.size(),"errors":errors.slice(0,20),
		"native_support_rays":support,"protected_columns":controls.size(),"collision_signatures_unchanged":prior.size(),
		"min_detail_lift_mm":lowest*1000.,"max_detail_lift_mm":highest*1000.,"registered_1008_dashes":details.dashes.size(),
		"concrete_joints":details.installed.size()-details.dashes.size(),"roads_opened":0,"added_road_m":0}))
	quit(0 if errors.is_empty() else 1)
