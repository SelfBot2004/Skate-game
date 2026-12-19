extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## An opt-in J19 grade witness. The original field, all existing closed road
## bodies and cap scenes are inherited. New surfaces replace only their macro
## footprint; no portal is joined or opened by this terrain script.
const J19_GRADE_DATA := "res://examples/breakwater_r74/j19_shared/j19-surface.json"
const J19_DOMAIN := Rect2(-123.,61.,38.,37.)
const J19_MINIMUM_STANDOFF_M := 1.29
const J19_ASPHALT := preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
var j19_ready := false
var j19_reason := "not prepared"
var j19_portals := {}
var j19_region_names := PackedStringArray()
var j19_formation_xz := PackedVector2Array()
var j19_projection_m2 := 0.
var _j19_loaded := false
var _j19_parts := {}
var _j19_cuts := {}

func _ready() -> void:
	super._ready()
	if not generated or _j19_parts.is_empty(): return
	for name: String in _j19_parts:
		var body_name := "J19Pad"+name
		_emit_n02_part(body_name,_j19_parts[name])
		if name == "Carriageway": get_node(body_name).material_override = J19_ASPHALT
		j19_region_names.append(body_name)
	j19_ready = true
	stats["j19_pad_projected_area_m2"] = j19_projection_m2
	stats["j19_pad_held"] = true

func _j19_fail(reason: String) -> void:
	j19_reason = reason
	j19_portals.clear()
	j19_formation_xz.clear()
	_j19_parts.clear()
	_j19_cuts.clear()

func _j19_domain() -> Rect2:
	return J19_DOMAIN

func _j19_data_path() -> String:
	return J19_GRADE_DATA

func _j19_accepted_portal_inset(_id: String, inset: float) -> bool:
	return inset >= J19_MINIMUM_STANDOFF_M and inset <= 1.8

