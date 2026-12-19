extends "res://examples/breakwater_r74/y04_closed/y04_terrain.gd"
## Exact VA-Y04 closed stub along the authored approach, short of N04.
## Keep only one terrain replacement. Gate, N04 and verge remain held.
const ASPHALT := preload("res://art/bd04/asphalt033/surface_4k.webp")
var outline := PackedVector2Array()
var outline_rect: Rect2
var approach := PackedVector3Array()
var cap_signoff := false
var source: Dictionary

func _ready() -> void:
	if not prepare_approach():
		push_error("VA-Y04 approach preflight mismatch; no apron or approach cut")
		return
	super._ready()
	if not generated or approach.is_empty():
		return
	build_approach()
	cap_signoff = true

func prepare_approach() -> bool:
	source = load_json("res://examples/breakwater_r74/va_y04/VA_Y04.json")
	outline.clear()
	return preflight()

func as_xz(row: Array) -> Vector2:
	return Vector2(row[0],row[1])

func preflight() -> bool:
	if source.get("corridor_outline_xz",[]).size()!=4 or float(source.get("width_m",0))!=6.0:
		return false
	var master := load_json(PLAN)
	var correction := load_json("res://docs/breakwater-docks/R7.1/R7_3_Whole_Map_Corrections.json")
	var overlay := load_json(OVERLAY)
	var original_road := false
	for o: Dictionary in master.get("items",[]):
		if o.id!="N04": continue
		var p: Array = o.points
		for i in range(p.size()-1):
			if as_xz(p[i])==as_xz(source.reserved_n04_baseline[0]) and as_xz(p[i+1])==as_xz(source.reserved_n04_baseline[1]) and float(o.width)==7.0:
				original_road=true
	var connector_checked := false
	for o: Dictionary in correction.get("vehicle_apron_connectors",[]):
		if o.id=="VA-Y04" and o.road=="N04" and o.yard=="Y04" and float(o.width)==6.0:
			connector_checked=as_xz(o.points.front()).distance_to(as_xz(source.source_road_anchor_xz))<.001 and as_xz(o.points.back())==Vector2(-89.,215.)
	var graded := false
	for o: Dictionary in overlay.get("terrain_profile_overrides",[]):
		if o.id=="VA-Y04" and float(o.width_m)==6.0:
			var a: Array=o.stations_m_x_z_y.front()
			var b: Array=o.stations_m_x_z_y.back()
			graded=Vector2(a[1],a[2]).distance_to(as_xz(source.source_road_anchor_xz))<.001 and Vector2(b[1],b[2])==Vector2(-89.,215.)
	if not original_road or not connector_checked or not graded:
		return false
	var road_a:=as_xz(source.reserved_n04_baseline[0])
	var road_b:=as_xz(source.reserved_n04_baseline[1])
	var road_tan: Vector2=(road_b-road_a).normalized()
	var road_west:=Vector2(-road_tan.y,road_tan.x)
	var gate:=Vector2(-89.,215.)
	var corridor_tan: Vector2=(as_xz(source.source_road_anchor_xz)-gate).normalized()
	var perpendicular:=Vector2(-corridor_tan.y,corridor_tan.x)
	for i in 4:
		var p:=as_xz(source.corridor_outline_xz[i])
		if absf(absf(perpendicular.dot(p-gate))-3.0)>.002:
			return false
		if i in [0,3] and absf(p.x-ROOM.end.x)>.001:
			return false
		if i in [1,2] and absf(road_west.dot(p-road_a)-5.75)>.002:
			return false
		outline.append(p)
	outline_rect=Rect2(outline[0],Vector2.ZERO)
	for p in outline:
		outline_rect=outline_rect.expand(p)
	return not Geometry2D.is_polygon_clockwise(outline)

func clip_plane(poly: Array,a: Vector2,b: Vector2,keep: float) -> Array:
	if poly.is_empty(): return []
	var retained: Array = []
	var prev: Vector3 = poly.back()
	var edge:=b-a
	for next: Vector3 in poly:
		var dp:=edge.cross(Vector2(prev.x,prev.z)-a)*keep
		var dc:=edge.cross(Vector2(next.x,next.z)-a)*keep
		if (dp>=0) != (dc>=0):
			retained.append(prev.lerp(next,dp/(dp-dc)))
		if dc>=0: retained.append(next)
		prev=next
	return retained

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var after_yard: Array=super.cut_additional(polys,cell)
	if not cell.intersects(outline_rect): return after_yard
	var retained: Array=[]
	for poly: Array in after_yard:
		var inside: Array=poly
		for n in 4:
			var a:=outline[n]
			var b:=outline[(n+1)%4]
			retained.append(clip_plane(inside,a,b,-1.0))
			inside=clip_plane(inside,a,b,1.0)
		for j in range(1,inside.size()-1):
			var a: Vector3=inside[0]
			var b: Vector3=inside[j]
			var c: Vector3=inside[j+1]
			if (b-a).cross(c-a).length_squared()>.00000001:
				approach.append(a)
				approach.append(b)
				approach.append(c)
	return retained

func build_approach() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in approach:
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)
	st.generate_normals()
	st.generate_tangents()
	var view:=MeshInstance3D.new()
	view.name="VA_Y04HeldApproachPaving"
	view.mesh=st.commit()
	var material:=StandardMaterial3D.new()
	material.albedo_texture=ASPHALT
	material.albedo_color=Color("#888780")
	material.roughness=.94
	material.uv1_scale=Vector3(.45,.45,.45)
	view.material_override=material
	add_child(view)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(approach)
	var leaf:=CollisionShape3D.new()
	leaf.shape=shape
	var body:=StaticBody3D.new()
	body.name="VA_Y04HeldApproachSurface"
	body.collision_layer=1
	body.collision_mask=0
	body.add_child(leaf)
	add_child(body)
