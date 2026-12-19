extends "res://tests/breakwater_premade_asset_pass.gd"
## A/B of the exact fixture on Pass 2; records real source meshes and actual clearances.
const PASS2 := "res://examples/breakwater_r74/BreakwaterR74PremadePass2QA.tscn"
const FIXTURE := "res://examples/breakwater_r74/street_utilities/WarehouseWallLights.tscn"

func _shot(world:World3D,a:Vector3,b:Vector3,skip:Array[RID]=[])->Dictionary:
	return world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,skip))

func run()->void:
	var scene:=load(PASS2).instantiate() as Node3D
	root.add_child(scene)
	for i in range(8):await physics_frame
	var grid:=probes()
	var initial:=geometry(scene)
	var initial_floors:=cast_columns(scene,grid)
	var f:=load(FIXTURE).instantiate() as Node3D
	scene.add_child(f)
	for i in range(11):await physics_frame
	check(f.ready_for_review and f.fixtures.size()==8,["eight source lamps",f.status])
	var final_geometry:=geometry(scene)
	check(final_geometry.size()-initial.size()==8,"eight compact lamp housings only")
	for key:String in initial:
		check(final_geometry.get(key,null)==initial[key],["retained old shape",key])
	var floors:=cast_columns(scene,grid)
	var max_delta:=0.
	for key:String in initial_floors:
		for i in initial_floors[key].size():
			var a:Array=initial_floors[key][i]
			var b:Array=floors[key][i]
			var d:=absf(float(a[1])-float(b[1])) if a.size()==2 and b.size()==2 else 0.
			max_delta=maxf(max_delta,d)
			check(a.size()==b.size() and (a.is_empty() or (a[0]==b[0] and d<.00020)),["unchanged road/held floor",key,i])
	check(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one native terrain")
	var rows:Array=[]
	var wall_rays:=0
	for item:Dictionary in f.fixtures:
		var holder:=f.get_node(item.id) as StaticBody3D
		var world:=scene.get_world_3d()
		var origin:=holder.global_position
		var axis:Vector3=item.basis.z
		var wall_origin:Vector3=item.wall
		var skin:=_shot(world,origin+axis*.60+Vector3.DOWN*.25,origin-Vector3.UP*.25-axis*.05)
		check(not skin.is_empty() and skin.collider==holder,["actual housing",item.id])
		var face:=scene.get_node("R71Architecture/"+str(item.host)+"/"+str(item.face))
		for x:float in [-.075,0.,.075]:
			for y:float in [-.07,0.,.07]:
				var pt:Vector3=wall_origin+item.basis.x*x+Vector3.UP*y
				var hit:=_shot(world,pt+axis*.58,pt-axis*.08,[holder.get_rid()])
				check(not hit.is_empty() and hit.collider.get_parent()==face
					and str(hit.collider.name)==item.support_name,["same host jamb behind fixture",item.id,x,y])
				wall_rays+=1
		var use_no_light:=holder.find_children("*","Light3D",true,false).is_empty()
		check(use_no_light,["unpowered",item.id])
		var bounds:=AABB()
		var first:=true
		var textured:=false
		var meshes:=holder.find_children("*","MeshInstance3D",true,false)
		for child:MeshInstance3D in meshes:
			var aabb: AABB=child.global_transform*child.get_aabb()
			bounds=aabb if first else bounds.merge(aabb)
			first=false
			for i in child.mesh.get_surface_count():
				var mat:=child.get_active_material(i)
				if mat is StandardMaterial3D and mat.albedo_texture!=null:textured=true
		check(meshes.size()==2 and textured,["premade housing and glass",item.id])
		var under:=wall_origin+axis*.44
		var grade:=_shot(world,Vector3(under.x,bounds.position.y-.04,under.z),Vector3(under.x,-3.,under.z))
		check(not grade.is_empty() and bounds.position.y-grade.position.y>=2.60,["under-fixture clearance",item.id])
		rows.append({"id":item.id,"key":item.register_key,"host":item.host,"face":item.face,"unpowered":use_no_light,
			"visible_meshes":meshes.size(),"model_bounds":[bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z],
			"plate_drift_mm":item.plate_error*1000.,"overhang_m":.413,
			"ground_clearance_m":bounds.position.y-grade.position.y if not grade.is_empty() else -1.})
	var road:=scene.get_node("R74Terrain")
	var cut_specs:Dictionary={}
	for prop:String in ["_p75_road_cuts","_e01_east_cuts","_e05_west_cuts","_closed_cuts","_basin_cuts","_e02_cuts","_n02_east_cuts","_closed_road_cuts"]:
		var n:Variant=road.get(prop)
		if not n is Array:continue
		for spec in n:
			if spec is Dictionary and spec.has("verts"):
				if not cut_specs.has(prop):cut_specs[prop]=[]
				var poly:Array=[]
				for p:Vector3 in spec.verts:poly.append([p.x,p.z])
				cut_specs[prop].append(poly)
	var caps:Dictionary={}
	for n:Node in scene.get_children():
		var values:Variant=n.get("installed")
		if not values is Dictionary:continue
		for spec:Variant in values.values():
			if not spec is Dictionary or not spec.has("footprint"):continue
			var poly:Array=[]
			for pt:Vector2 in spec.footprint:poly.append([pt.x,pt.y])
			caps[str(n.name)+":"+str(spec.get("id",caps.size()))]=poly
	var path:=OS.get_environment("WALL_LIGHT_NATIVE_AUDIT")
	if not path.is_empty():
		var file:=FileAccess.open(path,FileAccess.WRITE)
		check(file!=null,"native road and hold footprint export")
		if file!=null:file.store_string(JSON.stringify({"native_cuts":cut_specs,"caps":caps}))
	print("WAREHOUSE_WALL_LIGHTS ",JSON.stringify({"checks":checks,"failed":errors.size(),"errors":errors.slice(0,20),"status":f.status,
		"retained_shapes":initial.size(),"new_collision_shapes":final_geometry.size()-initial.size(),"wall_plate_rays":wall_rays,
		"road_columns":grid.roads.size(),"access_columns":grid.reserved_access.size(),"max_floor_delta_mm":max_delta*1000.,
		"assets":rows}))
	quit(int(not errors.is_empty()))
