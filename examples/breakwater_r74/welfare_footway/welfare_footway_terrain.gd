extends "res://examples/breakwater_r74/n06_reprofile/n06_reprofile_terrain.gd"
## Welfare-to-warehouse W3-03: transfer the exact source ground triangles
## at only two vetted footway segments, preserving all cross-route geometry.
const W3_CENTER_X := -150.
const W3_SIDE_WIDTH := 1.25
const W3_EDGE_WIDTH := .11
const W3_EDGE_PEAK := .035
const W3_SPANS := [Vector2(34.,59.),Vector2(69.50,89.)]
const W3_LABELS := ["WelfareNorth","WelfareSouth"]
const W3_MATERIAL := preload("res://examples/breakwater_r74/welfare_footway/WelfareConcrete.tres")
var welfare_footway_ready := false
var welfare_deferred_for_gate := false
var welfare_projected_m2 := 0.
var welfare_grade_pct := 0.
var welfare_fail := ""
var welfare_guards: Array[StaticBody3D] = []

func _ready() -> void:
	super._ready()
	if not generated:
		welfare_fail="missing inherited road and terrain"
		return
	if not welfare_deferred_for_gate: _install_welfare_footway()

func _install_welfare_footway() -> void:
	if welfare_footway_ready: return
	var keep:=PackedVector3Array()
	var regions: Array[Dictionary]=[]
	for i in W3_SPANS.size():
		var span:Vector2=W3_SPANS[i]
		var slices := [
			Vector2(W3_CENTER_X-W3_SIDE_WIDTH-W3_EDGE_WIDTH,W3_CENTER_X-W3_SIDE_WIDTH-W3_EDGE_WIDTH*.53),
			Vector2(W3_CENTER_X-W3_SIDE_WIDTH-W3_EDGE_WIDTH*.53,W3_CENTER_X-W3_SIDE_WIDTH),
			Vector2(W3_CENTER_X-W3_SIDE_WIDTH,W3_CENTER_X+W3_SIDE_WIDTH),
			Vector2(W3_CENTER_X+W3_SIDE_WIDTH,W3_CENTER_X+W3_SIDE_WIDTH+W3_EDGE_WIDTH*.53),
			Vector2(W3_CENTER_X+W3_SIDE_WIDTH+W3_EDGE_WIDTH*.53,W3_CENTER_X+W3_SIDE_WIDTH+W3_EDGE_WIDTH)]
		for j in slices.size():
			var lengths: Array=[span.x,span.y] if j==2 else [span.x,span.x+.25,span.y-.25,span.y]
			for k in lengths.size()-1:
				var cut_bounds := Rect2(Vector2(slices[j].x,lengths[k]),Vector2(slices[j].y-slices[j].x,lengths[k+1]-lengths[k]))
				regions.append({"rect":cut_bounds,"faces":PackedVector3Array(),"span":span,"slot":j,"slice":k,"label":W3_LABELS[i],"area":0.})
	for i in range(0,faces.size(),3):
		var tri: Array=[faces[i],faces[i+1],faces[i+2]]
		var box:=_poly_box(tri)
		var pieces: Array=[tri]
		for row: Dictionary in regions:
			if not box.intersects(row.rect,true): continue
			var remain := []
			for poly: Array in pieces:
				if not _poly_box(poly).intersects(row.rect,true):
					remain.append(poly)
					continue
				var q:=poly
				var spilled := []
				var r: Rect2=row.rect
				for wall: Vector3 in [Vector3(0,r.position.x,1),Vector3(0,r.end.x,-1),Vector3(2,r.position.y,1),Vector3(2,r.end.y,-1)]:
					var outside:=clip_half(q,int(wall.x),wall.y,-wall.z)
					if _has_area(outside): spilled.append(outside)
					q=clip_half(q,int(wall.x),wall.y,wall.z)
					if q.size()<3: break
				if _has_area(q):
					remain.append_array(spilled)
					var ring: Array=[]
					for p:Vector3 in q:
						var edited:=p
						edited.y+=_edging_y(p,row)
						ring.append(edited)
					var result:=_triangle_fan(ring)
					row.faces.append_array(result)
					for k in range(0,result.size(),3):
						var a:Vector3=result[k]
						var b:Vector3=result[k+1]
						var c:Vector3=result[k+2]
						var normal:Vector3=(c-a).cross(b-a)
						row.area+=normal.y*.5
						if row.slot==2 and normal.y>0.00001:
							welfare_grade_pct=maxf(welfare_grade_pct,Vector2(normal.x,normal.z).length()/normal.y*100.)
				else:
					remain.append(poly)
			pieces = remain
		for p: Array in pieces: keep.append_array(_triangle_fan(p))
	# Commit atomically: no hole or double floor can appear if the existing
	# map's native foundations no longer cover the target region.
	for row: Dictionary in regions:
		if absf(row.area-row.rect.get_area())>.008 or row.faces.is_empty():
			welfare_fail="existing macro ownership conflicts with "+str(row.label)+" slot "+str(row.slot)
			return
	if welfare_grade_pct>5.:
		welfare_fail="existing slope exceeds the bounded footway design target"
		return
	var original_draw:=get_node("MacroFormation") as MeshInstance3D
	var original_shape:=get_node("MacroFormationCollision").get_child(0) as CollisionShape3D
	var concave:=ConcavePolygonShape3D.new()
	concave.set_faces(keep)
	original_shape.shape=concave
	original_draw.mesh=_w3_visual(keep,false)
	faces=keep
	for row: Dictionary in regions:
		var label:String=row.label
		var slot:int=row.slot
		var title:=label+"Paving" if slot==2 else label+"Edge"+str(slot)+"_"+str(row.slice)
		var uv:=PackedVector2Array()
		for p:Vector3 in row.faces: uv.append(Vector2(p.x,p.z))
		_emit_n02_part(title,{"faces":row.faces,"coords":uv})
		var n:=get_node(title) as MeshInstance3D
		n.material_override=W3_MATERIAL if slot==2 else project_material(Color("#a6a49b"))
		welfare_projected_m2+=row.area
	for i in W3_SPANS.size():
		var span:Vector2=W3_SPANS[i]
		_w3_cap(W3_LABELS[i]+"StartHold",span.x+.27)
		_w3_cap(W3_LABELS[i]+"EndHold",span.y-.27)
	welfare_footway_ready=true

