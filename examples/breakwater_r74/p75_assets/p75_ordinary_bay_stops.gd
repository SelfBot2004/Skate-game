extends Node3D
## Four ordinary bay wheel stops, held-court fit only. No rear clearway,
## transfer zone, road entry, drainage or turn validation implied.
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const SAFETY_GAP := 1.10
const TARGET_FROM_REAR := 1.48
const HALF_LENGTH := .86
const HALF_DEPTH := .118
const SOLID_TOP := .145
const CONCRETE := preload("res://art/bd04/phase22/concrete_Diffuse.jpg")
const NORMALS := preload("res://art/bd04/phase22/concrete_nor_gl.jpg")
var supports := 0
var installed := false
var min_rear_gap := INF
var surveyed: Array[Dictionary] = []
var visual_mat: Dictionary

func _ready()->void:
	_place.call_deferred()

func grade(t:Node3D,p:Vector2)->float:
	if t.has_method("p75_ground_y"): return t.p75_ground_y(p.x,p.y)
	if t.has_method("p75_surface_y"): return t.p75_surface_y(p.x,p.y)
	return INF

func _find_poly(d:Dictionary,name:String)->PackedVector2Array:
	var points:=PackedVector2Array()
	for row:Dictionary in d.get("items",[]):
		if row.get("id")!=name:continue
		if not row.has("geometry") or row.geometry.type!="Polygon": return points
		for xy in row.geometry.coordinates[0]:
			var p:=Vector2(xy[0],xy[1])
			if points.is_empty() or not p.is_equal_approx(points[0]): points.append(p)
		return points
	return points

func _place()->void:
	var t:=get_node_or_null("../R74Terrain")
	if t==null and get_parent().has_method("p75_surface_y"): t=get_parent()
	if t==null or not global_transform.is_equal_approx(Transform3D.IDENTITY): return
	if not t.has_method("p75_ground_y") and not t.has_method("p75_surface_y"): return
	var plan:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not plan is Dictionary: return
	var court:=_find_poly(plan,"P75")
	var rear:=_find_poly(plan,"P75-REAR")
	var transfer:=_find_poly(plan,"P75-05")
	if court.size()!=4 or rear.size()!=4 or transfer.size()!=4: return
	var alongside:Vector2=(court[2]-court[1]).normalized()
	var entry_axis:Vector2=(court[0]-court[1]).normalized()
	var rear_limit:float=(rear[0]-court[1]).dot(entry_axis)
	if absf(rear_limit-2.)>.02 or (court[0]-court[1]).length()<12.97: return
	var sites:Array[Dictionary]=[]
	for k in range(1,5):
		var id:="P75-%02d"%k
		var where:=_find_poly(plan,id)
		if where.size()!=4: return
		var back_edge:Vector2=(where[1]+where[2])*.5
		var centre:=back_edge+entry_axis*TARGET_FROM_REAR
		var minimum:=INF
		var max_grade:=-INF
		var closest:=INF
		for across:float in [-HALF_LENGTH,HALF_LENGTH]:
			for depth:float in [-HALF_DEPTH,HALF_DEPTH]:
				var p:=centre+across*alongside+depth*entry_axis
				if not Geometry2D.is_point_in_polygon(p,where) or Geometry2D.is_point_in_polygon(p,transfer) or Geometry2D.is_point_in_polygon(p,rear):
					return
				var gap:float=(p-court[1]).dot(entry_axis)-rear_limit
				if gap<SAFETY_GAP: return
				closest=minf(closest,gap)
				var at:=grade(t,p)
				if not is_finite(at): return
				minimum=minf(minimum,at)
				max_grade=maxf(max_grade,at)
		if max_grade-minimum>.045: return
		sites.append({"id":id,"centre":centre,"foot":minimum-.007,"clear_m":closest,"alongside":alongside})
	for row in sites:
		_item(row)
	surveyed=sites
	installed=sites.size()==4

