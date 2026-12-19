extends "res://examples/breakwater_r74/terrain/p75_road_terrain.gd"
## One owner. Raw raster facets are partitioned at the exact supplied rotated
## footprint and rear strip. No paved driveway, lane, or staff connection.
const P75_FINISH := preload("res://examples/breakwater_r74/p75_court/p75_staff_court.gdshader")
const P75_CONCRETE := preload("res://art/bd04/phase22/concrete_Diffuse.jpg")
var p75_installed := false
var p75_span := Vector2.ZERO
var p75_anchor := Vector2.ZERO
var p75_u := Vector2.ZERO
var p75_v := Vector2.ZERO
var p75_bounds := Rect2()
var _p75_court := PackedVector3Array()
var _p75_rear := PackedVector3Array()
var _p75_checked := false
var _p75_valid := false

func _p75_poly(row: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var geom: Dictionary = row.get("geometry",{})
	if not geom.get("coordinates",[]).is_empty():
		for xy: Array in geom.coordinates[0]:
			out.append(Vector2(xy[0],xy[1]))
	if out.size() == 5 and out[0].is_equal_approx(out[4]):
		out.remove_at(4)
	return out

func _p75_plan() -> bool:
	var rows: Dictionary = {}
	for row: Dictionary in load_json(PLAN).get("items",[]):
		if String(row.id).begins_with("P75"):
			rows[row.id] = row
	if not rows.has_all(["P75","P75-REAR","P75-D","P75-W","P75-01","P75-02","P75-03","P75-04","P75-05"]):
		return false
	var court := _p75_poly(rows["P75"])
	var rear := _p75_poly(rows["P75-REAR"])
	if court.size()!=4 or rear.size()!=4:
		return false
	p75_anchor=court[1]
	p75_u=(court[2]-court[1]).normalized()
	p75_v=(court[0]-court[1]).normalized()
	p75_span=Vector2(court[2].distance_to(court[1]),court[0].distance_to(court[1]))
	p75_bounds=Rect2(court[0],Vector2.ZERO)
	for point: Vector2 in court:
		p75_bounds=p75_bounds.expand(point)
	var w:=p75_span.x
	var d:=p75_span.y
	if absf(w-15.2)>.00015 or absf(d-13.0)>.00015 or absf(p75_u.dot(p75_v))>.0001:
		return false
	for i in 4:
		if p75_to_xz([Vector2(0,d),Vector2.ZERO,Vector2(w,0),Vector2(w,d)][i]).distance_to(court[i])>.00015:
			return false
	for i in 4:
		if p75_to_xz([Vector2(0,2),Vector2.ZERO,Vector2(w,0),Vector2(w,2)][i]).distance_to(rear[i])>.00015:
			return false
	# Bay rear edges are already exactly at v=2 in the supplied coordinates.
	# Preserve all four 2.5m widths and the wider concept transfer bay.
	var planned_bay_start: float = p75_local(_p75_poly(rows["P75-01"])[1]).y
	var planned_bay_end: float = p75_local(_p75_poly(rows["P75-01"])[0]).y
	return absf(planned_bay_start-2.)<.00015 and absf(planned_bay_end-planned_bay_start-5.)<.0001

func p75_local(p: Vector2) -> Vector2:
	var delta:=p-p75_anchor
	return Vector2(delta.dot(p75_u),delta.dot(p75_v))

func p75_to_xz(p:Vector2) -> Vector2:
	return p75_anchor + p75_u*p.x + p75_v*p.y

func p75_surface_y(x: float,z: float) -> float:
	return macro_y(Vector2(x,z))

func _p75_coord(a: Vector3, axis: int) -> float:
	return p75_local(Vector2(a.x,a.z))[axis]

func _p75_clip(poly: Array, axis: int, limit: float, sign_side: float) -> Array:
	if poly.is_empty():
		return []
	var prev: Vector3=poly.back()
	var dp:=(_p75_coord(prev,axis)-limit)*sign_side
	var clipped:Array=[]
	for point: Vector3 in poly:
		var dq:=(_p75_coord(point,axis)-limit)*sign_side
		if (dp>=0.)!=(dq>=0.):
			clipped.append(prev.lerp(point,dp/(dp-dq)))
		if dq>=0.: clipped.append(point)
		prev=point
		dp=dq
	return clipped

func _p75_faces_inside(poly: Array) -> Array:
	return _p75_clip(_p75_clip(_p75_clip(_p75_clip(poly,0,0.,1.),0,p75_span.x,-1.),1,0.,1.),1,p75_span.y,-1.)

func _p75_remove(poly:Array) -> Array:
	if not _has_area(_p75_faces_inside(poly)):return [poly]
	var out:Array=[]
	for row:Array in [[0,0.,1.],[0,p75_span.x,-1.],[1,0.,1.],[1,p75_span.y,-1.]]:
		var outside:=_p75_clip(poly,row[0],row[1],-row[2])
		if _has_area(outside):out.append(outside)
		poly=_p75_clip(poly,row[0],row[1],row[2])
	return out

func _p75_raw_faces() -> void:
	var origin:=Vector2(grid.x_origin,grid.z_origin)
	var step:=float(grid.step)
	var lo:=(p75_bounds.position-origin)/step
	var hi:=(p75_bounds.end-origin)/step
	for iz in range(floori(lo.y),ceili(hi.y)):
		for ix in range(floori(lo.x),ceili(hi.x)):
			var at:=origin+Vector2(ix,iz)*step
			var a:Vector3=point_at(at,grid.rows_z_cols_x[iz][ix])
			var b:Vector3=point_at(at+Vector2(step,0),grid.rows_z_cols_x[iz][ix+1])
			var c:Vector3=point_at(at+Vector2(0,step),grid.rows_z_cols_x[iz+1][ix])
			var d:Vector3=point_at(at+Vector2(step,step),grid.rows_z_cols_x[iz+1][ix+1])
			for tri: Array in [[a,b,c],[b,d,c]]:
				var hit:=_p75_faces_inside(tri)
				if _has_area(hit):
					_weigh_emit_poly(_p75_clip(hit,1,2.,1.),_p75_court)
					_weigh_emit_poly(_p75_clip(hit,1,2.,-1.),_p75_rear)

func _p75_overlap() -> bool:
	var court:=PackedVector2Array()
	for local: Vector2 in [Vector2.ZERO,Vector2(p75_span.x,0),p75_span,Vector2(0,p75_span.y)]:
		court.append(p75_to_xz(local))
	var cuts:Array=_n02_ready_cuts.duplicate()
	var road:Variant=get("_p75_road_cuts")
	if road is Array:cuts.append_array(road)
	for row: Dictionary in cuts:
		if not p75_bounds.intersects(row.bounds): continue
		var slice:=PackedVector2Array()
		for p: Vector3 in row.verts:slice.append(Vector2(p.x,p.z))
		for polygon in Geometry2D.intersect_polygons(court,slice):
			if polygon.size()>=3:return true
	return false

func cut_additional(polys:Array,cell:Rect2) -> Array:
	var out:=super.cut_additional(polys,cell)
	if not _p75_checked:
		_p75_checked=true
		var surveyed:=_p75_plan()
		var conflict:=_p75_overlap() if surveyed else false
		_p75_valid=surveyed and not conflict
		if not _p75_valid:print("P75 preflight source: ",surveyed," overlap: ",conflict," span: ",p75_span)
		if _p75_valid:
			_p75_raw_faces()
			_p75_valid=absf(_weigh_area(_p75_court)-p75_span.x*11.)<.0015 and absf(_weigh_area(_p75_rear)-p75_span.x*2.)<.0015
			if not _p75_valid:print("P75 facet areas ",_weigh_area(_p75_court)," ",_weigh_area(_p75_rear)," expected ",p75_span.x*11.," ",p75_span.x*2.)
	if not _p75_valid or not p75_bounds.intersects(cell):return out
	var kept: Array=[]
	for shape: Array in out:
		kept.append_array(_p75_remove(shape))
	return kept

func _p75_emit(name_of: String, verts: PackedVector3Array, paving: bool) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for at: Vector3 in verts:
		st.set_uv(Vector2(at.x,at.z)*.5)
		st.set_uv2(p75_local(Vector2(at.x,at.z)))
		st.add_vertex(at)
	st.generate_normals()
	st.generate_tangents()
	var mesh:=MeshInstance3D.new()
	mesh.name=name_of
	mesh.mesh=st.commit()
	add_child(mesh)
	if paving:
		var m:=ShaderMaterial.new()
		m.shader=P75_FINISH
		mesh.material_override=m
	else:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(.66,.65,.588)
		m.albedo_texture=P75_CONCRETE
		m.roughness=.92
		mesh.material_override=m
	var body:=StaticBody3D.new()
	body.name="Collision"
	body.collision_mask=0
	mesh.add_child(body)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(verts)
	var n:=CollisionShape3D.new()
	n.shape=shape
	body.add_child(n)

func _ready() -> void:
	super._ready()
	if not generated or not _p75_valid:
		push_warning("P75 held staff court failed preflight; no court or access emitted.")
		return
	_p75_emit("P75CourtPavement",_p75_court,true)
	_p75_emit("P75RearWalk",_p75_rear,false)
	_p75_add_drive_hold()
	p75_installed=true

func _p75_bar(part: String,parent: Node3D,at:Vector3,dims:Vector3,col:Color) -> void:
	var node:=MeshInstance3D.new()
	node.name=part
	var mesh:=BoxMesh.new()
	mesh.size=dims
	node.mesh=mesh
	var m:=StandardMaterial3D.new()
	m.albedo_color=col
	m.roughness=.86
	node.material_override=m
	node.position=at
	parent.add_child(node)

func _p75_add_drive_hold() -> void:
	var marker:=p75_to_xz(Vector2(7.60,12.42))
	var h:=p75_surface_y(marker.x,marker.y)
	var marker_y:=h+.385
	var slope:=absf(p75_surface_y(p75_to_xz(Vector2(10.5,12.42)).x,p75_to_xz(Vector2(10.5,12.42)).y)-h)
	var barrier:=StaticBody3D.new()
	barrier.name="P75DriveHold"
	barrier.position=Vector3(marker.x,marker_y,marker.y)
	barrier.rotation.y=-p75_u.angle()
	barrier.collision_mask=0
	add_child(barrier)
	var c:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(5.58,.94+slope,.24)
	c.shape=box
	barrier.add_child(c)
	var zinc:=Color(.43,.46,.45)
	var steel:=Color(.29,.32,.32)
	_p75_bar("UpperBoxRail",barrier,Vector3(0,.40,0),Vector3(5.58,.11,.155),zinc)
	_p75_bar("LowerBoxRail",barrier,Vector3(0,-.2,0),Vector3(5.58,.12,.15),steel)
	for i in 3:
		var u:=(-2.66+2.66*float(i))
		_p75_bar("Upright%d"%i,barrier,Vector3(u,.04,0),Vector3(.105,.85,.15),steel)
		_p75_bar("Shoe%d"%i,barrier,Vector3(u,-.39,0),Vector3(.24,.12,.24),zinc)
	for i in 17:
		var u:float=-2.64+float(i)*.33
		_p75_bar("SafetyFace%d"%i,barrier,Vector3(u,.30,0),Vector3(.28,.107,.172),Color(.69,.466,.11) if i%2==0 else Color(.13,.15,.145))
	for i in 12:
		_p75_bar("Picket%d"%i,barrier,Vector3(-2.43+float(i)*.44,.043,0),Vector3(.036,.50,.046),zinc)
	stats["p75_closed_hold_width_m"]=5.58
