extends Node3D
## Standalone asphalt grading specimen. Not added to any world scene.
const DATA := "res://examples/breakwater_r74/n04_va_y04/n04-va-y04-grade.json"
const CAP_DEPTH := .16
var source:Dictionary
var paved:StaticBody3D
var holds:Array[StaticBody3D]=[]

static func v3(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

func add_box(origin:Vector3,axis:Vector2,width:float)->void:
	var panel:=StaticBody3D.new()
	panel.name="ClosedPortal%d"%holds.size()
	panel.collision_layer=1
	panel.collision_mask=0
	add_child(panel)
	panel.position=origin+Vector3.UP*.41
	panel.rotation.y=atan2(-axis.y,axis.x)
	var leaf:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(width,1.12,CAP_DEPTH)
	leaf.shape=box
	panel.add_child(leaf)
	var view:=MeshInstance3D.new()
	var metal:=StandardMaterial3D.new()
	metal.albedo_color=Color("#b59742")
	metal.roughness=.61
	var mesh:=BoxMesh.new()
	mesh.size=box.size
	view.mesh=mesh
	view.material_override=metal
	panel.add_child(view)
	holds.append(panel)

func _ready()->void:
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not parsed is Dictionary or parsed.get("status")!="HELD_NATIVE_ASPHALT_KERNEL_ONLY":
		push_error("Invalid N04 grade specimen")
		return
	source=parsed
	var topo:=PackedVector3Array()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face:Array in source.asphalt_triangle_faces:
		for raw:Array in face:
			var p:=v3(raw)
			topo.append(p)
			st.set_uv(Vector2(p.x,p.z)*.4)
			st.add_vertex(p)
	st.generate_normals()
	var view:=MeshInstance3D.new()
	view.name="N04VAY04Asphalt"
	view.mesh=st.commit()
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color("#46494b")
	surface.roughness=.96
	view.material_override=surface
	add_child(view)
	paved=StaticBody3D.new()
	paved.name="SingleGradeAsphaltCollision"
	paved.collision_layer=1
	paved.collision_mask=0
	var collision:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(topo)
	collision.shape=shape
	paved.add_child(collision)
	add_child(paved)
	for row:Array in source.cap_specs:
		add_box(v3(row[0]),Vector2(row[1][0],row[1][1]),row[2])
