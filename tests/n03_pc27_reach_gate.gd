extends "res://tests/breakwater_premade_asset_pass.gd"
const OLD := "res://examples/breakwater_r74/n03_arm_reaches/N03ArmReachesQA.tscn"
const NEW := "res://examples/breakwater_r74/n03_pc27_reach/N03PC27ReachQA.tscn"

func mount(path: String)->Node3D:
	var scene := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(scene)
	return scene

func around(t:Node,s:float,u:float)->Vector2:
	var c:Vector3 = t.n03_center_at(s)
	return Vector2(c.x,c.z)+ t.n03_right_at(s)*u

func run()->void:
	var old:=mount(OLD)
	for i in 8: await physics_frame
	var original_t:=old.get_node("R74Terrain")
	var original_h:=old.get_node("NetworkRoadHolds")
	check(original_t.n03_installed and original_h.closed_ready and original_h.installed.size()==10,"baseline five closed arms")
	var baseline:=geometry(old)
	var cols:=probes()
	var existing:=cast_columns(old,cols)
	var old_caps:Dictionary={}
	for id:String in original_h.installed:
		old_caps[id]=original_h.installed[id].footprint.duplicate()
	old.free()
	for i in 3: await physics_frame
	var scene:=mount(NEW)
	for i in 8: await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("NetworkRoadHolds")
	var cap_ok:bool=t.n03_installed and h.closed_ready and h.installed.size()==10
	check(cap_ok,"future PC27 remains physically capped")
	if not cap_ok:
		print("N03_PC27_NATIVE "+JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var unchanged:=0
	var candidate:=geometry(scene)
	check(candidate.size()==baseline.size(),"same shape count")
	for path:String in baseline:
		if path.begins_with("R74Terrain/N03Arm5") or path.begins_with("R74Terrain/MacroFormationCollision") or path.begins_with("NetworkRoadHolds/N03Section05EndHold"):
			continue
		var same:bool=candidate.get(path)==baseline[path]
		check(same,["unchanged collider",path])
		unchanged+=int(same)
	for id:String in old_caps:
		if id!="N03Section05EndHold":
			check(h.installed[id].footprint==old_caps[id],["same original cap footprint",id])
	var end_record:Dictionary=h.installed["N03Section05EndHold"]
	check(absf(float(end_record.terminal)-500.75)<.0001 and absf(float(end_record.width)-9.06)<.0001,"only far Arm5 cap moved and matches formation")
	var after:=cast_columns(scene,cols)
	var held_samples:=0
	for key:String in existing:
		for i in existing[key].size():
			var point:Vector2=cols[key][i]
			var inside:=false
			# The only changed road zone: s495.5..502 with the prior
			# 6.26m half-formation, including the previous cap footprint.
			if key=="roads":
				for j in 28:
					var s:=495.5+j*.25
					var d:=point-around(t,s,0.)
					var right:Vector2=t.n03_right_at(s)
					if absf(d.dot(right))<6.31 and absf(d.cross(right))<.20:
						inside=true
						break
			if inside:continue
			var a:Array=existing[key][i]
			var b:Array=after[key][i]
			var same:bool=a.size()==b.size() and (a.is_empty() or (a[0]==b[0] and absf(a[1]-b[1])<=.00020))
			check(same,["preserved protected floor",key,point,a,b])
			held_samples+=int(same)
	var floor_rays:=0
	var max_mm:=0.
	var space:=scene.get_world_3d().direct_space_state
	for i in 64:
		var s:=lerpf(495.55,500.49,(i+.31)/64.)
		for u:float in [-3.61,-2.5,-1.15,-.44,-.08,.112,.514,1.282,2.72,3.56]:
			var p:=around(t,s,u)
			var y:float=t.n03_surface_y(s,u)
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.18,p.y),Vector3(p.x,y-.16,p.y),1)
			var hit:=space.intersect_ray(ray)
			var ok:bool=not hit.is_empty() and str(hit.collider.get_parent().name)=="N03Arm5Carriageway"
			check(ok,["one native asphalt owner",s,u])
			if not ok:continue
			var mm:=absf(hit.position.y-y)*1000.
			max_mm=maxf(max_mm,mm)
			check(mm<=6.,["existing 6mm floor tolerance",s,u,mm])
			ray.exclude=[hit.rid]
			check(space.intersect_ray(ray).is_empty(),["no duplicate floor",s,u])
			floor_rays+=1
	print("N03_PC27_NATIVE "+JSON.stringify({"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,25),
		"existing_exact_shapes":unchanged,"unchanged_protected_columns":held_samples,"same_arm_asphalt_rays":floor_rays,
		"old_caps_preserved":9,"physical_caps":h.installed.size(),"max_floor_error_mm":max_mm,"candidate_s_m":[496.,500.75]}))
	quit(int(not errors.is_empty()))
