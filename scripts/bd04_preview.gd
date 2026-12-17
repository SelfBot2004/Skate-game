extends Node3D
## Experimental measured whitebox, kept separate from the original Docks.
const PLAN := "res://art/bd04/BD-04-geometry.json"
const LANE_NAMES := ["Freight quay", "Mega-ramp deck", "Waterfront rollers", "Sorting terrace", "Rail pocket", "Warehouse roof", "Crane transfer", "Freight skills", "Quay to workshop", "West Return bend", "Loading Bay 07"]
var plan: Dictionary = {}
var terrain: Node3D
var secondary: Node3D
var loading_yard: Node3D
var parts := PackedStringArray()
var _height_data := PackedByteArray()

func build() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not parsed is Dictionary or parsed.get("revision","") != "D":
		return false
	plan = parsed
	terrain = _part("bd04_terrain")
	if terrain == null:
		return false
	_height_data = FileAccess.get_file_as_bytes("res://art/bd04/bd04_terrain.heights")
	terrain.build()
	var mega := _part("bd04_mega_ramp")
	if mega:
		mega.position.x = -79.0
		mega.rotation.y = PI
		# Rotating alone reverses site Z but only mirrors the symmetric ramp across its centre.
		mega.build()
		var access := _part("bd04_mega_access")
		if access: access.build()
		var steel := _part("bd04_mega_structure")
		if steel: steel.build()
	var architecture := _part("bd04_architecture")
	if architecture: architecture.build(plan)
	var roof := _part("bd04_warehouse_access")
	if roof: roof.build()
	var freight := _part("bd04_freight_and_crane")
	if freight:
		freight.build()
		var surface_art:=_part("bd04_skate_surface_art")
		if surface_art: surface_art.build(freight)
	var stunt := _part("bd04_stunt_pockets")
	if stunt: stunt.build()
	var dressing := _part("bd04_dressing")
	if dressing:
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://art/bd04/BD04-dressing.json"))
		if data is Dictionary: dressing.build(data,func(east:float,north:float) -> float: return ground_height(east,-north))
	secondary = _part("bd04_secondary_spots")
	if secondary: secondary.build(ground_height)
	var finish := _part("bd04_freight_finish")
	if finish: finish.build(plan,ground_height)
	var stories:=_part("bd04_hardstand_stories")
	if stories: stories.build(ground_height)
	var activity := _part("bd04_activity_vignettes")
	if activity: activity.build(ground_height)
	var west := _part("bd04_west_service")
	if west: west.build(ground_height)
	_quay_edge()
	var harbour:=_part("bd04_harbour")
	if harbour: harbour.build(get_node_or_null("HarbourWater"))
	var berth := _part("bd04_working_berth")
	if berth: berth.build()
	var perimeter := _part("bd04_port_perimeter")
	if perimeter: perimeter.build()
	loading_yard=_part("bd04_loading_yard")
	if loading_yard: loading_yard.build(self)
	var imports:=_part("bd04_import_models")
	if imports: imports.build()
	return true

func _part(source: String) -> Node3D:
	var path := "res://scripts/" + source + ".gd"
	if not ResourceLoader.exists(path): return null
	var s := load(path) as GDScript
	if s == null or not s.can_instantiate(): return null
	var node: Node3D = s.new()
	node.name = source
	add_child(node)
	parts.append(source)
	return node

func ground_height(x: float, z: float) -> float:
	if _height_data.size() != 98 * 96 * 4:
		return 0.0
	var gx := clampf((x+100.0)*0.5,0.0,97.0)
	var gz := clampf((z+100.0)*0.5,0.0,95.0)
	var xi := mini(floori(gx),96)
	var zi := mini(floori(gz),94)
	var fx := gx-xi
	var fz := gz-zi
	var a := _height_data.decode_float(4*(98*zi+xi))
	var b := _height_data.decode_float(4*(98*zi+xi+1))
	var c := _height_data.decode_float(4*(98*(zi+1)+xi))
	var d := _height_data.decode_float(4*(98*(zi+1)+xi+1))
	return a + fx*(b-a) + fz*(c-a) if fx+fz <= 1.0 else d+(1.0-fx)*(c-d)+(1.0-fz)*(b-d)