func _w3_visual(values: PackedVector3Array,_painted:bool) -> ArrayMesh:
	var colors := []
	colors.resize(Mesh.ARRAY_MAX)
	var ns:=PackedVector3Array()
	for i in range(0,values.size(),3):
		var n:Vector3=(values[i+2]-values[i]).cross(values[i+1]-values[i]).normalized()
		ns.append_array([n,n,n])
	colors[Mesh.ARRAY_VERTEX]=values
	colors[Mesh.ARRAY_NORMAL]=ns
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,colors)
	return mesh

func _triangle_fan(poly: Array) -> PackedVector3Array:
	var out:=PackedVector3Array()
	for i in range(1,poly.size()-1):
		var a:Vector3=poly[0]
		var b:Vector3=poly[i]
		var c:Vector3=poly[i+1]
		var high:= (c-a).cross(b-a).y
		if absf(high)<.00000001: continue
		if high>0.: out.append_array([a,b,c])
		else: out.append_array([a,c,b])
	return out

func _edging_y(p:Vector3,row:Dictionary) -> float:
	if row.slot==2: return 0.
	var dist:=absf(p.x-W3_CENTER_X)-W3_SIDE_WIDTH
	var crown:=clampf(minf(dist/(W3_EDGE_WIDTH*.53),(W3_EDGE_WIDTH-dist)/(W3_EDGE_WIDTH*.47)),0.,1.)
	var run:Vector2=row.span
	return crown*W3_EDGE_PEAK*clampf(minf(p.z-run.x,run.y-p.z)/.25,0.,1.)

func _w3_cap(title:String,z:float) -> void:
	var low:=INF
	for m in 11:
		low=minf(low,macro_y(Vector2(W3_CENTER_X+lerpf(-1.35,1.35,float(m)/10.),z)))
	var body:=StaticBody3D.new()
	body.name=title
	body.position=Vector3(W3_CENTER_X,low-.08,z)
	body.collision_mask=0
	body.add_to_group("welfare_footway_cap")
	add_child(body)
	welfare_guards.append(body)
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(2.71,1.18,.14)
	collision.shape=shape
	collision.position.y=.59
	body.add_child(collision)
	var blue:=project_material(Color("#495d65"))
	var stripe:=project_material(Color("#c9944d"))
	_w3_rail(body,blue,Vector3(0.,1.12,0.),Vector3(2.71,.085,.14))
	_w3_rail(body,blue,Vector3(0.,.18,0.),Vector3(2.71,.07,.14))
	for index in 16:
		_w3_rail(body,blue,Vector3(lerpf(-1.32,1.32,float(index)/15.),.65,0.),Vector3(.047,.94,.09))
	_w3_rail(body,stripe,Vector3(0.,.67,0.),Vector3(2.71,.09,.15))

func _w3_rail(parent:Node3D,m:Material,p:Vector3,size:Vector3) -> void:
	var n:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=size
	n.mesh=box
	n.material_override=m
	n.position=p
	parent.add_child(n)
