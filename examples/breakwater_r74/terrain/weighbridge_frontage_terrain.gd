extends "res://examples/breakwater_r74/terrain/n02_closed_road_terrain.gd"
## No independent macro shell. Clipped survey facets supply the inert yard
## and sample plate. B10 is a closed step/threshold inspection, not a ramp.
const B10_BOUNDS := Rect2(-202.,151.,17.,12.)
const B10_LANDING := Rect2(-185.,156.1,1.5,1.8)
const B10_REVEAL := Rect2(-185.48,156.3,.48,1.4)
const B10_FINISHED_Y := .874
const Y08_BOUNDS := Rect2(-181.,153.,23.,11.)
const Y08_DECK := Rect2(-178.5,157.1,18.,3.)
const CONCRETE_MAP := preload("res://art/bd04/phase22/concrete_Diffuse.jpg")
const CONCRETE_NORMAL_MAP := preload("res://art/bd04/phase22/concrete_nor_gl.jpg")
var weighbridge_installed := false
var _weigh_source_ok := false
var _weigh_fit_checked := false
var _weigh_hardstand := PackedVector3Array()
var _weigh_deck := PackedVector3Array()

func _ready() -> void:
	_weigh_source_ok = _weigh_plan_matches()
	var deck_area := 0.
	if _weigh_source_ok:
		grid = load_json(TERRAIN).grid
		_weigh_build_y08_facets()
		var yard_area := _weigh_area(_weigh_hardstand)
		deck_area = _weigh_area(_weigh_deck)
		# Validate the complete replacement before allowing the original
		# macro builder to cut the footprint. Failed metadata, empty /
		# corrupt source facets or overlap cannot leave a hole.
		_weigh_source_ok = absf(yard_area+deck_area-Y08_BOUNDS.get_area())<=.001 \
			and absf(deck_area-Y08_DECK.get_area())<=.001
	super._ready()
	if not _weigh_source_ok:
		push_warning("B10/Y08 closed fixture did not pass fit preflight; no Y08/B10 terrain cut")
		return
	if not generated or not n02_installed:
		push_warning("B10/Y08 closed fixture unavailable: base district not generated")
		return
	_weigh_make("Y08WeighHardstand",_weigh_hardstand,Color("#92958c"),true)
	_weigh_make("Y08WeighDeck",_weigh_deck,Color("#535854"),false)
	_weigh_build_landing()
	stats["y08_hardstand_triangles"]=_weigh_hardstand.size()/3
	stats["y08_deck_triangles"]=_weigh_deck.size()/3
	stats["y08_closed_deck_footprint_m2"]=deck_area
	stats["b10_closed_landing_y_m"]=B10_FINISHED_Y
	weighbridge_installed = true

func _weigh_plan_matches() -> bool:
	var b10 := false
	var y08 := false
	var thresh := false
	var staff := false
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id=="B10": b10 = from_bounds(row.bounds).is_equal_approx(B10_BOUNDS)
		if row.id=="Y08": y08 = from_bounds(row.bounds).is_equal_approx(Y08_BOUNDS)
		if row.id=="ACC-B10":
			staff=Vector2(row.points[0][0],row.points[0][1])==Vector2(-185.,157.) 				and is_equal_approx(float(row.width),2.)
	for platform:Dictionary in load_json(TERRAIN).get("building_platforms",[]):
		if platform.building=="B10":
			thresh = is_equal_approx(float(platform.proposed_finished_floor_y_m),B10_FINISHED_Y) 				and is_equal_approx(float(platform.min_clear_level_landing_m),B10_LANDING.size.x) 				and Vector2(platform.door_xz[0],platform.door_xz[1])==Vector2(-185.,157.)
	var correction := load_json("res://docs/breakwater-docks/R7.1/R7_3_Whole_Map_Corrections.json")
	var yard_hold: String = correction.get("other_corrections",{}).get("Y08","")
	var pc37 := false
	var traffic := load_json("res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json")
	for row: Dictionary in traffic.get("physical_crossing_candidates",[]):
		if row.id=="PC37":
			pc37 = row.road=="N02" and row.routes.has("ACC-B10") and String(row.status).begins_with("hold")
	return b10 and y08 and thresh and staff and pc37 and "18m-class" in yard_hold and Y08_BOUNDS.encloses(Y08_DECK) and _weigh_native_samples_ok()

