extends "res://tests/n05_welfare_bounded_gate.gd"
func baseline_scene()->String:
	return "res://examples/breakwater_r74/n05_welfare_bounded/BreakwaterN05WelfareBoundedQA.tscn"
func candidate_scene()->String:
	return "res://examples/breakwater_r74/district_extra_roads/DistrictExtraClosedRoadsQA.tscn"
func retained_span_ids()->Dictionary:
	var rows:=super.retained_span_ids()
	rows.merge(_read_manifest_files(PackedStringArray(["res://examples/breakwater_r74/n05_welfare_bounded/spans.json"])))
	return rows
func test_manifest_paths()->PackedStringArray:
	return PackedStringArray(["res://examples/breakwater_r74/district_extra_roads/spans.json"])
func geometry(scene:Node3D)->Dictionary:
	var result:=super.geometry(scene)
	if scene.name!="DistrictExtraClosedRoadsQA":return result
	var terrain:=scene.get_node("R74Terrain")
	var holds:=scene.get_node("RoadBatchHolds")
	check(holds.closed_ready,"combined inherited and added holds are physically ready")
	var physics:=scene.get_world_3d().direct_space_state
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.19
	capsule.height=.55
	var cap_rays:=0
	var cap_sweeps:=0
	var rings:Dictionary={}
	for name:String in terrain.DISTRICT_RULES:
		var list:Array=[]
		for endpoint:String in ["StartHold","EndHold"]:
			var key:=name+endpoint
			var cfg:Dictionary=holds.installed.get(key,{})
			check(not cfg.is_empty(),["exact terminal guard",key])
			if cfg.is_empty():continue
			var ring:Array=[]
			for q:Vector2 in cfg.footprint:ring.append([q.x,q.y])
			list.append(ring)
			var normal:Vector2=cfg.axis
			var f:=Vector3(normal.y,0.,-normal.x)
			for frac:float in [-.44,-.29,-.13,0.,.13,.29,.44]:
				var p:Vector2=cfg.xz+normal*float(cfg.width)*frac
				var at:=Vector3(p.x,float(cfg.bottom)+.64,p.y)
				for d:float in [-1.,1.]:
					var ray:=physics.intersect_ray(PhysicsRayQueryParameters3D.create(at+f*d*.51,at-f*d*.51,1))
					check(not ray.is_empty() and ray.collider==cfg.body,["bidirectional terminal panel",key,frac,d,ray.get("collider")])
					cap_rays+=1
					var query:=PhysicsShapeQueryParameters3D.new()
					query.shape=capsule
					query.collision_mask=1
					query.transform=Transform3D(Basis.IDENTITY,at+f*d*.65)
					query.motion=-f*d*1.30
					var fraction:=physics.cast_motion(query)
					check(fraction.size()==2 and fraction[0]>.11 and fraction[0]<.58,["swept old-style closed rider envelope",key,frac,d,fraction])
					cap_sweeps+=1
		rings[name]=list
	print("DISTRICT_EXTRA_CAPS "+JSON.stringify({"protected_panels":holds.installed.size(),"cap_rays":cap_rays,"cap_sweeps":cap_sweeps,"footprints":rings}))
	return result
