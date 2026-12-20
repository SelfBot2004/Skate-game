extends SceneTree
const SCENES := "res://examples/breakwater_r74/"
const ROAD_PREFIX := "N05Campus"
const NATIVE_PREFIX := "r401_central"
const BASELINE := SCENES + "BreakwaterR74N05CampusFurnitureQA.tscn"
const CANDIDATE := SCENES + "BreakwaterR74N05PublicRealmQA.tscn"
var checks := 0
var errors: Array = []

func _initialize()->void:
	run.call_deferred()

func check(value:bool,key:Variant)->void:
	checks+=1
	if not value:errors.append(key)

func ray(a:Vector3,b:Vector3)->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func shapes(scene:Node)->Dictionary:
	var locks:Dictionary={}
	for body:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		for shape:CollisionShape3D in body.find_children("*","CollisionShape3D",true,false):
			var info:Variant=shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else shape.shape.size if shape.shape is BoxShape3D else Vector2(shape.shape.radius,shape.shape.height) if shape.shape is CylinderShape3D else shape.shape.get_class()
			var hash:=HashingContext.new()
			hash.start(HashingContext.HASH_SHA256)
			hash.update(var_to_bytes(info))
			locks[str(scene.get_path_to(body))+"#"+str(shape.get_index())]=[shape.global_transform,body.collision_layer,hash.finish().hex_encode()]
	return locks

func road_columns(road: Node) -> Array:
	var rows: Array = []
	for i in range(41):
		var s := 48.4 + .50 * i
		for u: float in [-4.,-2.,0.,2.,4.]:
			var p: Vector2 = road.call("_" + NATIVE_PREFIX + "_xz",s,u)
			var y: float = road.call(NATIVE_PREFIX + "_surface_y",s,u)
			var hit := ray(Vector3(p.x,y+.23,p.y),Vector3(p.x,y-.10,p.y))
			rows.append([] if hit.is_empty() else [str(hit.collider.get_parent().name), hit.position, hit.normal])
	return rows

func run()->void:
	var scene:Node3D=load(BASELINE).instantiate()
	root.add_child(scene)
	for i in 14:await physics_frame
	var old:=shapes(scene)
	var columns_before := road_columns(scene.get_node("R74Terrain"))
	# Validate wrapper inheritance without instantiating a second macro terrain.
	var wrapper: PackedScene = load(CANDIDATE)
	var state := wrapper.get_state()
	check(state.get_node_instance(0).resource_path == BASELINE and state.get_node_name(1) == &"PublicRealm","wrapper preserves N05 base")
	var group := state.get_node_instance(1).instantiate()
	scene.add_child(group)
	for i in 14:await physics_frame
	var f:Node3D=scene.get_node("PublicRealm")
	var road:Node=scene.get_node("R74Terrain")
	var caps:Node=scene.get_node("R401CentralHolds")
	check(bool(road.get(NATIVE_PREFIX+"_installed")),"road built")
	check(caps.closed_ready and caps.installed.size()==2,"same two closed caps")
	check(f.status=="installed" and f.installation.size()==4,f.status)
	var now:=shapes(scene)
	for name:String in old:
		var other:Array=now.get(name,[])
		check(other.size()==3 and other[0].is_equal_approx(old[name][0]) and other[1]==old[name][1] and other[2]==old[name][2],["same inherited collision",name])
	check(now.size()-old.size()==7,"four solid placements, seven bounded shapes")
	var rows: Array = []
	for p: Dictionary in f.installation:
		var body: StaticBody3D = p.body
		var bounds: AABB = p.reserve
		var meshes := body.find_children("*", "MeshInstance3D", true, false)
		var textured := false
		for mesh: MeshInstance3D in meshes:
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(i)
				if mat is StandardMaterial3D and mat.albedo_texture != null:
					textured = true
		check(textured,[p.name,"imported textured mesh"])
		var c := body.global_position + Vector3.UP * .45
		var side := body.global_basis.z * 1.3
		var hit := ray(c + side,c - side)
		check(not hit.is_empty() and hit.collider == body,[p.name,"new collider"])
		check(p.terrain_hi-p.terrain_lo<=.062,[p.name,"foundation grade"])
		rows.append({"id":p.name,"type":p.type,"station_m":p.station,"offset_m":p.offset,
			"centre_xz":[c.x,c.z],"bounds":[bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z],
			"foundation_grade_mm":(p.terrain_hi-p.terrain_lo)*1000.})
	var columns_after := road_columns(road)
	for i in columns_after.size():
		var col: Array = columns_after[i]
		check(not col.is_empty() and col[0].begins_with(ROAD_PREFIX) and col == columns_before[i],["same pavement, location and normal",i])
	var export:=OS.get_environment("N05_PUBLIC_REALM_NATIVE")
	if not export.is_empty():
		var geometry:Dictionary={"cut":[],"caps":[]}
		for c:Dictionary in road.get("_"+NATIVE_PREFIX+"_cuts"):
			var row:Array=[]
			for v:Vector3 in c.verts:row.append([v.x,v.z])
			geometry.cut.append(row)
		for cap:Dictionary in caps.installed.values():
			var row:Array=[]
			for v:Vector2 in cap.footprint:row.append([v.x,v.y])
			geometry.caps.append(row)
		var file:=FileAccess.open(export,FileAccess.WRITE)
		check(file!=null,"native footprint export")
		if file!=null:file.store_string(JSON.stringify(geometry))
	print("N05_PUBLIC_REALM ",JSON.stringify({"route":"N05","status":f.status,"checks":checks,"retained_collision_shapes":old.size(),"errors":errors.slice(0,20),"last":errors.slice(-12),"failures":errors.size(),"pavement_columns":columns_before.size(),"models":rows,"caps":caps.installed.size()}))
	quit(int(not errors.is_empty()))