func _weigh_native_samples_ok()->bool:
	var sample := load_json(TERRAIN).get("grid",{}) as Dictionary
	if sample.is_empty() or not _valid_sampling_grid(sample): return false
	var cell := float(sample.step)
	var origin := Vector2(sample.x_origin,sample.z_origin)
	var a := (Y08_BOUNDS.position-origin)/cell
	var b := (Y08_BOUNDS.end-origin)/cell
	for j in range(floori(a.y),ceili(b.y)+1):
		for i in range(floori(a.x),ceili(b.x)+1):
			if i<0 or j<0 or i>=int(sample.x_count) or j>=int(sample.z_count):
				return false
			var v: Variant = sample.rows_z_cols_x[j][i]
			if v==null or not is_finite(float(v)): return false
	return true

func _weigh_rect_polygon(r:Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])

func _weigh_check_road() -> bool:
	if _n02_ready_cuts.is_empty(): return false
	for data in _n02_ready_cuts:
		var bb:Rect2=data.bounds
		for rect:Rect2 in [B10_LANDING,B10_REVEAL,Y08_BOUNDS]:
			if not bb.intersects(rect): continue
			var road := PackedVector2Array()
			for p:Vector3 in data.verts: road.append(Vector2(p.x,p.z))
			for intersection in Geometry2D.intersect_polygons(_weigh_rect_polygon(rect),road):
				if intersection.size()>=3:
					return false
	return true

func weigh_ground_y(x:float,z:float) -> float:
	var p:=Vector2(x,z)
	if weighbridge_installed and (B10_LANDING.has_point(p) or B10_REVEAL.has_point(p)):
		return B10_FINISHED_Y
	return macro_y(p)

func _weigh_inside(poly:Array,r:Rect2) -> Array:
	var in_area:=clip_half(poly,0,r.position.x,1.)
	in_area=clip_half(in_area,0,r.end.x,-1.)
	in_area=clip_half(in_area,2,r.position.y,1.)
	return clip_half(in_area,2,r.end.y,-1.)

func _weigh_emit_poly(poly:Array,buf:PackedVector3Array) -> void:
	if poly.size()<3:return
	for i in range(1,poly.size()-1):
		var a:Vector3=poly[0]
		var b:Vector3=poly[i]
		var c:Vector3=poly[i+1]
		var normal:=(c-a).cross(b-a)
		if absf(normal.y)<1e-9:continue
		buf.append_array([a,b,c] if normal.y>0. else [a,c,b])

func cut_additional(polys:Array,cell:Rect2) -> Array:
	var out:=super.cut_additional(polys,cell)
	if not _weigh_source_ok:return out
	if not _weigh_fit_checked:
		_weigh_fit_checked=true
		_weigh_source_ok=_weigh_check_road()
		if not _weigh_source_ok:return out
	for rect:Rect2 in [B10_LANDING,B10_REVEAL,Y08_BOUNDS]:
		if not cell.intersects(rect):continue
		var kept: Array=[]
		for poly in out:
			if poly.size()<3:continue
			var inside:=_weigh_inside(poly,rect)
			if not _has_area(inside):
				kept.append(poly)
				continue
			kept.append_array(remove_cut(poly,rect))
		out=kept
	return out

