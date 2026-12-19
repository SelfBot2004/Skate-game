extends Node3D
## Scene-local staging of two complete imported maintenance scaffold bays.
## Never attach outside the locked Y04 exhibit, or to a live operational map.
const GROUND := preload("res://art/bd04/freight/scaffold/scaffolding-ground-bay.glb")
const LOADING := preload("res://art/bd04/freight/scaffold/scaffolding-loading-bay.glb")
const NORTH_BANK := Rect2(-121.78,213.28,5.90,2.84)
const BAY_CENTRES := [Vector2(-120.3,214.7),Vector2(-117.35,214.7)]
@export var workshop_path := NodePath("../WorkshopDressing")
@export var terrain_path := NodePath("../R74Terrain")
var installed := false

func _ready() -> void:
	var work := get_node_or_null(workshop_path)
	var terrain := get_node_or_null(terrain_path)
	if not is_instance_valid(work) or not is_instance_valid(terrain) or not work.installed:
		return
	if not terrain.has_method("macro_y") or work.get_node_or_null("LockedServiceGate") == null:
		return
	var plans: Array[Dictionary] = []
	for i in BAY_CENTRES.size():
		var model := (GROUND if i==0 else LOADING).instantiate() as Node3D
		var bound := _local_bounds(model)
		var centre: Vector2 = BAY_CENTRES[i]
		var at := Vector3(centre.x,0,centre.y)
		var xz := Rect2(bound.position.x+at.x,bound.position.z+at.z,bound.size.x,bound.size.z)
		if not NORTH_BANK.encloses(xz.grow(.011)) or bound.size.y<1.4 or bound.size.y>2.4:
			model.free()
			for row in plans: row.model.free()
			return
		var y_lo := INF
		var y_hi := -INF
		for corner in range(4):
			var p := xz.position + xz.size*Vector2(corner%2,corner/2)
			var h: float = terrain.macro_y(p)
			y_lo = minf(y_lo,h)
			y_hi = maxf(y_hi,h)
		if not is_finite(y_lo) or not is_finite(y_hi) or y_hi-y_lo>.035:
			model.free()
			for row in plans: row.model.free()
			return
		at.y = y_lo - bound.position.y - .005
		plans.append({"model":model,"bound":bound,"at":at,"xz":xz})
	for i in plans.size():
		var row := plans[i]
		var body := StaticBody3D.new()
		body.name = "StagedGroundBay" if i==0 else "StagedLoadingBay"
		body.set_meta("survey_rect_xz", row.xz)
		body.set_meta("survey_role","closed maintenance staging; no climb")
		body.collision_mask = 0
		add_child(body)
		body.global_position = row.at
		body.add_child(row.model)
		var collision := CollisionShape3D.new()
		collision.shape = BoxShape3D.new()
		collision.shape.size = row.bound.size + Vector3(.012,.012,.012)
		collision.position = row.bound.get_center()
		body.add_child(collision)
	installed = true

static func _local_bounds(model: Node3D) -> AABB:
	var answer := AABB()
	var have := false
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var offset := Transform3D.IDENTITY
		var node := part as Node3D
		while node != model:
			offset = node.transform * offset
			node = node.get_parent()
		var rect := offset * part.get_aabb()
		answer = answer.merge(rect) if have else rect
		have = true
	return answer
