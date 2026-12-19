extends Node3D
## New road preview only. Physical hold furniture; no crossing, road or grade
## mesh here. Intentionally never touches the existing K3-16 / H03 guards.
@export_node_path("Node3D") var terrain_path := NodePath("../R74Terrain")
@export var install_site_holds := true
const GRADE := Color("#566260")
const ZINC := Color("#a7b3af")
const AMBER := Color("#d7a242")
const HEIGHT := 1.22
const DEPTH := .12
const RETURN_MARGIN := .05
const TRAFFIC_REGISTER := "res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
var generated := false
var installed: Dictionary = {}
var _visual_batches: Dictionary = {}

func _ready() -> void:
	var road := get_node_or_null(terrain_path)
	if road == null or not road.has_method("n02_center_at") or not road.has_method("n02_surface_y") or not road.has_method("n02_right_at"):
		return
	var hw: float = road.n02_pave_half_m
	var cw: float = road.n02_cut_half_m
	if hw < 5.0 or cw < hw or cw > 9.0:
		push_error("N02 closure cannot bound the surveyed surface")
		return
	var t0 := float(road.n02_start_s)
	var t1 := float(road.n02_end_s)
	var title := ["N02WestEndStop","N02EastEndStop"]
	for i in 2:
		var s := t0+.14 if i==0 else t1-.14
		var centre: Vector3 = road.n02_center_at(s)
		var normal: Vector2 = road.n02_right_at(s)
		var pave: Vector2 = Vector2(-road.n02_pave_extent_at(s,-1),road.n02_pave_extent_at(s,1)) if road.has_method("n02_pave_extent_at") else Vector2(-hw,hw)
		var cut: Vector2 = Vector2(-road.n02_cut_extent_at(s,-1),road.n02_cut_extent_at(s,1)) if road.has_method("n02_cut_extent_at") else Vector2(-cw,cw)
		var bottom := INF
		for u in [pave.x,pave.x+.18,-3.4,-1.75,0.,1.75,3.4,pave.y-.18,pave.y]:
			bottom = minf(bottom,road.n02_surface_y(s,u))
		if not centre.is_finite() or not is_finite(bottom) or absf(normal.length()-1.)>.006:
			push_error("Invalid N02 cap datum")
			return
		var location := Vector2(centre.x,centre.z)+normal*(cut.x+cut.y)*.5
		var width := cut.y-cut.x+2.*RETURN_MARGIN
		if not _is_clear_of_site_reserve(location,normal,width):
			return
		_panel(title[i],location,normal,width,bottom-.18,"N02 ROAD CLOSED",&"n02_terminal_guard",i==0)
		installed[title[i]].station = s
		installed[title[i]].road_paved_width = pave.y-pave.x
		installed[title[i]].road_cut_width = cut.y-cut.x
	if install_site_holds and not _install_crossing_holds(road):
		return
	generated = true

func _is_clear_of_site_reserve(center:Vector2,across:Vector2,width:float) -> bool:
	var right := Vector2(-across.y,across.x)
	var poly := PackedVector2Array()
	for off:Vector2 in [Vector2(-width/2,-.075),Vector2(width/2,-.075),Vector2(width/2,.075),Vector2(-width/2,.075)]:
		poly.append(center+across*off.x+right*off.y)
	for b:Rect2 in [Rect2(-202,151,17,12),Rect2(-181,153,23,11)]:
		var border := PackedVector2Array([b.position,Vector2(b.end.x,b.position.y),b.end,Vector2(b.position.x,b.end.y)])
		if not Geometry2D.intersect_polygons(poly,border).is_empty():
			push_error("N02 hold invades B10 or Y08 asset reserve.")
			return false
	return true

