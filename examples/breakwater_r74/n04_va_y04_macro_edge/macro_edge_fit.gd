extends Node3D
## Reversible held scene only. Atomically replace a screened portion of the existing macro owner.
const SPEC := "res://examples/breakwater_r74/n04_va_y04_macro_edge/macro-edge-spec.json"
@export var stage_automatically := true
var installed := false
var status := "not staged"
var staged_faces := PackedVector3Array()
var rim: Array[Vector3] = []
var source_faces := 0
var unchanged_source_faces := 0
var removed_m2 := 0.
var expected_area_m2 := 0.

func _ready() -> void:
	if stage_automatically:
		automatic_stage.call_deferred()

func automatic_stage() -> void:
	for tick: int in 8:
		await get_tree().physics_frame
	if not stage():
		push_error("N04 closed local macro fit refused: "+status)

func v(row: Array) -> Vector3:
	return Vector3(row[0],row[1],row[2])

func polygon_area(poly: Array) -> float:
	if poly.size() < 3:
		return 0.
	var a: Vector3 = poly[0]
	var total := 0.
	for i: int in range(1,poly.size()-1):
		var b: Vector3 = poly[i]-a
		var c: Vector3 = poly[i+1]-a
		total += absf(b.x*c.z - b.z*c.x)*.5
	return total

func subtract(poly: Array, q: Array, terrain: Node3D) -> Array:
	var inside := poly
	var outside: Array = []
	for i: int in q.size():
		var a: Vector3 = q[i]
		var b: Vector3 = q[(i+1)%q.size()]
		var rest: Array = terrain._clip_line(inside,a,b,-1.)
		if polygon_area(rest)>1e-9:
			outside.append(rest)
		inside=terrain._clip_line(inside,a,b,1.)
		if inside.size()<3:
			return [poly]
	if polygon_area(inside)<=1e-9:
		return [poly]
	return outside

func append_face(out: PackedVector3Array,a:Vector3,b:Vector3,c:Vector3) -> void:
	if absf((b-a).cross(c-a).y)<1e-9:
		return
	out.append(a)
	if (b-a).cross(c-a).y < 0.:
		out.append(b)
		out.append(c)
	else:
		out.append(c)
		out.append(b)

func new_mesh(faces:PackedVector3Array) -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p:Vector3 in faces:
		tool.add_vertex(p)
	tool.generate_normals()
	return tool.commit()

func stage() -> bool:
	var site := get_parent()
	if installed or site == null or site.get_parent() != get_tree().root:
		status="wrong host or repeat"
		return false
	var terrain:=site.get_node_or_null("R74Terrain") as Node3D
	if terrain==null or not terrain.n04_installed or not site.get_node("N04BasinHolds").closed_ready or not site.get_node("WorkshopDressing").installed:
		status="original road, holds or locked workshop not ready"
		return false
	var macro:=terrain.get_node("MacroFormationCollision") as StaticBody3D
	var leaf:=macro.get_child(0) as CollisionShape3D
	var original: PackedVector3Array = (leaf.shape as ConcavePolygonShape3D).get_faces()
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	if not data is Dictionary or data.get("scope")!="OPT_IN_MACRO_ONLY_NO_EXISTING_HARD_SURFACE_CUT":
		status="unreviewed source geometry"
		return false
	var rows: Array = data.macro_edge_rows
	expected_area_m2=float(data.footprint_m2)
	var triangles:=PackedVector3Array()
	var cells: Array=[]
	var boxes: Array[Rect2]=[]
	var bounds:=Rect2()
	for i:int in range(1,rows.size()):
		var a: Array=rows[i-1]
		var b: Array=rows[i]
		for j:int in range(1,a.size()):
			var quad:Array=[v(a[j-1]),v(a[j]),v(b[j]),v(b[j-1])]
			var p0:Vector3=quad[0]
			var p1:Vector3=quad[1]
			var p2:Vector3=quad[2]
			if (p1-p0).cross(p2-p0).y>0.:
				quad.reverse()
			cells.append(quad)
			var box:Rect2=terrain._poly_box(quad)
			boxes.append(box)
			bounds=box if boxes.size()==1 else bounds.merge(box)
			append_face(triangles,v(a[j-1]),v(a[j]),v(b[j-1]))
			append_face(triangles,v(a[j]),v(b[j]),v(b[j-1]))
	var state:=get_world_3d().direct_space_state
	for i:int in range(0,triangles.size(),3):
		var p:Vector3=(triangles[i]+triangles[i+1]+triangles[i+2])/3.
		var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.6,p-Vector3.UP*.6,1)
		if state.intersect_ray(ray).get("collider") != macro:
			status="non-macro owner under candidate"
			return false
	var retained:=PackedVector3Array()
	var affected:=0
	for i:int in range(0,original.size(),3):
		var a:Vector3=original[i]
		var b:Vector3=original[i+1]
		var c:Vector3=original[i+2]
		var base:Array=[a,b,c]
		var box:Rect2=terrain._poly_box(base)
		if not box.intersects(bounds):
			retained.append_array(PackedVector3Array(base))
			continue
		var keep: Array=[base]
		for j:int in cells.size():
			if not box.intersects(boxes[j]):continue
			var next: Array=[]
			for p: Array in keep:
				next.append_array(subtract(p,cells[j],terrain))
			keep=next
			if keep.is_empty():break
		if keep==[base]:
			retained.append_array(PackedVector3Array(base))
			continue
		affected+=1
		removed_m2+=polygon_area(base)
		for p: Array in keep:
			removed_m2-=polygon_area(p)
			for j:int in range(1,p.size()-1):
				append_face(retained,p[0],p[j],p[j+1])
	if affected<1 or absf(removed_m2-expected_area_m2)>.0005:
		status="native macro subtraction did not balance"
		return false
	# Everything above is read-only. Do not touch the mounted shape until all checks pass.
	for raw: Array in rows[0]: rim.append(v(raw))
	for i:int in range(1,rows.size()-1): rim.append(v(rows[i][-1]))
	for j:int in range(rows[-1].size()-1,-1,-1): rim.append(v(rows[-1][j]))
	for i:int in range(rows.size()-2,0,-1): rim.append(v(rows[i][0]))
	var ground_view:=terrain.get_node("MacroFormation") as MeshInstance3D
	ground_view.mesh=new_mesh(retained)
	var joined:=retained.duplicate()
	joined.append_array(triangles)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(joined)
	leaf.shape=shape
	var local_view:=MeshInstance3D.new()
	local_view.name="MacroOnlyConcreteAndFeather"
	local_view.mesh=new_mesh(triangles)
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("#9ca098")
	paint.roughness=.95
	local_view.material_override=paint
	add_child(local_view)
	source_faces=original.size()/3
	unchanged_source_faces=source_faces-affected
	staged_faces=triangles
	installed=true
	status="closed bounded macro fit"
	return true