func spawn_point(index: int) -> Vector3:
	match clampi(index,0,LANE_NAMES.size()-1):
		1: return to_global(Vector3(-79.0,15.20,70.0))
		2: return to_global(Vector3(53.0,ground_height(53.0,-30.0)+0.40,-30.0))
		5: return to_global(Vector3(-42,11.38,-10))
		6: return to_global(Vector3(7.5,3.15,-31.6))
		7: return to_global(Vector3(-11.5,ground_height(-11.5,33.0)+0.40,33.0))
		10: return to_global(Vector3(17.0,ground_height(17.0,64.0)+.37,64.0))
		9: return to_global(Vector3(-79.0,ground_height(-79.0,-65.0)+.37,-65.0))
		8: return to_global(Vector3(89.1,ground_height(89.1,-17.0)+.40,-17.0))
		4: return to_global(Vector3(17.0, ground_height(17.0,4.6)+0.40,4.6))
		3: return to_global(Vector3(-52.6,ground_height(-52.6,-52.5)+0.40,-52.5))
		_: return to_global(Vector3(-3.22,ground_height(-3.22,40.81)+0.39,40.81))

func spawn_heading(index: int) -> Vector3:
	match index:
		10: return Vector3.RIGHT
		9: return Vector3(-.24,0,-.97).normalized()
		1,7: return Vector3.FORWARD
		2,4,5,6,8: return Vector3.BACK
		3: return Vector3.RIGHT
		_: return Vector3.LEFT

func contains_world(p: Vector3) -> bool:
	var q := to_local(p)
	return q.x > -100.0 and q.x < 94.0 and q.z > -100.0 and q.z < 90.0 and q.y > -5.0 and q.y < 40.0


func _quay_edge() -> void:
	# One calm water surface and a separate quay wall. No reflection pass,
	# shadowing water light, moving collider, or coplanar road layer.
	_edge_piece("HarbourWater",Vector3(160,-1.65,-5),Vector3(133,0.10,190),Color("436877"),false)
	var wall:=_edge_piece("QuayRetainingWall",Vector3(94.18,-0.82,-5),Vector3(0.4,1.65,190),Color("737c7f"),false)
	var compare:=OS.get_cmdline_user_args().has("--bd04-phase21-architecture")
	var facade:=ShaderMaterial.new()
	facade.shader=preload("res://art/bd04/bd04_marine_concrete.gdshader")
	facade.set_shader_parameter("exterior",load("res://art/bd04/phase22/concrete_Diffuse.jpg"))
	facade.set_shader_parameter("concrete_normal",load("res://art/bd04/phase22/concrete_nor_gl.jpg"))
	if not compare:
		wall.material_override=facade
		# Layered coping projects seaward only. The playable barrier is independent.
		var rim:=_edge_piece("QuayCopingNose",Vector3(94.417,-.065,-5),Vector3(.096,.084,189.97),Color("696b63"),false)
		rim.material_override=facade
		var under:=_edge_piece("QuayCopingUnderside",Vector3(94.40,-.117,-5),Vector3(.057,.025,189.95),Color("414740"),false)
		under.material_override=facade
	var barrier_surface:=facade.duplicate() as ShaderMaterial
	barrier_surface.set_shader_parameter("protection_barrier",true)
	for n in range(3):
		var z := -67.5 + 62.5*float(n)
		var barrier:=_edge_piece("QuaySafetyBarrier",Vector3(93.0,0.59,z),Vector3(0.40,1.18,62.0),Color("8d9491"),true)
		if not compare: barrier.material_override=barrier_surface

func _edge_piece(label: String, at: Vector3, size: Vector3, colour: Color, solid: bool) -> MeshInstance3D:
	var shell := BoxMesh.new()
	shell.size = size
	var surface := StandardMaterial3D.new()
	surface.albedo_color = colour
	surface.roughness = 0.94
	shell.material = surface
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = shell
	mesh.position = at
	add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		body.position = at
		var shape := BoxShape3D.new()
		shape.size = size
		var node := CollisionShape3D.new()
		node.shape = shape
		body.add_child(node)
		add_child(body)
	return mesh


func best_rail(pos: Vector3, heading: Vector3) -> Dictionary:
	if not is_instance_valid(secondary): return {}
	var pockets := get_node_or_null("bd04_stunt_pockets")
	return secondary.best_rail(pos,heading,pockets.edge_grind_line() if is_instance_valid(pockets) else {},loading_yard.rail_line() if is_instance_valid(loading_yard) else {})