func _install_crossing_holds(road:Node3D) -> bool:
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(TRAFFIC_REGISTER))
	if not source is Dictionary: return false
	var loaded := 0
	for row:Dictionary in source.get("physical_crossing_candidates",[]):
		if row.get("id") not in ["PC12","PC37"]: continue
		var station := float(row.chainage_m)
		var p3: Vector3=road.n02_center_at(station)
		var c:=Vector2(p3.x,p3.z)
		var n:Vector2=road.n02_right_at(station)
		var pave:Vector2 = Vector2(-road.n02_pave_extent_at(station,-1),road.n02_pave_extent_at(station,1)) if road.has_method("n02_pave_extent_at") else Vector2(-road.n02_pave_half_m,road.n02_pave_half_m)
		var anchor:=Vector2(row.point_xz[0],row.point_xz[1])
		# Guards follow crossing desire-line, not arbitrary offset XZ. Axis
		# across each approach keeps 3.5m skate or 2m staff route fully held.
		for xy:Array in row.ends[0]:
			var d:Vector2=(Vector2(xy[0],xy[1])-anchor).normalized()
			var side := signf(d.dot(n))
			var target := pave.y if side>0 else pave.x
			var width := 4.14 if row.id=="PC12" else 2.61
			var across:=Vector2(-d.y,d.x)
			# Add the possible panel-axis excursion, guaranteeing that the
			# entire grille is outside the nominal paved edge at this stake.
			var pad := .30+absf(across.dot(n))*width*.5
			var pos:=anchor+d*((target+side*pad-(anchor-c).dot(n))/d.dot(n))
			if not _is_clear_of_site_reserve(pos,across,width):
				return false
			var bottom:=INF
			for u:float in [-width*.49,-width*.25,0.,width*.25,width*.49]:
				var y:float=road.macro_y(pos+across*u)
				bottom=minf(bottom,y)
			if not is_finite(bottom):
				return false
			var id:=String(row.id)+("SouthHold" if d.y>0 else "NorthHold")
			_panel(id,pos,across,width,bottom-.165,String(row.id)+" ACCESS HELD",&"n02_crossing_guard",false)
			installed[id].station=station
			installed[id].anchor_xz=anchor
			installed[id].normal_setback_m=pad
			loaded += 1
	return loaded==4

func _mat(color:Color,metal:=0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .61
	material.metallic = metal
	return material

func _cube(_parent:Node3D,_label:String,p:Vector3,size:Vector3,mat:Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size=size
	# Many infill pieces, three batched visual surfaces per guard.
	if not _visual_batches.has(mat):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(mat)
		_visual_batches[mat]=batch
	var batch:SurfaceTool = _visual_batches[mat]
	batch.append_from(mesh,0,Transform3D(Basis.IDENTITY,p))

func _panel(id:String,center:Vector2,across:Vector2,width:float,bottom:float,text:String,group:StringName,reverse:bool) -> void:
	var body := StaticBody3D.new()
	body.name=id
	body.collision_mask=0
	body.position=Vector3(center.x,bottom,center.y)
	body.rotation.y=-atan2(across.y,across.x)
	body.add_to_group(group)
	add_child(body)
	var collider := CollisionShape3D.new()
	collider.position.y=HEIGHT*.5
	var shape := BoxShape3D.new()
	shape.size=Vector3(width,HEIGHT,DEPTH)
	collider.shape=shape
	body.add_child(collider)
	_visual_batches.clear()
	var zinc := _mat(ZINC,.53)
	var steel := _mat(GRADE,.43)
	var amber := _mat(AMBER,.04)
	var steps := maxi(2,ceili(width/1.6))
	for i in steps+1:
		var x := lerpf(-width*.5+.046,width*.5-.046,float(i)/steps)
		_cube(body,"Stanchion%02d"%i,Vector3(x,.606,0),Vector3(.075,1.21,.075),steel)
		_cube(body,"Shoe%02d"%i,Vector3(x,.14,0),Vector3(.108,.082,.117),zinc)
	for j:int in 3:
		var y: float = [.257,.55,1.168][j]
		var depth := .11 if j==1 else .086
		_cube(body,"SquareRail%d"%j,Vector3(0,y,0),Vector3(width-.017,.041,depth),zinc)
	var bars := ceili(width/.19)
	for i in bars:
		var x := lerpf(-width*.5,width*.5,(float(i)+.5)/bars)
		_cube(body,"Infill%02d"%i,Vector3(x,.717,0),Vector3(.012,.915,.018),steel)
	_cube(body,"AmberHazardBoard",Vector3(0,.615,0),Vector3(width-.04,.112,.116),amber)
	for i in range(steps*2+1):
		var x := lerpf(-width*.45,width*.45,float(i)/(steps*2))
		_cube(body,"DarkReflector%02d"%i,Vector3(x,.614,0),Vector3(.185,.109,.119),steel)
	var face := -1. if reverse else 1.
	_cube(body,"DarkWeldedSign",Vector3(0,.941,0),Vector3(1.78,.245,.093),steel)
	for m: Material in _visual_batches:
		var v:=MeshInstance3D.new()
		v.mesh=_visual_batches[m].commit()
		body.add_child(v)
	_visual_batches.clear()
	var sign := Label3D.new()
	sign.name="HeldStatus"
	sign.position=Vector3(0,.94,face*.051)
	sign.font_size=30
	sign.pixel_size=.0025
	sign.outline_size=0
	sign.text=text
	sign.modulate=Color("#f4e3b7")
	sign.double_sided=false
	sign.rotation.y=PI if reverse else 0.
	body.add_child(sign)
	installed[id] = {"center_xz":center,"axis":across,"width":width,"bottom":bottom,"hold":str(group),"body":body}