func _j19_prepare() -> void:
	var data := load_json(_j19_data_path())
	if not data.get("regions") is Dictionary or not data.get("formation_xz") is Array or not data.get("portals") is Dictionary:
		_j19_fail("missing bounded engineering input")
		return
	# Get all three verified fixture vectors: we use them only to define
	# the stand-off plane, never to produce or move an existing approach.
	var halfspaces := []
	var preview_inset := float(data.get("preview_inset_m",0.))
	if preview_inset<J19_MINIMUM_STANDOFF_M or preview_inset>1.8:
		_j19_fail("export missing required independent portal stand-off")
		return
	for id: String in ["north","south","east"]:
		var p: Dictionary = data.portals.get(id,{})
		var xz: Array = p.get("xz",[])
		var into: Array = p.get("inward_xz",[])
		if xz.size()!=2 or into.size()!=2:
			_j19_fail("bad measured portal "+id)
			return
		var anchor := Vector2(xz[0],xz[1])
		var direction := Vector2(into[0],into[1])
		if not _j19_domain().has_point(anchor) or not is_equal_approx(direction.length(),1.):
			_j19_fail("portal direction or station invalid: "+id)
			return
		var portal_inset := float(p.get("inset_m",preview_inset))
		if not _j19_accepted_portal_inset(id,portal_inset):
			_j19_fail("unauthorised portal inset: "+id)
			return
		var at := anchor+portal_inset*direction
		var preview: Array = p.get("preview_xz",[])
		if preview.size()!=2 or at.distance_to(Vector2(preview[0],preview[1]))>.002:
			_j19_fail("export preview plane differs from the audited stand-off: "+id)
			return
		halfspaces.append([at,direction])
		var exported := p.duplicate(true)
		exported["native_right_xz"] = p.get("native_right_xz",p.get("right_xz",[]))
		exported["closed_pad_xz"] = [at.x,at.y]
		exported["closed_pad_standoff_m"] = portal_inset
		j19_portals[id] = exported
	var surface := []
	for xz: Array in data.formation_xz:
		if xz.size()!=2 or not _j19_domain().has_point(Vector2(xz[0],xz[1])):
			_j19_fail("invalid foundation ring")
			return
		var v := Vector3(xz[0],0.,xz[1])
		if surface.is_empty() or v.distance_to(surface[-1])>.00001: surface.append(v)
	if surface.size()>2 and surface[0].distance_to(surface[-1])<=.00001: surface.pop_back()
	if not _has_area(surface):
		_j19_fail("no independent pad after existing collars reserved")
		return
	for p: Vector3 in surface:
		if not _j19_inside_portals(p,halfspaces):
			_j19_fail("foundation crosses verified stand-off")
			return
	j19_formation_xz = _j19_ring(surface)
	var rings := Geometry2D.triangulate_polygon(j19_formation_xz)
	if rings.size()<3:
		_j19_fail("foundation contour not a triangulatable ring")
		return
	var area := _j19_area(surface)
	if area<80. or area>460.:
		_j19_fail("fixture area outside J19 design envelope")
		return
	var combined := 0.
	for name: String in data.regions:
		if not name.is_valid_identifier():
			_j19_fail("invalid region label")
			return
		var faces: Array = data.regions[name].get("vertices",[])
		if faces.size()%3!=0 or faces.size()>900000:
			_j19_fail("invalid triangle count in "+name)
			return
		var part := {"faces":PackedVector3Array(),"coords":PackedVector2Array()}
		for i in range(0,faces.size(),3):
			var poly := []
			for j in range(3):
				var raw: Array = faces[i+j]
				if raw.size()!=3:
					_j19_fail("incomplete surveyed vertex")
					return
				var p := Vector3(raw[0],raw[1],raw[2])
				if not p.is_finite() or not _j19_domain().has_point(Vector2(p.x,p.z)) or p.y<-.5 or p.y>2.:
					_j19_fail("surveyed triangle outside held engineering envelope")
					return
				if not _j19_inside_portals(p,halfspaces):
					_j19_fail("surface crosses verified stand-off")
					return
				poly.append(p)
			if not _has_area(poly): continue
			combined += _j19_area(poly)
			for j in range(1,poly.size()-1):
				var a: Vector3 = poly[0]
				var b: Vector3 = poly[j]
				var c: Vector3 = poly[j+1]
				# Godot uses clockwise front faces; positive cross in XZ
				# gives an upward surface on the mesh and concave shape.
				if (c-a).cross(b-a).y<0.:
					var tmp:=b
					b=c
					c=tmp
				for p: Vector3 in [a,b,c]:
					part.faces.append(p)
					part.coords.append(Vector2(p.x,p.z))
		if not part.faces.is_empty():
			_j19_parts[name]=part
	if not _j19_parts.has("Carriageway") or absf(combined-area)>.055:
		_j19_fail("surface triangles do not cover their exact macro cut")
		return
	for i in range(0,rings.size(),3):
		var tris: Array = [surface[rings[i]],surface[rings[i+1]],surface[rings[i+2]]]
		if not _has_area(tris): continue
		if _j19_area_signed(tris)<0.: tris.reverse()
		var b := _poly_box(tris)
		for key: Vector2i in _batch_cells(b):
			if not _j19_cuts.has(key): _j19_cuts[key]=[]
			_j19_cuts[key].append({"points":tris,"bounds":b})
	j19_projection_m2 = area
	j19_reason = "bounded closed grade pad; prior portal collars retained"

func _j19_inside_portals(p: Vector3, halfspaces: Array) -> bool:
	for edge: Array in halfspaces:
		var rel := Vector2(p.x,p.z)-Vector2(edge[0])
		if rel.dot(Vector2(edge[1]))<-.002: return false
	return true

func _j19_ring(poly: Array) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for p: Vector3 in poly: ring.append(Vector2(p.x,p.z))
	return ring

func _j19_area_signed(poly: Array) -> float:
	var sum := 0.
	for i in range(1,poly.size()-1):
		var b: Vector3 = poly[i]-poly[0]
		var c: Vector3 = poly[i+1]-poly[0]
		sum += b.x*c.z-b.z*c.x
	return sum*.5

func _j19_area(poly: Array) -> float:
	return absf(_j19_area_signed(poly))

func cut_additional(polys: Array,cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _j19_loaded:
		_j19_loaded = true
		_j19_prepare()
	if _j19_cuts.is_empty() or not _j19_domain().intersects(cell,true): return out
	var key := Vector2i(((cell.position-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)).round())
	for cut: Dictionary in _j19_cuts.get(key,[]):
		var next: Array = []
		for poly: Array in out:
			if not cut.bounds.intersects(_poly_box(poly),true):
				next.append(poly)
				continue
			var inside := poly
			var remainder := []
			for j in 3:
				var a: Vector3 = cut.points[j]
				var b: Vector3 = cut.points[(j+1)%3]
				var outside := _clip_line(inside,a,b,-1.)
				if _has_area(outside): remainder.append(outside)
				inside = _clip_line(inside,a,b,1.)
				if inside.size()<3: break
			if _has_area(inside): next.append_array(remainder)
			else: next.append(poly)
		out = next
	return out
