extends SceneTree
const Props := preload("res://examples/breakwater_r74/custom_y08/Y08FreightServiceStock.tscn")
const Holds := preload("res://examples/breakwater_r74/y08_holds/Y08ClosedYardHolds.tscn")
const Equipment := preload("res://examples/breakwater_r74/y08_equipment/Y08IsolationEquipment.tscn")
const DeckDetails := preload("res://examples/breakwater_r74/y08_deck_finish/Y08ClosedDeckFinish.tscn")
const Layout := preload("res://examples/breakwater_r74/custom_y08/PLACEMENT.json")
var failures: Array[String] = []
var checks := 0

class NativeYardFixture extends "res://examples/breakwater_r74/terrain/weighbridge_frontage_terrain.gd":
	## Skip unrelated district construction only. Use the unmodified R7.4 plan
	## gate, native raster clipping, physical hardstand/deck and closed fences.
	func _ready() -> void:
		if not _weigh_plan_matches():
			return
		grid = load_json(TERRAIN).grid
		_weigh_build_y08_facets()
		if absf(_weigh_area(_weigh_deck)-54.) > .001 or absf(_weigh_area(_weigh_hardstand)-199.) > .001:
			return
		_weigh_make("Y08WeighHardstand", _weigh_hardstand, Color("#92958c"), true)
		_weigh_make("Y08WeighDeck", _weigh_deck, Color("#535854"), false)
		weighbridge_installed = true

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func ray(at: Vector2) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(at.x,6.,at.y),Vector3(at.x,-4.,at.y),1))

func run() -> void:
	var local := Node3D.new()
	root.add_child(local)
	var terrain := NativeYardFixture.new()
	terrain.name = "R74Terrain"
	local.add_child(terrain)
	var held := Holds.instantiate()
	local.add_child(held)
	var equipment := Equipment.instantiate()
	local.add_child(equipment)
	local.add_child(DeckDetails.instantiate())
	var props := Props.instantiate()
	local.add_child(props)
	for i in range(15):
		await physics_frame
	require(terrain.weighbridge_installed and held.ready_held, "real hardstand and four physical holds")
	require(held.installed.size()==4, "four physical hold groups")
	require(equipment.ready_isolated and equipment.groups.size()==6, "old Y08 isolation equipment")
	require(props.installed, "complete new installation: "+props.reason)
	require(props.get_child_count()==8, "eight independent groups")
	require(props.find_children("*","CollisionObject3D",true,false).is_empty(), "zero new physics objects")
	var n := 0
	var error_mm := 0.
	for row: Dictionary in Layout.data.placements:
		var group := props.get_node_or_null(NodePath(row.id)) as Node3D
		if group == null:
			continue
		require(group.get_child_count()==int(row.count), "stack instance count "+row.id)
		var spec: Dictionary = Layout.data.types[row.type]
		var dim: Array = spec.size_xyz
		var meshes := group.find_children("*","MeshInstance3D",true,false)
		require(not meshes.is_empty(), "visible mesh loaded "+row.id)
		for mesh: MeshInstance3D in meshes:
			for i in range(8):
				var q := group.to_local(mesh.to_global(mesh.get_aabb().get_endpoint(i)))
				require(absf(q.x) <= dim[0]*.5+.012 and absf(q.z) <= dim[2]*.5+.012 and
					q.y >= -.012 and q.y <= dim[1]+float(row.count-1)*float(spec.stack_pitch)+.012,
					"actual imported mesh footprint "+row.id)
		n += group.get_child_count()
		error_mm = maxf(error_mm, float(props.witness[row.id].support_error_mm))
	for x: float in [-178., -175.5, -173., -169.5, -165., -163.5, -161.]:
		var at := ray(Vector2(x,158.6))
		require(not at.is_empty() and at.collider.get_parent().name=="Y08WeighDeck", "existing unpowered deck centre")
	var rejects := Node3D.new()
	root.add_child(rejects)
	var reject_terrain := NativeYardFixture.new()
	reject_terrain.name = "R74Terrain"
	rejects.add_child(reject_terrain)
	var reject := Props.instantiate()
	rejects.add_child(reject)
	for i in range(8):
		await physics_frame
	require(not reject.installed and reject.get_child_count()==0 and "holds" in reject.reason, "fails closed without four holds")
	print("CUSTOM_Y08_STOCK_GATE "+JSON.stringify({"scope":"native_clipped_y08_only","checks":checks,
		"failures":failures,"groups":props.get_child_count(),"model_instances":n,"max_support_error_mm":error_mm}))
	quit(int(not failures.is_empty()))
