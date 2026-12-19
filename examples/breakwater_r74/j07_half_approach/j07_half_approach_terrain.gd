extends "res://examples/breakwater_r74/n06_reprofile/n06_reprofile_terrain.gd"
## An isolated south-half N02 source grade witness in the held J07 design
## zone. None of the west-turn, pedestrian or skate crossing space is paved.
const J07_SPAN := Vector2(358.25,374.00)
const J07_EDGES := [-6.26,-5.61,-3.81,-3.679,-3.65,-1.825,-.24,0.,.30]
const J07_ROLES := ["OuterFeather","Footway","KerbTop","KerbToe","Carriageway","Carriageway","Carriageway","SurveyCrownFeather"]
const J07_PAVING := preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
var j07_ready := false
var j07_deferred_for_gate := false
var j07_error := ""
var j07_area := 0.
var j07_row := {}
var j07_caps: Array[StaticBody3D] = []

func _ready() -> void:
	super._ready()
	if not j07_deferred_for_gate: install_j07_grade()

func j07_at(s: float,u:float) -> Vector3:
	var p := _batch_xz(j07_row,s,u)
	var y:=0.
	if u<=0.:
		y = _batch_y(j07_row,s,u,J07_SPAN)
	else:
		y = lerpf(_batch_y(j07_row,s,0.,J07_SPAN),macro_y(p),clampf(u/.3,0.,1.))
	return Vector3(p.x,y,p.y)

func install_j07_grade() -> void:
	if j07_ready: return
	if not generated:
		j07_error="Missing inherited native macro"
		return
	for q: Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if q.id=="N02":
			j07_row={"profile":q.stations_m_x_z_y,"id":"J07HalfSurveyGrade",
				"width_m":7.30,"left_cut_m":.30,"right_cut_m":6.26,
				"left_pave_m":0.,"right_pave_m":5.61}
	if j07_row.is_empty():
		j07_error="Missing measured N02 profile"
		return
	var cuts: Array[Dictionary]=[]
	var parts: Dictionary={}
	var bounds:=Rect2()
	for key: String in J07_ROLES:
		parts[key]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	parts["EndGradeCollars"]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var stations:=_batch_stations(j07_row,J07_SPAN)
	var area:=0.
	for i in range(1,stations.size()):
		var a:=stations[i-1]
		var b:=stations[i]
		var quad: Array=[j07_at(a,.30),j07_at(a,-6.26),j07_at(b,-6.26),j07_at(b,.30)]
		if not _is_convex(quad):
			quad.reverse()
			if not _is_convex(quad):
				j07_error="Invalid one-sided parallel offset"
				return
		var support_box:=_poly_box(quad)
		cuts.append({"box":support_box,"points":quad})
		bounds=support_box if cuts.size()==1 else bounds.merge(support_box)
		area+=_j07_projected(quad)
		for k in J07_ROLES.size():
			var u:float=J07_EDGES[k]
			var v:float=J07_EDGES[k+1]
			var deck: Array=[j07_at(a,u),j07_at(b,u),j07_at(b,v),j07_at(a,v)]
			var piece: Dictionary=parts["EndGradeCollars" if a<J07_SPAN.x or b>J07_SPAN.y else J07_ROLES[k]]
			_j07_append_faces(deck,piece.faces)
	for key:String in parts:
		if parts[key].faces.is_empty():
			j07_error="Empty surveyed region "+key
			return
	# Sampled exact owner transfer. If inherited pavement or a building
	# already claims any significant part of the formation, fail atomically:
	# the entire old native surface is retained unchanged.
	var old_macro:=PackedVector3Array()
	var removed:=0.
	for i in range(0,faces.size(),3):
		var tri: Array=[faces[i],faces[i+1],faces[i+2]]
		var tri_box:=_poly_box(tri)
		if not bounds.intersects(tri_box,true):
			old_macro.append_array(tri)
			continue
		var patches: Array=[tri]
		for cut: Dictionary in cuts:
			if not cut.box.intersects(tri_box,true): continue
			var kept:= []
			for old: Array in patches:
				if not cut.box.intersects(_poly_box(old),true):
					kept.append(old)
					continue
				var inside:=old
				var surrounding: Array=[]
				for j in 4:
					var a:Vector3=cut.points[j]
					var b:Vector3=cut.points[(j+1)%4]
					var p:=_clip_line(inside,a,b,-1.)
					if _has_area(p): surrounding.append(p)
					inside=_clip_line(inside,a,b,1.)
					if inside.size()<3: break
				if _has_area(inside):
					removed+=_j07_projected(inside)
					kept.append_array(surrounding)
				else:
					kept.append(old)
			patches=kept
		for out: Array in patches: _j07_append_faces(out,old_macro)
	if absf(removed-area)>.040 or area<118. or area>122.:
		j07_error="Not one clear macro base owner for the formed area (%f versus %f)"%[removed,area]
		return
	var current:=get_node("MacroFormationCollision").get_child(0) as CollisionShape3D
	var native:=ConcavePolygonShape3D.new()
	native.set_faces(old_macro)
	current.shape=native
	get_node("MacroFormation").mesh=_j07_ground_mesh(old_macro)
	faces=old_macro
	for key:String in parts:
		var p:Dictionary=parts[key]
		for v:Vector3 in p.faces: p.coords.append(Vector2(v.x,v.z))
		_emit_n02_part("J07Half"+key,p)
		if key=="Carriageway":get_node("J07Half"+key).material_override=J07_PAVING
	_j07_cap("J07HalfLowerHold",J07_SPAN.x+.28)
	_j07_cap("J07HalfUpperHold",J07_SPAN.y-.28)
	j07_area=area
	j07_ready=true

