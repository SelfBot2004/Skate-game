extends Node3D
## Render-only details above the unchanged native R402 floor.
const DATA_PATH := "res://examples/breakwater_r74/r402_details/placements.json"
const REPAIR_SHADER := preload("res://examples/breakwater_r74/r402_details/repair_surface.gdshader")
var defer_fixture := false
var ready_geometry := false
var fixture_error := ""
var footprints: Array[Dictionary] = []
var material_bank := {}
@onready var terrain: Node3D = $"../R74Terrain"

func _ready() -> void:
	if not defer_fixture:
		install_details()

func sample_station(s: float, u: float) -> Vector3:
	var c: Vector3=terrain.batch_center_at("R402Middle",s)
	var w: Vector2=terrain.batch_right_at("R402Middle",s)
	return Vector3(c.x+w.x*u,terrain.batch_surface_y("R402Middle",s,u),c.z+w.y*u)

func install_details() -> void:
	if ready_geometry: return
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	var selected: Dictionary={}
	for r: Dictionary in terrain.road_rows:
		if r.id==data.span: selected=r
	if selected.is_empty() or selected.road!="R402" or selected.width_m!=7.:
		fixture_error="Expected verified R402Middle, 7m unmarked service road"
		return
	if data.features.size()!=4:
		fixture_error="Exactly four allowlisted details required"
		return
	var seen: Dictionary={}
	for f: Dictionary in data.features:
		var s: float=f.s
		var u: float=f.u
		var left: float=u-f.half_u
		var right: float=u+f.half_u
		var floor_ok: bool=false
		if f.owner=="Carriageway":
			floor_ok=left>-3.49 and right<3.49
		elif f.owner=="RightFootway":
			floor_ok=left>3.66 and right<selected.left_pave_m
		if seen.has(f.id) or not floor_ok or s-f.half_s<selected.start_m+1.50 or s+f.half_s>selected.end_m-1.50:
			fixture_error="Unsafe logical support or cap margin for "+f.id
			return
		if f.kind not in ["gully","duct","trench","pothole"]:
			fixture_error="Unknown detail "+f.id
			return
		seen[f.id]=true
	var coat:=ShaderMaterial.new()
	coat.shader=REPAIR_SHADER
	material_bank.patch=coat
	material_bank.tar=_solid(Color("#1d2020"),0.,.97)
	material_bank.frame=_solid(Color("#3f4241"),.68,.72)
	material_bank.iron=_solid(Color("#535552"),.68,.81)
	material_bank.ridge=_solid(Color("#66635c"),.70,.80)
	material_bank.void=_solid(Color("#191c1e"),.04,.99)
	for f: Dictionary in data.features:
		var root_node:=Node3D.new()
		root_node.name=f.id
		add_child(root_node)
		if f.kind in ["gully","duct"]:
			_utility(root_node,f)
		else:
			_patch(root_node,f)
		footprints.append(f)
	ready_geometry=true

func _solid(tint:Color,metal:float,rough:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.metallic=metal
	m.roughness=rough
	return m

func _sw(f: Dictionary,a:Array, offset:float)->PackedVector2Array:
	var p:=PackedVector2Array()
	for q:Vector2 in a:
		p.append(Vector2(f.s+q.x*f.half_s*offset,f.u+q.y*f.half_u*offset))
	return p

func _rect(n:Node3D, f:Dictionary, q:Rect2, off:float, key:String) -> void:
	_surface(n,_sw(f,[q.position, Vector2(q.end.x,q.position.y),q.end,Vector2(q.position.x,q.end.y)],1.),off,key)

func _patch(n:Node3D, f:Dictionary) -> void:
	var edge: Array
	if f.kind=="trench":
		edge=[Vector2(-.82,-1),Vector2(.57,-.97),Vector2(.66,-.39),Vector2(.85,.44),
			Vector2(.72,1),Vector2(-.64,.985),Vector2(-.86,.32),Vector2(-.92,-.35)]
	else:
		edge=[Vector2(-.91,-.13),Vector2(-.75,-.79),Vector2(-.34,-.94),Vector2(.17,-.84),
			Vector2(.55,-.96),Vector2(.91,-.53),Vector2(1.,-.04),Vector2(.70,.52),
			Vector2(.37,.87),Vector2(-.18,.95),Vector2(-.64,.70),Vector2(-.87,.30)]
	_surface(n,_sw(f,edge,1.),.0035,"tar")
	_surface(n,_sw(f,edge,.966),.0048,"patch")

func _utility(n:Node3D, f:Dictionary) -> void:
	_rect(n,f,Rect2(-1.,-1.,2.,2.),.0036,"frame")
	_rect(n,f,Rect2(-.89,-.81,1.78,1.62),.0046,"void")
	if f.kind=="gully":
		# Slim parallel wheel-friendly slots, long axis across direction of travel.
		for i in 8:
			_rect(n,f,Rect2(-.82+i*.219,-.79,.12,1.58),.0065,"iron")
		for u:float in [-.70,.70]:
			_rect(n,f,Rect2(-.89,u-.055,1.78,.11),.0067,"ridge")
	else:
		_rect(n,f,Rect2(-.87,-.80,1.74,1.60),.006,"iron")
		for a:int in 7:
			for b:int in 3:
				var x:float=-.71+a*.235
				var y:float=-.54+b*.54
				_rect(n,f,Rect2(x,y,.109,.116),.0078,"ridge")
		for v:float in [-.75,.75]:
			_rect(n,f,Rect2(v-.035,-.64,.07,.25),.008,"void")

func _surface(n:Node3D,p:PackedVector2Array,lift:float,key:String) -> void:
	var inds:=Geometry2D.triangulate_polygon(p)
	if inds.is_empty(): return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,inds.size(),3):
		var a:=sample_station(p[inds[i]].x,p[inds[i]].y)+Vector3.UP*lift
		var b:=sample_station(p[inds[i+1]].x,p[inds[i+1]].y)+Vector3.UP*lift
		var c:=sample_station(p[inds[i+2]].x,p[inds[i+2]].y)+Vector3.UP*lift
		if (b-a).cross(c-a).y>0.:
			var h:=c
			c=b
			b=h
		for v: Vector3 in [a,b,c]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x,v.z))
			st.add_vertex(v)
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=material_bank[key]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(node)
