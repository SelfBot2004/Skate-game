extends SceneTree
const MAP = preload("res://examples/breakwater_r74/w6_b01_walk/W6B01GatehouseApproachQA.tscn")

func _initialize() -> void: run.call_deferred()
func vec(v: Vector3) -> Array: return [v.x,v.y,v.z]
func ray(space: PhysicsDirectSpaceState3D, a: Vector3,b: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func run() -> void:
	var target := OS.get_environment("B01_TERMINAL_OUT")
	if not target.begins_with("/tmp/") or FileAccess.file_exists(target):
		quit(2)
		return
	var map := MAP.instantiate() as Node3D
	root.add_child(map)
	for tick in 40: await physics_frame
	var holds: Node = map.get_node("RoadBatchHolds")
	var door := map.get_node_or_null("R71Architecture/B01/west/ClosedPreviewDoor") as StaticBody3D
	if not holds.closed_ready or holds.installed.size()!=80 or door==null:
		quit(3)
		return
	var out := {"scope":"unmodified host terminal capture only","original_holds":holds.installed.size(),
		"door_path":str(door.get_path()),"door_transform":str(door.global_transform),"walks":[]}
	var space := map.get_world_3d().direct_space_state
	var normal: Vector3 = door.get_parent().global_basis.z
	var hit := ray(space,door.global_position+normal*.6,door.global_position-normal*.15)
	if hit.get("collider")!=door:
		quit(4)
		return
	for name:String in ["W6B01North","W6B01South"]:
		var walk: Node3D = map.get_node(name)
		if not walk.installed or walk.caps.size()!=2:
			quit(5)
			return
		var collider := walk.pavement_body.get_child(0) as CollisionShape3D
		var faces := (collider.shape as ConcavePolygonShape3D).get_faces()
		var rim := -61.5 if name=="W6B01North" else -58.5
		var touching: Array = []
		var panels: Array = []
		var unique: Dictionary = {}
		for i in range(0,faces.size(),3):
			var tri := PackedVector3Array([collider.to_global(faces[i]),collider.to_global(faces[i+1]),collider.to_global(faces[i+2])])
			var n := 0
			for p: Vector3 in tri:
				if p.z==rim:
					n+=1
					unique[PackedVector3Array([p]).to_byte_array().hex_encode()]=vec(p)
			if n>0: touching.append({"source_vertex":i,"literal_xyz":[vec(tri[0]),vec(tri[1]),vec(tri[2])],
				"terminal_face":n==3,"f32_hex":tri.to_byte_array().hex_encode()})
		for panel: StaticBody3D in walk.caps:
			var shape := panel.get_child(0) as CollisionShape3D
			var box := shape.shape as BoxShape3D
			var count := 0
			for offset: float in [-.84,0.,.84]:
				var p := shape.to_global(Vector3(offset,0,0))
				# The shallow horizontal box axis is the normal, not its width.
				var direction := shape.global_basis.z if box.size.z<box.size.x else shape.global_basis.x
				var wide := shape.global_basis.x if box.size.z<box.size.x else shape.global_basis.z
				p=shape.global_position+wide*offset
				for sign: float in [-1.,1.]:
					if ray(space,p+direction*sign*.28,p-direction*sign*.28).get("collider")==panel:
						count+=1
			if count!=6:
				quit(6)
				return
			panels.append({"name":str(panel.name),"transform":str(panel.global_transform),"size":vec(box.size),"two_way_physical_rays":count})
		if touching.is_empty() or unique.is_empty():
			quit(7)
			return
		out.walks.append({"node":name,"owner":str(walk.pavement_body.name),"rim_z":rim,
			"vertices":unique,"touching_triangles":touching,"panels":panels})
	var file := FileAccess.open(target,FileAccess.WRITE)
	if file==null:
		quit(8)
		return
	file.store_string(JSON.stringify(out))
	file.close()
	print("B01_TERMINAL_CAPTURE ",JSON.stringify({"panels":4,"rays":24,"original_road_caps":80,"walks":out.walks.size()}))
	quit()