func _j07_projected(poly:Array)->float:
	var total:=0.
	for i in range(1,poly.size()-1):
		var a:Vector3=poly[0]
		var b:Vector3=poly[i]
		var c:Vector3=poly[i+1]
		total+=(c-a).cross(b-a).y*.5
	return absf(total)

func _j07_append_faces(poly:Array, out:PackedVector3Array)->void:
	for i in range(1,poly.size()-1):
		var a:Vector3=poly[0]
		var b:Vector3=poly[i]
		var c:Vector3=poly[i+1]
		var h:float=(c-a).cross(b-a).y
		if absf(h)<1e-8: continue
		if h>0.: out.append_array([a,b,c])
		else: out.append_array([a,c,b])

func _j07_ground_mesh(v:PackedVector3Array)->ArrayMesh:
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	var ns:=PackedVector3Array()
	for i in range(0,v.size(),3):
		var n:Vector3=(v[i+2]-v[i]).cross(v[i+1]-v[i]).normalized()
		ns.append_array([n,n,n])
	arrays[Mesh.ARRAY_NORMAL]=ns
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _j07_cap(label:String,s:float)->void:
	var axis:=_batch_right(j07_row,s)
	var center:=j07_at(s,-2.98)
	var lower:=INF
	for i in range(33):
		lower=minf(lower,j07_at(s,lerpf(-6.31,.35,float(i)/32.)).y)
	var guard:=StaticBody3D.new()
	guard.name=label
	guard.position=Vector3(center.x,lower-.14,center.z)
	guard.rotation.y=-atan2(axis.y,axis.x)
	guard.collision_mask=0
	guard.add_to_group("j07_half_approach_guard")
	add_child(guard)
	j07_caps.append(guard)
	var hit:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(6.66,1.45,.17)
	hit.shape=box
	hit.position.y=.725
	guard.add_child(hit)
	var grey:=project_material(Color("#505453"))
	var amber:=project_material(Color("#c59955"))
	for i in range(37):
		_j07_metal(guard,grey,Vector3(lerpf(-3.29,3.29,float(i)/36.),.73,0.),Vector3(.047,1.36,.095))
	for h:float in [.21,1.37]: _j07_metal(guard,grey,Vector3(0,h,0),Vector3(6.66,.082,.17))
	_j07_metal(guard,amber,Vector3(0,.67,0),Vector3(6.66,.09,.155))

func _j07_metal(to:Node3D,m:Material,pos:Vector3,size:Vector3)->void:
	var mi:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=size
	mi.mesh=b
	mi.material_override=m
	mi.position=pos
	to.add_child(mi)
