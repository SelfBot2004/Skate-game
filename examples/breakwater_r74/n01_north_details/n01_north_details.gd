extends Node3D
## Cast-iron visual inset faces and exact held-road paint only.
const CONFIG := "res://examples/breakwater_r74/n01_north_details/placements.json"
const REG := "res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
var defer_fixture:=false
var installed:=false
var fixture_error:=""
var groups:Array[String]=[]
var meshes:Array[MeshInstance3D]=[]
var coat:Dictionary={}
@onready var terrain:Node3D=$"../R74Terrain"

func _ready() -> void:
	if not defer_fixture: install()

func surface(p:Vector2,extra:float=0.)->Vector3:
	var c:Vector3=terrain.r401_central_center_at(p.x)
	var n:Vector2=terrain.r401_central_right_at(p.x)
	return Vector3(c.x+n.x*p.y,terrain.r401_central_surface_y(p.x,p.y)+extra,c.z+n.y*p.y)

func install()->void:
	if installed: return
	var f:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	var r:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(REG))
	if not terrain.r401_central_installed or terrain.r401_central_spans!=[Vector2(167.75,192.5)] or f.details.size()!=3:
		fixture_error="Existing capped north profile required"
		return
	var filtered:Array=[]
	for row:Dictionary in r.centre_mark_candidates:
		if row.road=="N01" and row.diagram=="1008" and is_equal_approx(float(row.width_m),.10) and row.chainage_m[0]>=169. and row.chainage_m[1]<=191.25:
			filtered.append(row.chainage_m)
	if filtered!=f.marks_m or filtered.size()!=3:
		fixture_error="R7.2 candidates or terminal gaps changed"
		return
	for row:Dictionary in f.details:
		if row.s-row.half_s<169. or row.s+row.half_s>191.25 or absf(row.u)+row.half_u>3.605:
			fixture_error="Unapproved kerb/terminal encroachment"
			return
	for mat:Array in [
		["paint","#bdbbad",0.,.8],["asphaltBead","#22231f",0.,.92],["rim","#4a4b46",.64,.84],
		["iron","#514f46",.66,.72],["slot","#191a18",.1,.95],["stamped","#666257",.63,.78]]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(mat[1])
		m.metallic=mat[2]
		m.roughness=mat[3]
		coat[mat[0]]=m
	for mark:Array in filtered:
		var owner:=_group("R72Dash%d"%int(mark[0]*1000.))
		var verts:Array[Vector2]=[]
		for i in 20:
			for u:float in [-.05,0.]:
				var lo:=float(mark[0])+i*.1
				var l:=Vector2(lo,u)
				var h:=Vector2(lo+.1,u+.05)
				verts.append_array(_quad(l,h))
		_mesh(owner,verts,.0042,"paint")
	for row:Dictionary in f.details:
		var owner:=_group(row.id)
		var center:=Vector2(row.s,row.u)
		var half:=Vector2(row.half_s,row.half_u)
		if row.type=="slotted":
			_rect(owner,center,half,.0036,"asphaltBead")
			_rect(owner,center,half*.925,.0045,"rim")
			_rect(owner,center,half*.84,.0055,"slot")
			for i in 7:
				var at:float=-.70+.2333333*i
				_rect(owner,center+Vector2(half.x*at,0.),Vector2(half.x*.065,half.y*.81),.007,"iron")
			_rect(owner,center,Vector2(half.x*.83,.013),.0076,"stamped")
		else:
			var patch:Array[Vector2]=[]
			var lid:Array[Vector2]=[]
			for i in 40:
				var a:=Vector2.from_angle(float(i)*TAU/40.)
				var b:=Vector2.from_angle(float(i+1)*TAU/40.)
				patch.append_array([center,center+a*half,center+b*half])
				lid.append_array([center,center+a*half*.914,center+b*half*.914])
			_mesh(owner,patch,.004,"rim")
			_mesh(owner,lid,.0055,"iron")
			var blocks:Array[Vector2]=[]
			for i in range(-3,4):
				for j in range(-3,4):
					if i*i+j*j>13 or (i==0 and j==0): continue
					var q:=center+Vector2(i,j)*.069
					blocks.append_array([q+Vector2(-.022,0.),q+Vector2(0.,-.016),q+Vector2(.022,0.),
						q+Vector2(-.022,0.),q+Vector2(.022,0.),q+Vector2(0.,.016)])
			_mesh(owner,blocks,.0078,"stamped")
			_rect(owner,center,Vector2(.095,.027),.0079,"slot")
	installed=true

func _group(label:String)->Node3D:
	var n:=Node3D.new()
	n.name=label
	add_child(n)
	groups.append(label)
	return n

func _quad(lo:Vector2,hi:Vector2)->Array[Vector2]:
	var a:=Vector2(hi.x,lo.y)
	var b:=Vector2(lo.x,hi.y)
	return [lo,a,hi,lo,hi,b]

func _rect(owner:Node3D,p:Vector2,half:Vector2,lift:float,key:String)->void:
	_mesh(owner,_quad(p-half,p+half),lift,key)

func _mesh(owner:Node3D,verts:Array[Vector2],lift:float,key:String)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,verts.size(),3):
		var a:=surface(verts[i],lift)
		var b:=surface(verts[i+1],lift)
		var c:=surface(verts[i+2],lift)
		if (b-a).cross(c-a).y>0.:
			var old:=b
			b=c
			c=old
		for p:Vector3 in [a,b,c]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x,p.z))
			st.add_vertex(p)
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=coat[key]
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(mesh)
	meshes.append(mesh)
