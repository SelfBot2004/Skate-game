extends Node3D
## Original low-profile maintenance furniture around the isolated weigh platform.
## No power, tyre stop, use prompt, or player interaction. All XZ are site metres.
const SERVICE := Rect2(-178.15,153.46,8.50,3.09)
const YARD := Rect2(-181.,153.,23.,11.)
var groups: Dictionary = {}
var ready_isolated := false
var _surfaces: Dictionary = {}
var _materials: Dictionary = {}
var _terrain: Node3D

func _ready() -> void:
	_build.call_deferred()

func _build() -> void:
	if ready_isolated or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	_terrain = get_parent().get_node_or_null("R74Terrain") as Node3D
	if _terrain == null or not _terrain.has_method("weigh_ground_y") or get_parent().get_node_or_null("Y08ClosedYardHolds") == null:
		return
	_palette("body",Color("#627571"),.32,.66)
	_palette("paint",Color("#8b9991"),.24,.53)
	_palette("steel",Color("#747e80"),.54,.57)
	_palette("recess",Color("#303838"),.14,.86)
	_palette("concrete",Color("#8c8980"),.0,.94)
	_palette("warning",Color("#ac904b"),.06,.8)
	_palette("paper",Color("#d4cdab"),.0,.87)
	_cabinet("IsolatedCalibrationCabinet",Vector2(-177.26,154.44),Vector3(1.26,1.58,.79),true)
	_cabinet("IsolatedLoadCellJunction",Vector2(-174.95,154.44),Vector3(.85,.92,.64),false)
	_conduit(Vector2(-176.0,154.44))
	_chest(Vector2(-172.36,154.73))
	_block("WestServiceCornerBlock",Vector2(-177.46,156.07),-.08)
	_block("EastServiceCornerBlock",Vector2(-170.91,155.87),.06)
	if groups.size()!=6:
		return
	var visual := MeshInstance3D.new()
	visual.name="BatchedIsolationServiceAssets"
	var mesh := ArrayMesh.new()
	for key: String in _surfaces.keys():
		var builder: SurfaceTool = _surfaces[key]
		builder.set_material(_materials[key])
		builder.index()
		builder.commit(mesh)
	visual.mesh=mesh
	add_child(visual)
	ready_isolated = true

func _palette(key: String,color: Color,metal: float,rough: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color=color
	mat.metallic=metal
	mat.roughness=rough
	_materials[key]=mat
	var builder:=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surfaces[key]=builder

func _body(id:String,p:Vector2,dimensions:Vector3, yaw:=0.) -> Dictionary:
	var xz:=Rect2(p-Vector2(dimensions.x,dimensions.z)*.5,Vector2(dimensions.x,dimensions.z))
	if not SERVICE.encloses(xz.grow(.10)) or not YARD.encloses(xz.grow(.1)):
		push_error("Y08 equipment reservation: "+id)
		return {}
	var datum:float=_terrain.call("weigh_ground_y",p.x,p.y)
	var body:=StaticBody3D.new()
	body.name=id
	body.position=Vector3(p.x,datum,p.y)
	body.rotation.y=yaw
	body.collision_layer=1
	body.collision_mask=0
	body.add_to_group("y08_isolated_service_equipment")
	add_child(body)
	var form:=BoxShape3D.new()
	form.size=dimensions+Vector3(0,.035,0)
	var col:=CollisionShape3D.new()
	col.position.y=(dimensions.y-.035)*.5
	col.shape=form
	body.add_child(col)
	var record:={"body":body,"dim":dimensions,"p":p,"y":datum,"footprint":xz.grow(.10)}
	groups[id]=record
	return record

func _piece(q:Dictionary, local:Vector3, size:Vector3, key:String, bevel:=0.) -> void:
	if q.is_empty(): return
	var body:Node3D=q.body
	var builder: SurfaceTool=_surfaces[key]
	# Attach 8-point plan-chamfered extrusions in exact terrain/world frame.
	var d:=size*.5
	var b:=minf(bevel,minf(d.x,d.z)*.65)
	var outline: Array[Vector2]
	if b>.0001:
		outline=[Vector2(-d.x+b,-d.z),Vector2(d.x-b,-d.z),Vector2(d.x,-d.z+b),Vector2(d.x,d.z-b),Vector2(d.x-b,d.z),Vector2(-d.x+b,d.z),Vector2(-d.x,d.z-b),Vector2(-d.x,-d.z+b)]
	else:
		outline=[Vector2(-d.x,-d.z),Vector2(d.x,-d.z),Vector2(d.x,d.z),Vector2(-d.x,d.z)]
	var t:=body.transform.translated_local(local)
	var top:=t*Vector3(0,d.y,0)
	var bottom:=t*Vector3(0,-d.y,0)
	for i in outline.size():
		var a:=outline[i]
		var p:=outline[(i+1)%outline.size()]
		var at:=t*Vector3(a.x,d.y,a.y)
		var bt:=t*Vector3(p.x,d.y,p.y)
		var ab:=t*Vector3(a.x,-d.y,a.y)
		var bb:=t*Vector3(p.x,-d.y,p.y)
		_tri(builder,top,at,bt)
		_tri(builder,bottom,bb,ab)
		_tri(builder,at,ab,bb)
		_tri(builder,at,bb,bt)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3) -> void:
	var normal:=(c-a).cross(b-a).normalized()
	for v in [a,b,c]:
		st.set_normal(normal)
		st.add_vertex(v)

