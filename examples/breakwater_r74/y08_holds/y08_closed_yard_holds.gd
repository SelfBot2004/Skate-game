extends Node3D
## Closed visual and collision furniture inside the actual Y08 land reserve.
## This is not a route-opening device, operational barrier controller or
## a vehicle fleet. No pavement, physics setting, or unrelated gate is modified.
@export_node_path("Node3D") var terrain_path := NodePath("../R74Terrain")
const YARD := Rect2(-181.,153.,23.,11.)
const WEST := -180.86
const EAST := -158.14
const NORTH := 153.14
const SOUTH := 163.86
const CENTER_Z := 158.6
const HEIGHT := 1.27
const DEPTH := .10
const WELD := .04
const LANE_WIDTH := 3.40
const VEHICLE_LENGTH := 9.80
const VEHICLE_WIDTH := 2.55
const START_X := -175.50
const STOP_X := -163.50
const FINISH := Color("#a1afad")
const DARK := Color("#555d5b")
const AMBER := Color("#bd9137")
var ready_held := false
var installed: Dictionary = {}
var _batches: Dictionary = {}

func _ready() -> void:
	var t := get_node_or_null(terrain_path)
	if t == null or not t.has_method("weigh_ground_y") or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		push_error("Y08 hold needs an exact weigh-frontage grade provider")
		return
	# Four physical runs and full welded corners. The eastern closure is
	# a terminal fence; the western side has a locked staff/vehicle hold.
	# Nothing here implies entry from any surrounding proposed street.
	var spans := [
		["Y08WestStaffVehicleDivider",Vector2(WEST,NORTH),Vector2(WEST,SOUTH),"STAFF SIDE · VEHICLES HELD"],
		["Y08NorthClosedBoundary",Vector2(WEST,NORTH),Vector2(EAST,NORTH),"NO ACCESS FROM N02"],
		["Y08EastTerminal",Vector2(EAST,NORTH),Vector2(EAST,SOUTH),"WEIGHING LANE CLOSED"],
		["Y08SouthServiceBoundary",Vector2(WEST,SOUTH),Vector2(EAST,SOUTH),"SERVICE AREA · NO ENTRY"],
	]
	var specs: Array[Dictionary] = []
	for row:Array in spans:
		var id:String=row[0]
		var a:Vector2=row[1]
		var b:Vector2=row[2]
		var c := (a+b)*.5
		var axis := (b-a).normalized()
		var half := a.distance_to(b)*.5+WELD
		var normal := Vector2(-axis.y,axis.x)
		var bottom := INF
		for where in [a,c,b]:
			for lateral:float in [-DEPTH*.5,0.,DEPTH*.5]:
				var p:Vector2=where+normal*lateral
				if not YARD.has_point(p):
					return
				var yy:float=t.weigh_ground_y(p.x,p.y)
				if not is_finite(yy):
					return
				bottom=minf(bottom,yy)
		specs.append({"id":id,"a":a,"b":b,"centre":c,"length":half*2.,"axis":axis,"bottom":bottom-.14,"label":row[3]})
	for s:Dictionary in specs:
		_install(s)
	var first := Marker3D.new()
	first.name="RigidDemonstrationQueueStart"
	first.position=Vector3(START_X,t.weigh_ground_y(START_X,CENTER_Z),CENTER_Z)
	add_child(first)
	var scale := Marker3D.new()
	scale.name="UnpoweredScalePause"
	scale.position=Vector3(-169.5,t.weigh_ground_y(-169.5,CENTER_Z),CENTER_Z)
	add_child(scale)
	var cap := Marker3D.new()
	cap.name="RigidDemonstrationQueueHold"
	cap.position=Vector3(STOP_X,t.weigh_ground_y(STOP_X,CENTER_Z),CENTER_Z)
	add_child(cap)
	ready_held=true

func _mat(c:Color,m:float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color=c
	mat.metallic=m
	mat.roughness=.7
	return mat

func _box(p:Vector3,sz:Vector3,mat:Material) -> void:
	if not _batches.has(mat):
		var batch:=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(mat)
		_batches[mat]=batch
	var b := BoxMesh.new()
	b.size=sz
	var batch:SurfaceTool=_batches[mat]
	batch.append_from(b,0,Transform3D(Basis.IDENTITY,p))

func _install(s:Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name=s.id
	var c:Vector2=s.centre
	body.position=Vector3(c.x,s.bottom,c.y)
	body.rotation.y=-atan2(s.axis.y,s.axis.x)
	body.collision_mask=0
	body.add_to_group(&"y08_held_yard_boundary")
	add_child(body)
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(s.length,HEIGHT,DEPTH)
	col.position.y=HEIGHT*.5
	col.shape=shape
	body.add_child(col)
	var rail:=_mat(FINISH,.5)
	var dark:=_mat(DARK,.35)
	var amber:=_mat(AMBER,.05)
	_batches.clear()
	var spans:=ceili(float(s.length)/1.95)
	for i:int in spans+1:
		var p:=lerpf(-float(s.length)*.5+.037,float(s.length)*.5-.037,float(i)/spans)
		_box(Vector3(p,.694,0),Vector3(.071,1.14,.071),dark)
		_box(Vector3(p,.163,0),Vector3(.096,.077,.096),rail)
	for y:float in [.24,.645,1.20]:
		_box(Vector3(0,y,0),Vector3(s.length,.043,.081),rail)
	var pickets:=ceili(float(s.length)/.18)
	for i:int in pickets:
		var p:=lerpf(-float(s.length)*.5,float(s.length)*.5,(float(i)+.5)/pickets)
		_box(Vector3(p,.724,0),Vector3(.011,.92,.016),dark)
	_box(Vector3(0,.945,0),Vector3(2.02,.242,.095),dark)
	_box(Vector3(0,.791,0),Vector3(2.02,.06,.095),amber)
	for m:Material in _batches:
		var instance:=MeshInstance3D.new()
		instance.mesh=_batches[m].commit()
		body.add_child(instance)
	_batches.clear()
	for face:float in [-1.,1.]:
		var caption:=Label3D.new()
		caption.text=s.label
		caption.pixel_size=.0027
		caption.font_size=28
		caption.outline_size=0
		caption.modulate=Color("#f4e1b9")
		caption.double_sided=false
		caption.position=Vector3(0,.931,face*.053)
		caption.rotation.y=PI if face<0. else 0.
		body.add_child(caption)
	s["body"]=body
	installed[s.id]=s
