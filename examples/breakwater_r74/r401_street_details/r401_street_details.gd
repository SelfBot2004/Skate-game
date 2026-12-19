extends Node3D
## Paint and ordinary expansion seams only; all native floors stay intact.
const ID := "R401SouthDual"
const REGISTER := "res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
const PAINT := preload("res://examples/breakwater_r74/r401_street_details/industrial_thermoplastic.gdshader")
const CLUSTER := Vector2(21.1,29.1)
var defer_fixture := false
var fixture_ready := false
var fixture_error := ""
var dashes: Array[Vector2] = []
var installed: Array[Dictionary] = []
var paint: ShaderMaterial
var expansion: StandardMaterial3D
var seal: StandardMaterial3D
@onready var terrain: Node3D=$"../R74Terrain"

func _ready() -> void:
	if not defer_fixture: install()

func surface(s:float,u:float) -> Vector3:
	var p:Vector3=terrain.batch_center_at(ID,s)
	var n:Vector2=terrain.batch_right_at(ID,s)
	return Vector3(p.x+n.x*u,terrain.batch_surface_y(ID,s,u),p.z+n.y*u)

func approved_marks(register:Dictionary, hard:Vector2) -> Array[Vector2]:
	var selected:Array[Vector2]=[]
	for r:Dictionary in register.get("centre_mark_candidates",[]):
		if r.road!="R401" or r.diagram!="1008" or not is_equal_approx(float(r.width_m),.10):
			continue
		var span:=Vector2(r.chainage_m[0],r.chainage_m[1])
		if not is_equal_approx(span.y-span.x,2.): continue
		if span.x>=hard.x+1.25 and span.y<=hard.y-1.25:
			selected.append(span)
	return selected

func install() -> void:
	if fixture_ready: return
	var target:Dictionary={}
	for row:Dictionary in terrain.road_rows:
		if row.id==ID: target=row
	if target.is_empty() or target.road!="R401" or target.section!="dual" or not is_equal_approx(float(target.width_m),7.3):
		fixture_error="R401 dual 7.3m hard profile missing"
		return
	var t:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(REGISTER))
	var span:=Vector2(target.start_m,target.end_m)
	var selected:=approved_marks(t,span)
	if selected!=[Vector2(18.,20.),Vector2(24.,26.),Vector2(30.,32.)]:
		fixture_error="Absent or changed complete layout from R7.2"
		return
	if CLUSTER.x<span.x+1.25 or CLUSTER.y>span.y-1.25:
		fixture_error="Seam cluster would leave hard sidewalk"
		return
	paint=ShaderMaterial.new()
	paint.shader=PAINT
	expansion=_mat(Color("#595b55"))
	seal=_mat(Color("#74756a"))
	for x:Vector2 in selected:
		dashes.append(x)
		_strip("Dash%04d"%int(x.x*100.),x,Vector2(-.05,.05),.0038,paint,"Carriageway")
	# One compact stopped run along a replacement run of slabs. Slab
	# joints recur at unequal spacing (not a streetwide scatter pass).
	for s:float in [21.34,23.29,25.22,27.14,29.02]:
		_strip("WalkExpansion%04d"%int(s*100.),Vector2(s-.007,s+.007),Vector2(3.855,5.555),
			.0037,expansion,"RightFootway")
	# Separate kerb blocks, flush seal across the 16cm kerb top, not a
	# dropped kerb or a new crossing. Their joins deliberately miss slab joins.
	for s:float in [21.61,22.59,23.61,24.53,25.55,26.51,27.57,28.58]:
		_strip("KerbSeal%04d"%int(s*100.),Vector2(s-.006,s+.006),Vector2(3.691,3.801),
			.0038,seal,"RightKerb")
	fixture_ready=true

func _mat(c:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c; m.roughness=.92
	return m

func _strip(label:String, s:Vector2,u:Vector2,lift:float,mat:Material,owner:String)->void:
	var steps:=maxi(1,ceili((s.y-s.x)/.125))
	# Two UV columns are separated at u=0 across the surveyed crown
	# so the marking never bridges the tangent with a chord.
	var cross:Array[float]=[u.x,u.y]
	if u.x<0. and u.y>0.: cross.insert(1,0.)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(steps):
		for j in range(cross.size()-1):
			var s0:=lerpf(s.x,s.y,float(i)/steps)
			var s1:=lerpf(s.x,s.y,float(i+1)/steps)
			var a:=Vector2(s0,cross[j])
			var b:=Vector2(s1,cross[j])
			var c:=Vector2(s1,cross[j+1])
			var d:=Vector2(s0,cross[j+1])
			for q:Vector2 in [a,b,c,a,c,d]:
				st.set_normal(Vector3.UP)
				st.set_uv(q)
				st.add_vertex(surface(q.x,q.y)+Vector3.UP*lift)
	var view:=MeshInstance3D.new()
	view.name=label
	view.mesh=st.commit()
	view.material_override=mat
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	installed.append({"mesh":view,"role":owner,"from":s.x,"to":s.y,"min_u":u.x,"max_u":u.y})