func _item(row:Dictionary)->void:
	var anchor:=StaticBody3D.new()
	anchor.name=row.id.replace("-","_")+"_WheelStop"
	anchor.position=Vector3(row.centre.x,row.foot,row.centre.y)
	anchor.rotation.y=-atan2(row.alongside.y,row.alongside.x)
	anchor.collision_mask=0
	anchor.set_meta("rear_clearance_m",row.clear_m)
	anchor.set_meta("held_bay",row.id)
	add_child(anchor)
	var box:=BoxShape3D.new()
	box.size=Vector3(HALF_LENGTH*2.,SOLID_TOP,HALF_DEPTH*2.)
	var coll:=CollisionShape3D.new()
	coll.position.y=SOLID_TOP*.5
	coll.shape=box
	anchor.add_child(coll)
	var original:=MeshInstance3D.new()
	original.name="WeatheredPrecastChamfer"
	original.mesh=_chamfer()
	anchor.add_child(original)
	for front:float in [-1.,1.]:
		for x:float in [-.62,-.30,.30,.62]:
			var marker:Color=Color("#c4ad60") if absf(x)>.5 else Color("#a69e82")
			_part(anchor,"FlushRetroReflector",Vector3(x,.061,front*.114),Vector3(.15,.046,.006),marker)
	for x:float in [-.47,.47]:
		var gasket:=CylinderMesh.new()
		gasket.height=.009; gasket.top_radius=.025; gasket.bottom_radius=.025; gasket.radial_segments=12
		var bolt:=MeshInstance3D.new()
		bolt.name="RecessedAnchorHead"
		bolt.position=Vector3(x,.139,0.)
		bolt.mesh=gasket
		bolt.material_override=_paint(Color("#62615b"),.55)
		anchor.add_child(bolt,true)
	min_rear_gap=minf(min_rear_gap,float(row.clear_m))
	supports+=1

func _chamfer()->ArrayMesh:
	# Six cross-section corners, top pitched into the parking surface.
	var profile := PackedVector2Array([Vector2(-.117,0),Vector2(.117,0),Vector2(.117,.065),Vector2(.074,.143),Vector2(-.074,.143),Vector2(-.117,.065)])
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size():
		var a:=profile[i]
		var b:=profile[(i+1)%profile.size()]
		var v:=[Vector3(-.86,a.y,a.x),Vector3(.86,a.y,a.x),Vector3(-.86,b.y,b.x),Vector3(.86,b.y,b.x)]
		for j in [0,2,1,2,3,1]:
			st.set_uv(Vector2(v[j].x,v[j].y+v[j].z)*2.8)
			st.add_vertex(v[j])
	for side:float in [-1.,1.]:
		for i in range(1,profile.size()-1):
			for j in ([0,i+1,i] if side<0 else [0,i,i+1]):
				st.set_uv(profile[j]*2.8)
				st.add_vertex(Vector3(.86*side,profile[j].y,profile[j].x))
	st.generate_normals()
	st.generate_tangents()
	var parts:=st.commit()
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color("#b6b2a3")
	finish.albedo_texture=CONCRETE
	finish.normal_enabled=true
	finish.normal_texture=NORMALS
	finish.normal_scale=.46
	finish.roughness=.89
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	parts.surface_set_material(0,finish)
	return parts

func _paint(tint:Color,metal:float)->Material:
	if not visual_mat.has(tint):
		var f:=StandardMaterial3D.new()
		f.albedo_color=tint; f.metallic=metal; f.roughness=.72
		visual_mat[tint]=f
	return visual_mat[tint]

func _part(parent:Node3D,id:String,p:Vector3,s:Vector3,tint:Color)->void:
	var view:=MeshInstance3D.new()
	view.name=id
	var mesh:=BoxMesh.new()
	mesh.size=s
	mesh.material=_paint(tint,.05)
	view.mesh=mesh
	view.position=p
	parent.add_child(view,true)
