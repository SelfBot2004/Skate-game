extends Node3D
## Solid holds across the four exact N02 test strip ends. This kit does not
## create the absent junction, driveway, crossing, or any motion/operation.
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const REG := "res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
const HALF_CUT := 6.26
const HEIGHT := 1.30
const DEPTH := .18
const INSET := .16
const SPANS := [Vector2(220.,239.),Vector2(263.,280.)]
const INNER_J05_HOLD := Vector2(241.699,257.699)
const IDS := [["N02P75WestOuterHold","N02P75WestJ05Hold"],["N02P75EastJ05Hold","N02P75EastOuterHold"]]
var installed: Dictionary = {}
var closed_ready := false
var _metal := StandardMaterial3D.new()
var _zinc := StandardMaterial3D.new()
var _warning := StandardMaterial3D.new()
var _dark := StandardMaterial3D.new()

func _ready() -> void:
	_install.call_deferred()

func _install() -> void:
	if closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("p75_road_center_at") or not terrain.has_method("p75_road_right_at") or not terrain.has_method("p75_road_surface_y"):
		return
	var actual:Variant=terrain.get("p75_road_spans")
	if not actual is Array or actual.size()!=SPANS.size() or not terrain.has_method("p75_road_cut_extent_at"):
		return
	for i in SPANS.size():
		if actual[i]!=SPANS[i]:
			push_error("P75 terminal alignment requires resurvey.")
			return
	if not (SPANS[0].y+1.25<INNER_J05_HOLD.x and SPANS[1].x-1.25>INNER_J05_HOLD.y):
		return
	var map:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var reg:Variant=JSON.parse_string(FileAccess.get_file_as_string(REG))
	if not map is Dictionary or not reg is Dictionary:
		return
	var reserves: Dictionary={}
	for item:Dictionary in map.get("items",[]):
		if item.id in ["P75","P75-REAR"]:
			reserves[item.id]=_polygon(item.geometry.coordinates[0])
		elif item.id=="P75-D":
			reserves[item.id]=_road_reservation(item)
	if reserves.size()!=3:
		return
	for row:Dictionary in reg.get("physical_crossing_candidates",[]):
		if row.road=="N02":
			for span:Vector2 in SPANS:
				if float(row.chainage_m)>=span.x-1.25 and float(row.chainage_m)<=span.y+1.25:
					push_error("P75 road hold needs new crossing disposition.")
					return
	var specs:Array[Dictionary]=[]
	for i in SPANS.size():
		var span:Vector2=SPANS[i]
		for j in 2:
			var station:=span.x+INSET if j==0 else span.y-INSET
			var c:Vector3=terrain.call("p75_road_center_at",station)
			var n:Vector2=terrain.call("p75_road_right_at",station)
			for side:float in [-1.,1.]:
				var width:float=terrain.call("p75_road_cut_extent_at",station,side)
				if absf(width-HALF_CUT)>.002:
					push_error("P75 terminal span cannot cover changed road shell.")
					return
			var mid:=Vector2(c.x,c.z)
			if not c.is_finite() or absf(n.length()-1.)>.005:
				return
			var t:=Vector2(-n.y,n.x)
			var footprint:=PackedVector2Array()
			for o:Vector2 in [Vector2(-HALF_CUT-.05,-DEPTH*.5),Vector2(HALF_CUT+.05,-DEPTH*.5),Vector2(HALF_CUT+.05,DEPTH*.5),Vector2(-HALF_CUT-.05,DEPTH*.5)]:
				footprint.append(mid+n*o.x+t*o.y)
			for id:String in reserves:
				if not Geometry2D.intersect_polygons(footprint,reserves[id]).is_empty():
					push_error("P75 road hold invades " + id)
					return
			var bottom:=INF
			for u:float in [-6.26,-5.61,-3.65,-2.,0.,2.,3.65,5.61,6.26]:
				var h:float=terrain.call("p75_road_surface_y",station,u)
				bottom=minf(bottom,h)
			if not is_finite(bottom):
				return
			specs.append({"id":IDS[i][j],"xz":mid,"axis":n,"station":station,"bottom":bottom-.195,"terminal":span.x if j==0 else span.y,"offset_sign":1. if j==0 else -1.,"inner":(j==1 if i==0 else j==0),"footprint":footprint})
	_material(_metal,Color("#424d4e"),.50,.73)
	_material(_zinc,Color("#95a4a1"),.62,.60)
	_material(_warning,Color("#cf9a48"),.05,.71)
	_material(_dark,Color("#303b3c"),.20,.62)
	for spec:Dictionary in specs:
		_make_panel(spec)
	closed_ready=installed.size()==4

