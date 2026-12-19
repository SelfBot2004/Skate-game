extends Node3D
## Sealed, flush visual inspection cover at the real low point. It reuses a
## subset of the existing collision triangles with a display-only offset.
const ANCHOR := Vector2(-183.,194.)
const OFFSET := .0028
const OUTER_RANGE := .78
var installed := false
var triangle_count := 0

func _ready() -> void:
	var terrain := get_node_or_null("../R74Terrain")
	var bowl := terrain.get_node_or_null("H03Bowl") if terrain!=null else null
	if bowl==null or not terrain.h03_generated:
		return
	var body: StaticBody3D = bowl.get_node_or_null("Collision")
	if body==null or body.get_child_count()!=1:
		return
	var col: CollisionShape3D = body.get_child(0)
	var shape := col.shape as ConcavePolygonShape3D
	if shape==null or absf(terrain.h03_surface_y(ANCHOR)+5.291)>.001:
		return
	var scene_faces := shape.get_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://examples/breakwater_r74/h03_perimeter/h03_sump_cover.gdshader")
	mat.set_shader_parameter("anchor",ANCHOR)
	st.set_material(mat)
	for i in range(0,scene_faces.size(),3):
		var a := scene_faces[i]
		var b := scene_faces[i+1]
		var c := scene_faces[i+2]
		var p := col.to_global((a+b+c)/3.)
		if Vector2(absf(p.x-ANCHOR.x),absf(p.z-ANCHOR.y)).length()>OUTER_RANGE:
			continue
		for v: Vector3 in [a,b,c]:
			st.add_vertex(to_local(col.to_global(v))+Vector3.UP*OFFSET)
		triangle_count+=1
	if triangle_count<16:
		return
	st.generate_normals()
	var cover := MeshInstance3D.new()
	cover.name = "SetInCastIronCover"
	cover.mesh = st.commit()
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cover)
	installed = true
