extends "res://tests/breakwater_premade_asset_pass.gd"
const ENTRY := "res://examples/breakwater_r74/n01_north_details/BreakwaterN01NorthDetailsQA.tscn"
# A stock macro triangle and a native terminal feather meet exactly at
# s166.50. Equal-depth broadphase ordering is not an ownership change.
func tied_columns(scene:Node3D, points:PackedVector2Array)->Array:
	var world:=scene.get_world_3d().direct_space_state
	var rows:Array=[]
	for p:Vector2 in points:
		var hi:=Vector3(p.x,18.,p.y)
		var lo:=Vector3(p.x,-8.,p.y)
		var omit:Array[RID]=[]
		var paths:Array[String]=[]
		var top:=0.
		for i in 4:
			var h:=world.intersect_ray(PhysicsRayQueryParameters3D.create(hi,lo,1,omit))
			if h.is_empty(): break
			if i==0: top=h.position.y
			elif absf(float(h.position.y)-top)>=.000012: break
			paths.append(stable_path(scene,h.collider))
			omit.append(h.rid)
		paths.sort()
		rows.append([] if paths.is_empty() else [paths,top])
	return rows
func run()->void:
	var scene:Node3D=(load(ENTRY) as PackedScene).instantiate()
	var dress:=scene.get_node("N01NorthDetails")
	dress.defer_fixture=true
	root.add_child(scene)
	for i in 9: await physics_frame
	var prior:=geometry(scene)
	var controls:=PackedVector2Array()
	for s:float in [164.9,166.5,167.89,170.1,175.6,178.3,181.6,185.59,187.61,191.85,192.33,193.58,195.2]:
		for u:float in [-6.4,-5.58,-3.84,-3.46,-2.1,-.13,.118,1.28,3.61,4.15,5.51,6.55]:
			var p:Vector3=dress.surface(Vector2(s,u))
			controls.append(Vector2(p.x,p.z))
	var control_before: Array=tied_columns(scene,controls)
	dress.install()
	for i in 6: await physics_frame
	check(dress.installed,["native closed N01 fit",dress.fixture_error])
	check(dress.groups.size()==6 and dress.meshes.size()==29,"exact allowlisted mesh counts")
	check(scene.get_node("R401CentralHolds").closed_ready,"native end holds still installed")
	check(dress.find_children("*","CollisionObject3D",true,false).is_empty(),"flush designs add no collider")
	check(prior==geometry(scene),"all previous native collision signatures unchanged")
	var control_after: Array=tied_columns(scene,controls)
	var protected_drift:=0.
	var changed_floor_stamps:=0
	var equal_depth_sets:=0
	for i in controls.size():
		var a: Array=control_before[i]
		var b: Array=control_after[i]
		check(a.size()==b.size(),["protected hit exists both before and after",controls[i],a,b])
		if a.size()==2 and b.size()==2:
			check(a[0]==b[0],["exact protected collision owner set unchanged",controls[i],a,b])
			if a[0].size()>1: equal_depth_sets+=1
			var h:=absf(float(a[1])-float(b[1]))
			protected_drift=maxf(protected_drift,h)
			changed_floor_stamps+=int(h>0.)
			check(h<.000012,["sub-12-micrometre protected ray drift",controls[i],a,b,h])
	check(equal_depth_sets>=2,"preserved the two witnessed coplanar contacts")
	var rays:=0
	var min_rise:=INF
	var max_rise:=0.
	var x:=scene.get_world_3d().direct_space_state
	for part:MeshInstance3D in dress.meshes:
		var v:PackedVector3Array=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(v.size()>0,["renderable",part.get_parent().name])
		for i in range(0,v.size(),3):
			for p:Vector3 in [v[i],(v[i]+v[i+1]+v[i+2])/3.]:
				var hit:=x.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.15,p-Vector3.UP*.2,1))
				check(not hit.is_empty() and hit.collider.get_parent().name=="N01NorthCarriageway",["exact native asphalt",part.get_parent().name,p,hit.get("collider")])
				if not hit.is_empty():
					var h:float=p.y-hit.position.y
					min_rise=minf(min_rise,h)
					max_rise=maxf(max_rise,h)
					check(h>.001 and h<.011,["native floor relief",part.get_parent().name,h])
				rays+=1
	print("N01_DETAILS_GATE "+JSON.stringify({"checks":checks,"error_count":errors.size(),"errors":errors.slice(0,20),"native_floor_rays":rays,
		"min_visual_rise_mm":min_rise*1000.,"max_visual_rise_mm":max_rise*1000.,"preserved_old_collision_signatures":prior.size(),
		"preserved_floor_columns":controls.size(),"max_protected_drift_mm":protected_drift*1000.,"nonzero_changed_ray_heights":changed_floor_stamps,"preserved_equal_depth_owner_sets":equal_depth_sets,"geometries":dress.meshes.size(),"feature_groups":dress.groups.size(),
		"added_road_m":0,"routes_opened":0}))
	quit(0 if errors.is_empty() else 1)
