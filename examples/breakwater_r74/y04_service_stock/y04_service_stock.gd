extends Node3D
## Protected stock only. Depends on the original locked Y04 host.
const WELDER = preload("res://art/bd04/workshop_b24/portable_welding_cart_review.glb")
const CHEST = preload("res://art/bd04/workshop/metal_tool_chest_review.glb")
const CART = preload("res://art/bd04/premade_shared/industrial-storage-cart-lod.glb")
const CRATE = preload("res://art/bd04/premade_shared/plastic-crate-01-lod.glb")
const PALLET = preload("res://art/bd04/freight/despatch/wooden-pallet.glb")
const ROOM := Rect2(-134, 211, 45, 42)
const STOCK_AREA := Rect2(-133.32, 218.5, 12.1, 27.1)
const PLACEMENTS := [
	["MaintenanceWelder", WELDER, Vector2(-132.10,219.20), -0.23],
	["SecuredToolChest", CHEST, Vector2(-132.12,224.90), 0.08],
	["RepairStockCart", CART, Vector2(-132.12,230.75), -0.08],
	["SortedPartsCrate", CRATE, Vector2(-132.00,236.76), 0.16],
	["ReturnsCrate", CRATE, Vector2(-131.24,237.02), -0.25],
	["SparePallet", PALLET, Vector2(-132.07,242.58), -0.11],
	["PrepPallet", PALLET, Vector2(-124.40,244.75), 0.06],
]
var installed := false
var footprints: Array[Rect2] = []
var maximum_foot_gap := 0.0
var placement_rejection := ""

func _ready() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var original := get_node_or_null("../WorkshopDressing")
	if original == null or original.get("installed") != true:
		return
	var terrain := get_node_or_null("../Y04Terrain")
	if terrain == null:
		terrain = get_node_or_null("../R74Terrain")
	if terrain == null:
		return
	var apron := terrain.get_node_or_null("WorkshopApronSurface") as StaticBody3D
	if apron == null or apron.collision_layer != 1:
		return
	var plan: Dictionary = original.get("plan")
	if plan.get("site") != "Y04" or plan.get("bounds") != [-134.,211.,-89.,253.]:
		return
	var excluded: Array[Rect2] = []
	for rect: Array in plan.get("clear_internal_xz", []):
		excluded.append(Rect2(rect[0], rect[1], rect[2]-rect[0], rect[3]-rect[1]))
	for occupant: Node in original.get_children():
		if occupant.has_meta("survey_rect_xz"):
			excluded.append(occupant.get_meta("survey_rect_xz"))
	for tick in 3:
		await get_tree().physics_frame
	var state := get_world_3d().direct_space_state
	var gate_y: float = terrain.macro(-89.22, 215.) + 1.2
	var gate_hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-88.22,gate_y,215.), Vector3(-90.22,gate_y,215.), 1))
	if gate_hit.is_empty() or not String(gate_hit.collider.name).begins_with("LockedGateLeaf"):
		return

	var approved: Array[Dictionary] = []
	for row: Array in PLACEMENTS:
		var prop: Node3D = row[1].instantiate()
		var envelope := _asset_box(prop, Basis(Vector3.UP, row[3]))
		prop.free()
		if not envelope.has_volume():
			placement_rejection = "%s: asset bounds are empty" % row[0]
			return
		var anchor: Vector2 = row[2]
		var footprint := Rect2(anchor + Vector2(envelope.position.x,envelope.position.z), Vector2(envelope.size.x,envelope.size.z))
		if not ROOM.encloses(footprint.grow(0.45)) or not STOCK_AREA.encloses(footprint):
			placement_rejection = "%s: placement exceeds stock pocket" % row[0]
			return
		for rect in excluded:
			if footprint.grow(0.10).intersects(rect):
				placement_rejection = "%s: placement intersects protected clearance" % row[0]
				return
		var lowest := INF
		var highest := -INF
		for i in 3:
			for j in 3:
				var p := footprint.position + footprint.size * Vector2(i,j) * 0.5
				var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,8.,p.y),Vector3(p.x,-8.,p.y),1))
				if hit.get("collider") != apron:
					placement_rejection = "%s: sample is not on the Y04 apron" % row[0]
					return
				lowest = minf(lowest, hit.position.y)
				highest = maxf(highest, hit.position.y)
		if highest-lowest > 0.04:
			placement_rejection = "%s: apron variation exceeds 4 cm" % row[0]
			return
		maximum_foot_gap = maxf(maximum_foot_gap, highest-lowest)
		approved.append({"row":row, "envelope":envelope, "footprint":footprint, "floor":lowest})
		excluded.append(footprint)
	# Publish the cluster atomically. Broad boxes avoid catching on wheel/handle detail.
	for stage: Dictionary in approved:
		var row: Array = stage.row
		var anchor: Vector2 = row[2]
		var envelope: AABB = stage.envelope
		var body := StaticBody3D.new()
		body.name = row[0]
		body.position = Vector3(anchor.x, stage.floor-envelope.position.y, anchor.y)
		body.collision_mask = 0
		body.set_meta("survey_rect_xz", stage.footprint)
		var visual: Node3D = row[1].instantiate()
		visual.rotation.y = row[3]
		body.add_child(visual)
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = envelope.size
		collider.shape = box
		collider.position = envelope.get_center()
		body.add_child(collider)
		add_child(body)
		footprints.append(stage.footprint)
	installed = true

static func _asset_box(prop: Node3D, yaw: Basis) -> AABB:
	var boxes: Array[AABB] = []
	_collect_boxes(prop, Transform3D(yaw,Vector3.ZERO), boxes)
	var result := AABB()
	for bounds in boxes:
		result = bounds if not result.has_volume() else result.merge(bounds)
	return result

static func _collect_boxes(node: Node3D, previous: Transform3D, boxes: Array[AABB]) -> void:
	var transform_here := previous * node.transform
	if node is MeshInstance3D and node.mesh != null:
		boxes.append(transform_here * node.get_aabb())
	for child: Node in node.get_children():
		if child is Node3D:
			_collect_boxes(child, transform_here, boxes)
