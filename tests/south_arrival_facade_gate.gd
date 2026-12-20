extends SceneTree
const SCENE:=preload("res://examples/breakwater_r74/south_arrival/SouthArrivalFacadeQA.tscn")

func _initialize()->void:
	run.call_deferred()

func fingerprint(arch:Node3D)->Dictionary:
	var out:Dictionary={}
	for body:StaticBody3D in arch.find_children("*","StaticBody3D",true,false):
		var c:=body.get_child(0) as CollisionShape3D
		if c and c.shape is BoxShape3D:
			out[str(arch.get_path_to(body))]=[body.global_transform,body.collision_layer,c.shape.size]
	return out

func run()->void:
	var stage:=SCENE.instantiate()
	var kit:=stage.get_node("SouthArrival")
	kit.owner = null
	stage.remove_child(kit)
	root.add_child(stage)
	for i in 3:await physics_frame
	var arch:=stage.get_node("R71Architecture") as Node3D
	var before:=fingerprint(arch)
	stage.add_child(kit)
	for i in 8:await physics_frame
	var errors:Array[String]=[]
	if kit.witnesses.size()!=4:errors.append(kit.status)
	if before!=fingerprint(arch):errors.append("Native architecture mutated")
	if not kit.find_children("*","CollisionObject3D",true,false).is_empty():
		errors.append("Visual kit introduced collision")
	if not kit.find_children("*","Light3D",true,false).is_empty():
		errors.append("Unexpected runtime lighting cost")
	print("SOUTH_ARRIVAL_FACADE ",JSON.stringify({"preserved_facade_solids":before.size(),
		"support_rays":kit.witnesses.size()*9,"placement_records":kit.witnesses,"errors":errors}))
	quit(int(not errors.is_empty()))