func _cabinet(id:String,p:Vector2,d:Vector3,vented:bool) -> void:
	var q:=_body(id,p,d)
	_piece(q,Vector3(0,.062,0),Vector3(d.x,.145,d.z),"concrete",.055)
	_piece(q,Vector3(0,.167,0),Vector3(d.x*.79,.13,d.z*.75),"recess",.018)
	_piece(q,Vector3(0,d.y*.52,-.035),Vector3(d.x*.90,d.y-.31,d.z-.14),"body",.038)
	_piece(q,Vector3(0,d.y-.052,-.014),Vector3(d.x*.98,.104,d.z*.95),"paint",.035)
	var face:=d.z*.5-.037
	_piece(q,Vector3(0,d.y*.52,face-.013),Vector3(d.x*.82,d.y-.355,.042),"recess",.011)
	_piece(q,Vector3(0,d.y*.52,face+.007),Vector3(d.x*.79,d.y-.378,.035),"paint",.011)
	for i in [-1.,1.]:
		_piece(q,Vector3(-d.x*.389,d.y*.53+i*(d.y-.40)*.33,face+.02),Vector3(.040,.085,.035),"steel",.007)
	_piece(q,Vector3(d.x*.30,d.y*.51,face+.029),Vector3(.039,.146,.016),"recess",.006)
	_piece(q,Vector3(0,d.y*.73,face+.027),Vector3(d.x*.47,.108,.012),"recess",.005)
	_piece(q,Vector3(0,d.y*.73,face+.034),Vector3(d.x*.455,.095,.004),"paper",.004)
	if vented:
		for i in 5:
			_piece(q,Vector3(-d.x*.13,.35+i*.048,face+.026),Vector3(d.x*.43,.021,.018),"recess",.004)
			_piece(q,Vector3(-d.x*.13,.365+i*.048,face+.032),Vector3(d.x*.45,.013,.010),"steel",.003)
	var label:=Label3D.new()
	label.text="SUPPLY ISOLATED" if vented else "JUNCTION • 08"
	label.font_size=38
	label.outline_size=0
	label.modulate=Color("#323635")
	label.pixel_size=.00135 if vented else .00115
	label.position=Vector3(0,d.y*.73,face+.038)
	(q.body as Node3D).add_child(label)

func _conduit(p:Vector2) -> void:
	# Short enclosed duct across the gap between equipment pads.
	var q:=_body("EnclosedLoadCellDuct",p,Vector3(1.24,.17,.34))
	_piece(q,Vector3(0,.061,0),Vector3(1.24,.13,.34),"concrete",.034)
	_piece(q,Vector3(0,.133,0),Vector3(1.21,.073,.271),"steel",.031)
	for x in [-.27,0.,.27]:
		_piece(q,Vector3(x,.169,0),Vector3(.035,.006,.248),"recess",.005)

func _chest(p:Vector2) -> void:
	var q:=_body("SealedCalibrationPartsChest",p,Vector3(2.08,1.14,1.10))
	for x in [-.78,.78]:
		_piece(q,Vector3(x,.059,0),Vector3(.20,.124,1.07),"steel",.022)
	_piece(q,Vector3(0,.57,-.02),Vector3(2.04,.94,.98),"body",.050)
	for x in range(-4,5):
		_piece(q,Vector3(float(x)*.213,.574,.472),Vector3(.045,.836,.054),"paint",.014)
	_piece(q,Vector3(0,1.072,-.012),Vector3(2.08,.136,1.075),"steel",.055)
	for x in [-.65,.65]:
		_piece(q,Vector3(x,.93,.512),Vector3(.074,.218,.064),"recess",.013)
		_piece(q,Vector3(x,.981,.540),Vector3(.085,.09,.016),"steel",.008)
	_piece(q,Vector3(0,.65,.505),Vector3(.31,.125,.013),"warning",.013)

func _block(id:String,p:Vector2,yaw:float) -> void:
	var q:=_body(id,p,Vector3(1.12,.47,.71),yaw)
	_piece(q,Vector3(0,.067,0),Vector3(1.12,.15,.71),"concrete",.117)
	_piece(q,Vector3(0,.269,0),Vector3(1.05,.402,.62),"concrete",.138)
	for x in [-.30,.30]:
		_piece(q,Vector3(x,.471,0),Vector3(.119,.007,.24),"recess",.028)
	_piece(q,Vector3(0,.36,.312),Vector3(.391,.087,.008),"warning",.008)
