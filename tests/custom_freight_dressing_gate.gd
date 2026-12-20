extends SceneTree
const MAP := "res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn"
const Terrain := preload("res://examples/breakwater_r74/terrain/breakwater_terrain.gd")
const Existing := preload("res://examples/breakwater_r74/western_freight_assets/WesternFreightAssetDressing.tscn")
const Props := preload("res://examples/breakwater_r74/custom_freight/CustomFreightDressing.tscn")
const Layout := preload("res://examples/breakwater_r74/custom_freight/PLACEMENT.json")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func mount(macro_only: bool) -> Node3D:
	if not macro_only:
		var scene := load(MAP) as PackedScene
		if scene == null:
			return null
		var full := scene.instantiate() as Node3D
		root.add_child(full)
		return full
	var fixture := Node3D.new()
	root.add_child(fixture)
	var terrain := Terrain.new()
	terrain.name = "R74Terrain"
	fixture.add_child(terrain)
	var existing := Existing.instantiate()
	existing.name = "Pass2WesternFreight"
	fixture.add_child(existing)
	return fixture

func run() -> void:
	var macro_only := "--macro-only" in OS.get_cmdline_user_args()
	var map := mount(macro_only)
	if map == null:
		push_error("Could not load mounted R7.4 review scene")
		quit(1)
		return
	var props := Props.instantiate()
	props.name = "CustomFreightDressing"
	map.add_child(props)
	for i in range(15):
		await physics_frame
	var expected: Dictionary = Layout.data
	require(props.installed, "installed: "+props.reason)
	var prior := map.get_node("Pass2WesternFreight")
	require(prior.installed and prior.get_child_count()==21, "original western groups retained")
	require(props.get_child_count()==expected.placements.size(), "complete staged grouping")
	require(props.find_children("*","CollisionObject3D",true,false).is_empty(), "no extra collision")
	require(map.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1, "unique original macro floor")
	var count := 0
	var max_error := 0.
	for row: Dictionary in expected.placements:
		var group := props.get_node_or_null(NodePath(row.id)) as Node3D
		if group == null:
			continue
		var spec: Dictionary = expected.types[row.type]
		var d: Array = spec.size_xyz
		require(group.get_child_count()==int(row.count), "exact instances "+row.id)
		require(group.get_meta("asset_register")==spec.register, "register "+row.id)
		var meshes := group.find_children("*","MeshInstance3D",true,false)
		require(not meshes.is_empty(), "visible mesh "+row.id)
		for mesh: MeshInstance3D in meshes:
			for i in range(8):
				var q := group.to_local(mesh.to_global(mesh.get_aabb().get_endpoint(i)))
				require(absf(q.x)<d[0]*.5+.01 and absf(q.z)<d[2]*.5+.01 and q.y>=-.012 and q.y<=d[1]+float(row.count-1)*float(spec.stack_pitch)+.012,"real mesh bounds "+row.id)
		count += group.get_child_count()
		max_error = maxf(max_error, float(props.witness[row.id].support_error_mm))
	print("CUSTOM_FREIGHT_DRESSING_GATE "+JSON.stringify({"scope":"native_macro_only" if macro_only else "montage_pass4",
		"checks":checks,"failures":failures,
		"groups":props.get_child_count(),"model_instances":count,"max_support_error_mm":max_error}))
	quit(int(not failures.is_empty()))
