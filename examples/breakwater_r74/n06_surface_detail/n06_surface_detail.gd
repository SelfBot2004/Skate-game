extends Node3D
## Small opt-in wear layer, all original native supports and closures retained.
const DATA := "res://examples/breakwater_r74/n06_surface_detail/placements.json"
const REGISTER := "res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
const PATCH := preload("res://examples/breakwater_r74/n06_surface_detail/warehouse_patch.gdshader")
var defer_fixture:=false
var detail_ready:=false
var detail_error:=""
var placed:Array[Dictionary]=[]
var materials:Dictionary={}
@onready var surface:Node3D=$"../R74Terrain"

func _ready()->void:
	if not defer_fixture: install()

func at(id:String,v:Vector2,lift:float)->Vector3:
	var c:Vector3=surface.batch_center_at(id,v.x)
	var u:Vector2=surface.batch_right_at(id,v.x)
	return Vector3(c.x+u.x*v.y,surface.batch_surface_y(id,v.x,v.y)+lift,c.z+u.y*v.y)

func install()->void:
	if detail_ready: return
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var t:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(REGISTER))
	var spans:Dictionary={}
	for row:Dictionary in surface.road_rows:
		if row.road=="N06" and row.get("survey_offset_m",0.)==d.profile_offset_m:
			spans[row.id]=Vector2(row.start_m,row.end_m)
	if spans.size()!=2 or d.marks.size()!=3 or d.repairs.size()!=3:
		detail_error="Native -0.75m reprofile and six allowlisted locations required"
		return
	for m:Dictionary in d.marks:
		var valid:=false
		for c:Dictionary in t.centre_mark_candidates:
			if c.road=="N06" and c.diagram=="1008" and c.chainage_m==[m.start,m.end] and is_equal_approx(float(c.width_m),.10):
				valid=true
				break
		if not valid or not _fits(spans,m.span,m.start,m.end,.05):
			detail_error="R7.2 mark unavailable or intrudes on a hold"
			return
	for f:Dictionary in d.repairs:
		if f.kind not in ["rough_patch","branch_tarseal"] or not _fits(spans,f.span,f.s-f.ds,f.s+f.ds,absf(f.u)+f.du):
			detail_error="Repair does not fit safe bounded carriageway "+f.id
			return
	materials.paint=_mat(Color("#bdb8a9"),.79)
	materials.seal=_mat(Color("#242321"),.91)
	var pavement:=ShaderMaterial.new()
	pavement.shader=PATCH
	materials.rough=pavement
	for m:Dictionary in d.marks:
		var tri:Array[Vector2]=[]
		for i in 20:
			var a:float=float(m.start)+i*.1
			var b:float=a+.1
			for u:float in [-.05,0.]:
				var v:float=u+.05
				tri.append_array([Vector2(a,u),Vector2(b,u),Vector2(b,v),Vector2(a,u),Vector2(b,v),Vector2(a,v)])
		_mesh("N06Dash%d"%int(m.start),m.span,tri,.0042,"paint")
	for f:Dictionary in d.repairs:
		if f.kind=="rough_patch":
			var ring:PackedVector2Array=PackedVector2Array([
				Vector2(-.87,-.19),Vector2(-.79,-.72),Vector2(-.31,-.93),Vector2(.16,-.76),Vector2(.59,-.88),
				Vector2(.96,-.39),Vector2(.88,.26),Vector2(.58,.56),Vector2(.30,.97),Vector2(-.22,.84),Vector2(-.67,.56)])
			if f.s>170.: ring.reverse()
			_patch_polygon(f,ring,1.,.0036,"seal")
			_patch_polygon(f,ring,.959,.0051,"rough")
		else:
			var lines:=[[Vector2(-.92,.53),Vector2(-.50,.26),Vector2(-.27,.59),Vector2(.17,.31),Vector2(.40,.44),Vector2(.92,-.14)],
				[Vector2(-.27,.59),Vector2(-.10,.13),Vector2(.12,-.23),Vector2(.45,-.63)],
				[Vector2(.40,.44),Vector2(.68,.63),Vector2(.88,.61)]]
			var tar:Array[Vector2]=[]
			for branch:Array in lines:
				for i in range(1,branch.size()):
					var a:=_loc(f,branch[i-1],1.)
					var b:=_loc(f,branch[i],1.)
					var d1:Vector2=(b-a).orthogonal().normalized()*.011
					tar.append_array([a-d1,b-d1,b+d1,a-d1,b+d1,a+d1])
			_mesh(f.id,f.span,tar,.0046,"seal")
	detail_ready=true

func _fits(spans:Dictionary,id:String,a:float,b:float,max_offset:float)->bool:
	return spans.has(id) and a>=spans[id].x+1.25 and b<=spans[id].y-1.25 and max_offset<3.47

func _loc(f:Dictionary,p:Vector2,amount:float)->Vector2:
	return Vector2(f.s+p.x*f.ds*amount,f.u+p.y*f.du*amount)

func _patch_polygon(f:Dictionary,p:PackedVector2Array,amount:float,lift:float,key:String)->void:
	var tri:Array[Vector2]=[]
	for i:int in Geometry2D.triangulate_polygon(p):
		tri.append(_loc(f,p[i],amount))
	_mesh(f.id+key,f.span,tri,lift,key)

func _mat(c:Color,r:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=r
	return m

func _mesh(id:String,span:String,tri:Array[Vector2],lift:float,key:String)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,tri.size(),3):
		var a:=at(span,tri[i],lift)
		var b:=at(span,tri[i+1],lift)
		var c:=at(span,tri[i+2],lift)
		if (b-a).cross(c-a).y>0.:
			var swap:=b
			b=c
			c=swap
		for v:Vector3 in [a,b,c]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x,v.z))
			st.add_vertex(v)
	var mesh:=MeshInstance3D.new()
	mesh.name=id
	mesh.mesh=st.commit()
	mesh.material_override=materials[key]
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	placed.append({"span":span,"mesh":mesh})
