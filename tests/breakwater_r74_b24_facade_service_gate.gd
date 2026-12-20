extends SceneTree

const QA = preload("res://examples/breakwater_r74/workshop_b24_facade/B24FacadeServiceQA.tscn")
const MODULE = preload("res://examples/breakwater_r74/workshop_b24_facade/B24FacadeService.tscn")
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)

func _run() -> void:
	var detached := MODULE.instantiate()
	root.add_child(detached)
	await physics_frame
	_check(not detached.installed and detached.get_child_count()==0,"Missing survey host fails closed")
	detached.free()
	var view := QA.instantiate()
	var layer := view.get_node("B24FacadeService")
	view.remove_child(layer)
	root.add_child(view)
	var cap := view.get_node("N04BasinHolds")
	var wall := view.get_node("R71Architecture/B24/south") as Node3D
	for i in 8:
		await physics_frame
	_check(not layer.installed and cap.closed_ready,"Before mounting, original QA holds installed")
	var shapes := view.find_children("*","CollisionShape3D",true,false)
	var lights := view.find_children("*","Light3D",true,false)
	var probes: Array[PhysicsRayQueryParameters3D] = []
	for i in 25:
		for z: float in [68.02,68.10,68.40,68.6,69.2]:
			var x := 2.+i
			probes.append(PhysicsRayQueryParameters3D.create(Vector3(x,3.0,z),Vector3(x,-7.0,z),1))
	for i in 11:
		var p := Vector3(13.5+.1*i,wall.global_position.y+1.2,68.)
		probes.append(PhysicsRayQueryParameters3D.create(p+Vector3.BACK,p+Vector3.FORWARD,1))
	var state := root.world_3d.direct_space_state
	var before: Array[Dictionary] = []
	for probe in probes:
		var hit := state.intersect_ray(probe)
		_check(not hit.is_empty(),"Original native ray resolves")
		before.append(hit)
	view.add_child(layer)
	for i in 7:
		await physics_frame
	_check(layer.installed and layer.witnesses.size()==4, "Four façade assemblies installed: "+layer.status)
	_check(layer.find_children("*","MeshInstance3D",true,false).size()>=8, "Each mount has imported geometry and backing")
	_check(cap.closed_ready, "Native route holds remain closed")
	_check(view.find_children("*","Light3D",true,false)==lights, "No light sources added")
	_check(layer.find_children("*","CollisionObject3D",true,false).is_empty(), "No collision objects in new subtree")
	_check(view.find_children("*","CollisionShape3D",true,false)==shapes, "Collision shapes unchanged after original fixture settles")
	for i in probes.size():
		_check(before[i]==state.intersect_ray(probes[i]), "Native ground or door sample invariant: %d" % i)
	for witness: Dictionary in layer.witnesses:
		_check(witness.min_headroom_m>=3.0 and witness.support_error_m<=.002,"Native survey tolerances: "+witness.id)
	print("B24_FACADE_SERVICE ",JSON.stringify({"checks":checks,"ray_pairs":probes.size(),"placements":layer.witnesses,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
