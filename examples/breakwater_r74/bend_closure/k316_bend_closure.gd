extends Node3D
## Survey-fixed, closed-testing-only collision. No terrain edits, key to open,
## switch to enter the pit, or route priority assigned to N02.
const OLD_RETURN := Vector2(-226.22,166.75)
const NW_RETURN := Vector2(-226.22,165.65)
const END_RETURN := Vector2(-208.5,165.65)
const END_XZ := Vector2(-211.3,153.8)
const END_TANGENT := Vector2(0.707106781,-0.707106781)
const END_WIDTH := 4.85
const FENCE_H := 1.24
const DEPTH := 0.12
const STEEL := Color("#696d6a")
const ZINC := Color("#aeb8b3")
const WARNING := Color("#d4a741")

@export_node_path("Node3D") var terrain_path := NodePath("../R74Terrain")

var generated := false
var rails := {}

func _ready() -> void:
	var terrain := get_node_or_null(terrain_path)
	if terrain == null or not terrain.has_method("macro_y"):
		return
	if terrain.get_node_or_null("MacroFormationCollision") == null:
		return
	# No bridge across the inactive branch: run a physical return outside the
	# lip. The old roofless fence reaches the same centreline and same Z joint.
	var start_y: float = terrain.macro_y(OLD_RETURN)
	var turn_y: float = terrain.macro_y(NW_RETURN)
	var return_y: float = terrain.macro_y(END_RETURN)
	var end_y: float = terrain.macro_y(END_XZ)
	if not (is_finite(start_y) and is_finite(turn_y) and is_finite(return_y) and is_finite(end_y)):
		return
	# The fence runs as two prisms with a full miter elbow column. Their
	# physical panel is visible as a steel security grille from both sides.
	guard("BowlOldWeld",OLD_RETURN,NW_RETURN,minf(start_y,turn_y)-.12,false)
	guard("BowlNorthReturn",NW_RETURN,END_RETURN,minf(turn_y,return_y)-.12,false)
	var normal := Vector2(-END_TANGENT.y,END_TANGENT.x)
	var stop := END_XZ + END_TANGENT*.085
	var left := stop-normal*END_WIDTH*.5
	var right := stop+normal*END_WIDTH*.5
	guard("N02EndStop",left,right,end_y-.14,true)
	generated = true

func _meshbox(dst: ArrayMesh, center: Vector3, size: Vector3, color: Color) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	var arrays := cube.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		vertices[i] += center
	arrays[Mesh.ARRAY_VERTEX] = vertices
	if not rails.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = .49 if color != WARNING else .08
		m.roughness = .67
		rails[color] = m
	# Callers group multi-box assets into one ArrayMesh surface per material.
	# This only runs on first entry, not in physics/process ticks.
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	if dst.get_surface_count() > 0:
		st.append_from(dst,0,Transform3D.IDENTITY)
		dst.clear_surfaces()
	st.set_material(rails[color])
	st.commit(dst)

func guard(label: String,a: Vector2,b: Vector2,bottom: float,terminal: bool) -> void:
	var line := b-a
	var span := line.length()
	var mid := (a+b)*.5
	var body := StaticBody3D.new()
	body.name = label
	body.collision_mask = 0
	body.position = Vector3(mid.x,bottom,mid.y)
	body.rotation.y = -atan2(line.y,line.x)
	body.add_to_group(&"k316_bend_terminal_guard" if terminal else &"k316_bend_bowl_guard")
	add_child(body)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# Extend half the thickness at each return endpoint. The resulting
	# perpendicular volumes physically overlap at the elbow, with no mid-air
	# seam, and just .06m over the existing held barrier.
	box.size = Vector3(span+DEPTH,FENCE_H,DEPTH)
	collider.shape = box
	collider.position.y = FENCE_H*.5
	body.add_child(collider)
	var meshes := {STEEL:ArrayMesh.new(), ZINC:ArrayMesh.new(), WARNING:ArrayMesh.new()}
	var steps := maxi(1,ceili(span/1.65))
	for j in steps+1:
		var x := lerpf(-span*.5,span*.5,float(j)/steps)
		_meshbox(meshes[STEEL],Vector3(x,.63,0),Vector3(.072,1.22,.082),STEEL)
		_meshbox(meshes[ZINC],Vector3(x,1.216,0),Vector3(.093,.033,.10),ZINC)
		_meshbox(meshes[STEEL],Vector3(x,.12,0),Vector3(.21,.075,.23),STEEL)
	for y in [.22,.61,1.16]:
		_meshbox(meshes[ZINC],Vector3(0,y,0),Vector3(span+.05,.045,.078),ZINC)
	var slots := maxi(1,ceili(span/.14))
	for j in slots:
		var x := lerpf(-span*.5,span*.5,(float(j)+.5)/slots)
		_meshbox(meshes[STEEL],Vector3(x,.677,0),Vector3(.012,.94,.018),STEEL)
	if terminal:
		_meshbox(meshes[WARNING],Vector3(0,.61,0),Vector3(span,.13,.099),WARNING)
		for j in 9:
			var x := lerpf(-span*.46,span*.46,float(j)/8.0)
			_meshbox(meshes[STEEL],Vector3(x,.61,0),Vector3(.24,.13,.111),STEEL)
		add_notice(body,Vector3(0,.91,.105),"N02 CROSSING CLOSED")
	elif label == "BowlNorthReturn":
		add_notice(body,Vector3(-span*.405,.94,-.105),"BOWL CLOSED",true)
	for shade: Color in meshes:
		if meshes[shade].get_surface_count() == 0:
			continue
		var view := MeshInstance3D.new()
		view.mesh = meshes[shade]
		body.add_child(view)

func add_notice(owner: Node3D,pos: Vector3,words: String,reverse:=false) -> void:
	var sign := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(1.42,.27,.024)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#303b3a")
	paint.roughness = .7
	plate.material = paint
	sign.mesh = plate
	sign.position = pos
	owner.add_child(sign)
	var nameplate := Label3D.new()
	nameplate.text = words
	nameplate.font_size = 30
	nameplate.pixel_size = .0022
	nameplate.outline_size = 0
	nameplate.double_sided = false
	nameplate.modulate = Color("#fae7aa")
	if reverse:
		nameplate.rotation.y = PI
	nameplate.position.z = -.017 if reverse else .017
	sign.add_child(nameplate)
