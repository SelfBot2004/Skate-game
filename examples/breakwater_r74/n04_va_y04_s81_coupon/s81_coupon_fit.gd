extends "res://examples/breakwater_r74/n04_va_y04_macro_edge/macro_edge_fit.gd"
## Reversible held scene only. Atomically replace a screened portion of the original west footway owner.
const COUPON_SPEC := "res://docs/breakwater-docks/qa/n04-va-y04-s81-owner-cells.json"
const OWNER := "N04Arm3RightFootway"
func stage() -> bool:
	var site := get_parent()
	if installed or site == null or site.get_parent() != get_tree().root:
		status="wrong host or repeat"
		return false
	var terrain:=site.get_node_or_null("R74Terrain") as Node3D
	if terrain==null or not terrain.n04_installed or not site.get_node("N04BasinHolds").closed_ready or not site.get_node("WorkshopDressing").installed:
		status="original road, holds or locked workshop not ready"
		return false
	var original_view:=terrain.get_node(OWNER) as MeshInstance3D
	var walk:=original_view.get_node("Collision") as StaticBody3D
	var leaf:=walk.get_child(0) as CollisionShape3D
	var original: PackedVector3Array = (leaf.shape as ConcavePolygonShape3D).get_faces()
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(COUPON_SPEC))
	if not data is Dictionary or data.get("scope")!="exclusive replacement inputs only; not installed":
		status="unreviewed source geometry"
		return false
	var spec:Dictionary=data.portal_end_same_owner_grading_coupon
	if spec.owner!=OWNER or spec.rows!=[24.,29.] or not spec.fits_simple_triangle_grade_limit or leaf.global_transform != Transform3D.IDENTITY:
		status="unexpected coupon source or owner transform"
		return false
	var rows:Array=spec.construction_rows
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
			expected_area_m2+=polygon_area(quad)
			var box:Rect2=terrain._poly_box(quad)
			boxes.append(box)
			bounds=box if boxes.size()==1 else bounds.merge(box)
			append_face(triangles,v(a[j-1]),v(a[j]),v(b[j-1]))
			append_face(triangles,v(a[j]),v(b[j]),v(b[j-1]))
	var state:=get_world_3d().direct_space_state
	for i:int in range(0,triangles.size(),3):
		var p:Vector3=(triangles[i]+triangles[i+1]+triangles[i+2])/3.
		var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.6,p-Vector3.UP*.6,1)
		if state.intersect_ray(ray).get("collider") != walk:
			status="non-walk owner under candidate"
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
		status="native west walk subtraction did not balance"
		return false
	# Everything above is read-only. Do not touch the mounted shape until all checks pass.
	for raw: Array in rows[0]: rim.append(v(raw))
	for i:int in range(1,rows.size()-1): rim.append(v(rows[i][-1]))
	for j:int in range(rows[-1].size()-1,-1,-1): rim.append(v(rows[-1][j]))
	for i:int in range(rows.size()-2,0,-1): rim.append(v(rows[i][0]))
	var joined:=retained.duplicate()
	joined.append_array(triangles)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(joined)
	# One source mesh with its unchanged material, and one source collider.
	# The existing footway material is plain diffuse and does not use UV2.
	original_view.mesh=new_mesh(joined)
	leaf.shape=shape
	source_faces=original.size()/3
	unchanged_source_faces=source_faces-affected
	staged_faces=triangles
	installed=true
	status="closed bounded original west footway coupon"
	return true