func _polygon(points:Array) -> PackedVector2Array:
	var p:=PackedVector2Array()
	for xy:Array in points:
		p.append(Vector2(xy[0],xy[1]))
	return p

func _road_reservation(item:Dictionary) -> PackedVector2Array:
	var endpoints:=_polygon(item.points)
	var d:=(endpoints[1]-endpoints[0]).normalized()
	var n:=Vector2(-d.y,d.x)*float(item.width)*.5
	var a:=endpoints[0]-d*.02
	var b:=endpoints[1]+d*.02
	return PackedVector2Array([a-n,b-n,b+n,a+n])

func _material(mat:StandardMaterial3D,color:Color,metal:float,roughness:float) -> void:
	mat.albedo_color=color
	mat.metallic=metal
	mat.roughness=roughness

func _part(batches:Dictionary,mat:Material,at:Vector3,size:Vector3) -> void:
	if not batches.has(mat):
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(mat)
		batches[mat]=surface
	var primitive:=BoxMesh.new()
	primitive.size=size
	(batches[mat] as SurfaceTool).append_from(primitive,0,Transform3D(Basis.IDENTITY,at))

func _make_panel(spec:Dictionary) -> void:
	var axis:Vector2=spec.axis
	var xz:Vector2=spec.xz
	var frame:=StaticBody3D.new()
	frame.name=spec.id
	frame.position=Vector3(xz.x,spec.bottom,xz.y)
	frame.rotation.y=-atan2(axis.y,axis.x)
	frame.collision_layer=1
	frame.collision_mask=0
	frame.add_to_group("p75_road_terminal_guard")
	add_child(frame)
	var solid:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	var w:=(HALF_CUT+.05)*2.
	shape.size=Vector3(w,HEIGHT,DEPTH)
	solid.shape=shape
	solid.position.y=HEIGHT*.5
	frame.add_child(solid)
	var a:Dictionary={}
	for i in 8:
		var x:=lerpf(-w*.5+.066,w*.5-.066,float(i)/7.)
		_part(a,_metal,Vector3(x,.663,0),Vector3(.106,1.24,.115))
		_part(a,_zinc,Vector3(x,1.281,0),Vector3(.123,.038,.129))
		_part(a,_zinc,Vector3(x,.24,0),Vector3(.132,.072,.157))
		for off:float in [-.052,.052]:
			_part(a,_dark,Vector3(x+off,.261,.071),Vector3(.022,.021,.018))
	for y:float in [.225,.65,1.18]:
		_part(a,_zinc,Vector3(0,y,0),Vector3(w-.025,.068,.106))
	for j in 72:
		var x:=lerpf(-w*.5+.018,w*.5-.018,float(j)/71.)
		_part(a,_metal,Vector3(x,.665,0),Vector3(.012,1.09,.02))
	for k in 13:
		var x:=float(k-6)*.965
		_part(a,_dark,Vector3(x,.61,0),Vector3(.623,.165,.165))
		for i in 3:
			_part(a,_warning,Vector3(x+float(i-1)*.147,.61,0),Vector3(.073,.108,.171))
	_part(a,_dark,Vector3(0,.92,0),Vector3(2.8,.221,.132))
	var v:=MeshInstance3D.new()
	v.name="BatchedIsolationScreen"
	var m:=ArrayMesh.new()
	for key:Material in a:
		(a[key] as SurfaceTool).commit(m)
	v.mesh=m
	frame.add_child(v)
	# Signed on each side because the interrupted project reads from many angles.
	for sign:float in [-1.,1.]:
		var l:=Label3D.new()
		l.text="J05 • NO THROUGH ROUTE" if spec.inner else "N02 • ROAD CLOSED"
		l.modulate=Color("#e0d7bd")
		l.position=Vector3(0,.92,sign*.067)
		l.outline_size=0
		l.font_size=38
		l.pixel_size=.0044
		l.double_sided=false
		l.rotation.y=0. if sign>0. else PI
		frame.add_child(l)
	spec.body=frame
	spec.width=w
	installed[spec.id]=spec
