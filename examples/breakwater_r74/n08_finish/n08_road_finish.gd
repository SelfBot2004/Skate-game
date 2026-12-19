extends Node3D
## Applies a wearing course only: no projected mesh, depth offset, or collider.
const SPAN:="N08WestShiftApproach"
const FINISH:=preload("res://examples/breakwater_r74/streets/road_wear/PortRoadReinstatement.tres")
const REPAIRS:=[
	Vector4(99.8,-2.72,.72,.32), # edge crack reinstatement
	Vector4(111.7,1.92,1.09,.59), # irregular filled pothole in used track
	Vector4(121.3,-2.26,-1.86,.67), # linear utility reinstatement
	Vector4(133.85,2.67,.81,.34), # near-kerb water edge repair
	Vector4(143.4,-1.56,.98,.41), # older spot fill
]
var defer_fixture:=false
var installed:=false
var error:=""
var selected:MeshInstance3D
func _ready()->void:
	if not defer_fixture: install_finish()
func install_finish()->void:
	if installed:return
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if terrain==null:
		error="No native terrain"
		return
	var row:Dictionary={}
	for r:Dictionary in terrain.road_rows:
		if r.id==SPAN:row=r
	if row.get("road")!="N08" or row.get("start_m")!=88.75 or row.get("end_m")!=153.25 or row.get("width_m")!=7.:
		error="Not the exact accepted 64.50m N08 capped footprint"
		return
	selected=terrain.get_node_or_null(SPAN+"Carriageway") as MeshInstance3D
	if selected==null or selected.mesh==null:
		error="Target native mesh missing"
		return
	var coords:PackedVector2Array=selected.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var bounds:=Rect2()
	if not coords.is_empty():
		bounds=Rect2(coords[0],Vector2.ZERO)
		for p:Vector2 in coords: bounds=bounds.expand(p)
	if absf(bounds.position.x-88.75)>.001 or absf(bounds.end.x-153.25)>.001 or absf(bounds.position.y+3.5)>.001 or absf(bounds.end.y-3.5)>.001:
		error="Surface UV2 is not surveyed station/offset"
		return
	for p:Vector4 in REPAIRS:
		# Conservative bounds include worn edge noise plus shader shear.
		var half_s:=absf(p.z)+.12
		var half_u:=absf(p.w)+absf(p.z)*.17+.14
		if p.x-half_s<row.start_m+2.5 or p.x+half_s>row.end_m-2.5 or absf(p.y)+half_u>=3.5:
			error="Repair overlaps native kerb or protected approach"
			return
	var patches:=PackedVector4Array(REPAIRS)
	patches.resize(8)
	var mat:=FINISH.duplicate() as ShaderMaterial
	mat.resource_name="N08 north working-port asphalt"
	mat.set_shader_parameter("local_repairs",patches)
	mat.set_shader_parameter("repair_count",REPAIRS.size())
	mat.set_shader_parameter("half_width",3.5)
	mat.set_shader_parameter("service_weather",.64)
	selected.material_override=mat
	installed=true
