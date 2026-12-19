extends Node3D
## Selectable integration module. All coordinates are already Godot X/east, Z/south.
## Layer 1 is a prototype facade barrier, not a route/terrain qualification.
const THICK := 0.32
const DOOR_W := 1.4 # Preview dimensions, not a construction schedule.
const DOOR_H := 2.3
const RECESS := 0.48
const BLOCKOUT_LAYER := 1
const FacadeFinish = preload("facade_finish.gd")
@export var finish_staff_and_rail_facades := true

func _ready() -> void:
	var data := FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("data.json"))
	var records: Dictionary = JSON.parse_string(data)
	for row: Dictionary in records.buildings:
		_build(row)

func _build(row: Dictionary) -> void:
	var root := Node3D.new()
	root.name = row.id
	add_child(root)
	root.set_meta("source_record", row)
	var b: Array = row.bounds
	root.position = Vector3((b[0] + b[2]) / 2.0, row.floor, (b[1] + b[3]) / 2.0)
	var hx: float = (b[2] - b[0]) / 2.0
	var hz: float = (b[3] - b[1]) / 2.0
	var e: float = row.roof.eaves_height_m
	var door := Vector3(row.door[0], row.floor, row.door[1]) - root.position
	for face: String in ["west", "east", "north", "south"]:
		var wall := Node3D.new()
		wall.name = face
		root.add_child(wall)
		var half: float
		match face:
			"north":
				wall.position.z = -hz
				wall.rotation.y = PI
				half = hx
			"south":
				wall.position.z = hz
				half = hx
			"east":
				wall.position.x = hx
				wall.rotation.y = PI / 2
				half = hz
			"west":
				wall.position.x = -hx
				wall.rotation.y = -PI / 2
				half = hz
		var material := Color("#818c8c")
		if face != row.face:
			_box(wall, "Wall", Vector3(0, e/2, -THICK/2), Vector3(half*2,e,THICK), material)
			continue
		var d: float = (wall.transform.affine_inverse() * door).x
		var a := d - DOOR_W / 2
		var c := d + DOOR_W / 2
		_box(wall, "LeftJamb", Vector3((a-half)/2, e/2, -THICK/2), Vector3(a+half,e,THICK), material)
		_box(wall, "RightJamb", Vector3((c+half)/2,e/2,-THICK/2), Vector3(half-c,e,THICK), material)
		_box(wall, "Header", Vector3(d,(DOOR_H+e)/2,-THICK/2),Vector3(DOOR_W,e-DOOR_H,THICK),material)
		_box(wall, "ClosedPreviewDoor",Vector3(d,DOOR_H/2,-RECESS-.06),Vector3(DOOR_W,DOOR_H,.12),Color("#3e5557"))
		# Reveal closes the gap between each outer jamb and the deliberately locked door.
		for sign_x: float in [-1.0, 1.0]:
			_box(wall, "RevealL" if sign_x < 0.0 else "RevealR",Vector3(d+sign_x*(DOOR_W/2+.05),DOOR_H/2,-(RECESS+THICK)/2),Vector3(.1,DOOR_H,RECESS-THICK),material)
		# Fill the shallow overhead reveal; preview door stays closed.
		_box(wall, "Soffit", Vector3(d,DOOR_H+.06,-(RECESS+THICK)/2),Vector3(DOOR_W,.12,RECESS-THICK),material)
		var access := Marker3D.new()
		access.name = row.access_id
		wall.add_child(access)
		access.position.x = d
	_roof(root, row, hx, hz, e)
	if finish_staff_and_rail_facades and row.id in ["B03", "B25"]:
		FacadeFinish.new().apply(root, row.id)

func _box(parent: Node3D, id: String, center: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = id
	parent.add_child(body)
	body.position = center
	body.collision_layer = BLOCKOUT_LAYER
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	visual.mesh = mesh
	body.add_child(visual)

func _roof(parent: Node3D, row: Dictionary, hx: float, hz: float, e: float) -> void:
	# Silhouettes honor the envelope and rise. No rideable roof collision, deck, or access implied.
	var rise: float = row.roof.roof_rise_m
	var envelope_x := hx
	var slope_span := hz
	var rot := 0.0
	if rise > 0.0:
		var slope_factor := 1.0 if row.roof.roof_type == "dual-pitch" else 2.0
		var pitch := deg_to_rad(row.roof.roof_pitch_deg)
		var error_x := absf(atan(rise / (hx*slope_factor)) - pitch)
		var error_z := absf(atan(rise / (hz*slope_factor)) - pitch)
		if error_x < error_z:
			envelope_x = hz
			slope_span = hx
			rot = PI/2.0
	# Span is inferred by closest published pitch; the plan does not specify ridge direction.
	var profile: Array[Vector2] = [Vector2(-slope_span,e-.18),Vector2(slope_span,e-.18)]
	if row.roof.roof_type == "dual-pitch":
		profile.append_array([Vector2(slope_span,e),Vector2(0,e+rise),Vector2(-slope_span,e)])
	else:
		profile.append_array([Vector2(slope_span,e+rise),Vector2(-slope_span,e)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		for i: int in range(1,profile.size()-1):
			for j: int in ([0,i+1,i] if side < 0.0 else [0,i,i+1]):
				st.add_vertex(Vector3(side*envelope_x,profile[j].y,profile[j].x))
	for i: int in range(profile.size()):
		var u: Vector2 = profile[i]
		var v: Vector2 = profile[(i+1)%profile.size()]
		var a := Vector3(-envelope_x,u.y,u.x)
		var b := Vector3(envelope_x,u.y,u.x)
		var c := Vector3(envelope_x,v.y,v.x)
		var d := Vector3(-envelope_x,v.y,v.x)
		for vertex: Vector3 in [a,c,b,a,d,c]:
			st.add_vertex(vertex)
	st.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#53666f")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(material)
	var visual := MeshInstance3D.new()
	visual.name = "RoofEnvelope"
	visual.rotation.y = rot
	visual.mesh = st.commit()
	parent.add_child(visual)
