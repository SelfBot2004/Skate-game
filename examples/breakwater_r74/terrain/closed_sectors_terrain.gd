extends "res://examples/breakwater_r74/terrain/k316_terrain_tiein.gd"
## One macro terrain pipeline. A detached survey operator can clip and
## emit Y04 surfaces but is never added to the tree or allowed to build
## its own MacroFormation or outer terrain collision.
const YardApproach := preload("res://examples/breakwater_r74/va_y04/va_y04_ground.gd")
var _yard_operator: Node3D
var _yard_preflight_ok := false
var survey_ok := false

func _ready() -> void:
	_yard_operator = YardApproach.new()
	_yard_preflight_ok = _yard_operator.prepare_workshop() and _yard_operator.prepare_approach()
	super._ready()
	if not _yard_preflight_ok or not generated:
		push_error("Combined Y04 survey preflight failed; workshop not installed")
		return
	if _yard_operator.yard.is_empty() or _yard_operator.approach.is_empty():
		push_error("Combined Y04 patch did not yield both authored surfaces")
		return
	_yard_operator.build_workshop()
	_yard_operator.build_approach()
	for surface in _yard_operator.get_children():
		_yard_operator.remove_child(surface)
		add_child(surface)
	survey_ok = true
	stats["combined_y04_workshop_triangles"] = _yard_operator.yard.size() / 3
	stats["combined_va_y04_approach_triangles"] = _yard_operator.approach.size() / 3

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var existing := super.cut_additional(polys, cell)
	if not _yard_preflight_ok:
		return existing
	return _yard_operator.cut_additional(existing, cell)

func macro(x: float, z: float) -> float:
	return _yard_operator.macro(x, z)

func _exit_tree() -> void:
	if is_instance_valid(_yard_operator):
		_yard_operator.free()
		_yard_operator = null