func _weigh_build_y08_facets() -> void:
	# Use the native raster triangles, not inherited road-clip fragments.
	# Even an adjacent non-overlapping operation can pre-split a macro
	# triangle; clipping those subdivisions again risks thin duplicate faces.
	var origin := Vector2(grid.x_origin,grid.z_origin)
	var step := float(grid.step)
	var lo := (Y08_BOUNDS.position-origin)/step
	var hi := (Y08_BOUNDS.end-origin)/step
	for iz in range(floori(lo.y),ceili(hi.y)):
		for ix in range(floori(lo.x),ceili(hi.x)):
			var at := origin+Vector2(ix,iz)*step
			var a: Vector3 = point_at(at,grid.rows_z_cols_x[iz][ix])
			var b: Vector3 = point_at(at+Vector2(step,0.),grid.rows_z_cols_x[iz][ix+1])
			var c: Vector3 = point_at(at+Vector2(0.,step),grid.rows_z_cols_x[iz+1][ix])
			var d: Vector3 = point_at(at+Vector2(step,step),grid.rows_z_cols_x[iz+1][ix+1])
			for tri in [[a,b,c],[b,d,c]]:
				var inside := _weigh_inside(tri,Y08_BOUNDS)
				if not _has_area(inside):continue
				var inset := _weigh_inside(inside,Y08_DECK)
				if _has_area(inset):
					_weigh_emit_poly(inset,_weigh_deck)
					for remaining in remove_cut(inside,Y08_DECK):
						_weigh_emit_poly(remaining,_weigh_hardstand)
				else:
					_weigh_emit_poly(inside,_weigh_hardstand)

func _weigh_area(faces:PackedVector3Array)->float:
	var y:=0.
	for i in range(0,faces.size(),3):
		y+=absf((faces[i+2]-faces[i]).cross(faces[i+1]-faces[i]).y)*.5
	return y

func _weigh_top_quad(r:Rect2,faces:PackedVector3Array)->void:
	var a:=Vector3(r.position.x,B10_FINISHED_Y,r.position.y)
	var b:=Vector3(r.position.x,B10_FINISHED_Y,r.end.y)
	var c:=Vector3(r.end.x,B10_FINISHED_Y,r.end.y)
	var d:=Vector3(r.end.x,B10_FINISHED_Y,r.position.y)
	_add(faces,a,b,c,d)

func _weigh_build_landing()->void:
	var slab:=PackedVector3Array()
	_weigh_top_quad(B10_LANDING,slab)
	_weigh_top_quad(B10_REVEAL,slab)
	# Exterior formwork is a closed raised step, openly unresolved for
	# accessibility. No artificial ramp or plate to the road corridor.
	var outline:=PackedVector2Array([Vector2(-185.48,156.3),Vector2(-185.,156.3),
		Vector2(-185.,156.1),Vector2(-183.5,156.1),Vector2(-183.5,157.9),
		Vector2(-185.,157.9),Vector2(-185.,157.7),Vector2(-185.48,157.7)])
	for i in outline.size():
		var p:=outline[i]
		var q:=outline[(i+1)%outline.size()]
		var a:=Vector3(p.x,B10_FINISHED_Y,p.y)
		var b:=Vector3(q.x,B10_FINISHED_Y,q.y)
		var c:=Vector3(q.x,macro_y(q),q.y)
		var d:=Vector3(p.x,macro_y(p),p.y)
		slab.append_array([a,c,b,a,d,c])
	_weigh_make("B10EastLanding",slab,Color("#aaa399"),true)

func _weigh_make(title:String,faces:PackedVector3Array,tint:Color,concrete:bool)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,faces.size(),3):
		var normal := (faces[i+2]-faces[i]).cross(faces[i+1]-faces[i]).normalized()
		for k in 3:
			var at := faces[i+k]
			var uv := Vector2(at.x,at.z)
			if absf(normal.y)<.01:
				uv = Vector2(at.z if absf(normal.x)>.5 else at.x,at.y)
			st.set_uv(uv*.50)
			st.add_vertex(at)
	st.generate_normals()
	st.generate_tangents()
	var mesh:=MeshInstance3D.new()
	mesh.name=title
	mesh.mesh=st.commit()
	var mat:=project_material(tint)
	if concrete:
		mat.albedo_texture=CONCRETE_MAP
		mat.normal_enabled=true
		mat.normal_texture=CONCRETE_NORMAL_MAP
		mat.normal_scale=.30
	else:
		mat.metallic=.25
		mat.roughness=.87
	mesh.material_override=mat
	add_child(mesh)
	var body:=StaticBody3D.new()
	body.name="Collision"
	body.collision_mask=0
	mesh.add_child(body)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var c:=CollisionShape3D.new()
	c.shape=shape
	body.add_child(c)
