extends Node3D
## Two surveyed service-road lights; no animated signal, network or emissive
## gameplay effects. A measured approved placement may choose its own mount.
const APPROVED_IDS := ["L-N02-03","L-N02-04"]
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const PLACEMENT_WIDTH_M := .224
const METAL := Color("#6d7776")
const ZINC := Color("#979f9c")
const SEAL := Color("#535450")
const LENS := Color("#c7cecb")
const AMBER := Color("#c39d51")
@export_node_path("Node3D") var road_path := NodePath("../R74Terrain")
var installed := false
var assets: Array[Dictionary] = []

func _ready() -> void:
	call_deferred("_fit_survey")

func _fit_survey() -> void:
	var road := get_node_or_null(road_path)
	if road==null or not road.has_method("n02_pave_extent_at") or not road.get("n02_installed"):
		return
	for i in 3: await get_tree().physics_frame
	var mounts: Array = _registered_mounts(road)
	var pending: Array[Dictionary] = []
	for spec: Dictionary in mounts:
		var id: String = spec.get("id","")
		var at: Vector3 = spec.get("mount",Vector3.INF)
		var aim: Vector3 = spec.get("aim",Vector3.ZERO)
		var margin: float = spec.get("road_reserve_margin_m",0.)
		var height: float = spec.get("height_m",0.)
		if id not in APPROVED_IDS or not at.is_finite() or not aim.is_finite() or absf(aim.y)>.001 or aim.length_squared()<.90:
			return
		if not is_finite(margin) or margin<.27 or not is_finite(height) or height<7. or height>9.:
			return
		if pending.any(func(s): return s.id==id):
			return
		pending.append({"id":id,"mount":at,"aim":aim.normalized(),"height_m":height,"road_reserve_margin_m":margin})
	if pending.size()!=APPROVED_IDS.size():
		return
	for spec in pending:
		_install(spec)
	installed = true

func _registered_mounts(road: Node3D) -> Array:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not raw is Dictionary:
		return []
	var out: Array = []
	for row: Dictionary in raw.get("items",[]):
		if row.get("id","") not in APPROVED_IDS or row.get("road","")!="N02":
			continue
		var s := float(row.get("chainage",-1.))
		var xz := Vector2(float(row.point[0]),float(row.point[1]))
		var reference: Vector3 = road.n02_center_at(s)
		var n: Vector2 = road.n02_right_at(s)
		var offset: float = (xz-Vector2(reference.x,reference.z)).dot(n)
		var longitudinal_m: float = absf((xz-Vector2(reference.x,reference.z)).dot(Vector2(n.y,-n.x)))
		var side := signf(offset)
		var allowance: float = absf(offset)-road.n02_pave_extent_at(s,side)-PLACEMENT_WIDTH_M
		if longitudinal_m>1.0 or s<road.n02_start_s or s>road.n02_end_s:
			return []
		var cast := PhysicsRayQueryParameters3D.create(Vector3(xz.x,3,xz.y),Vector3(xz.x,-1,xz.y),1)
		var ground := get_world_3d().direct_space_state.intersect_ray(cast)
		if ground.is_empty() or not ground.collider is StaticBody3D:
			return []
		var spot := String(ground.collider.name)
		var holder := String(ground.collider.get_parent().name)
		if spot!="MacroFormationCollision" and "Feather" not in spot and "Feather" not in holder:
			return []
		var across := Vector3(-side*n.x,0,-side*n.y)
		out.append({"id":row.id,"mount":ground.position-Vector3.UP*.008,
			"aim":across,"height_m":7.65 if side>0 else 8.15,"road_reserve_margin_m":allowance})
	return out

func _install(spec: Dictionary) -> void:
	var at: Vector3 = spec.mount
	var aim: Vector3 = spec.aim
	var h: float = spec.height_m
	var part := StaticBody3D.new()
	part.name = spec.id.replace("-","_")
	part.collision_mask = 0
	part.position = to_local(at)
	part.rotation.y = atan2(-aim.z,aim.x)
	add_child(part)
	var shape := CollisionShape3D.new()
	# Solid pole plus close base hardware, restrained collision around the
	# surveyed furniture point. Long bracket is high off the active envelope.
	var stiffener := CylinderShape3D.new()
	stiffener.radius = PLACEMENT_WIDTH_M
	stiffener.height = h
	shape.shape = stiffener
	shape.position.y = h*.5
	part.add_child(shape)

	var kits := {}
	for c: Color in [METAL,ZINC,SEAL,LENS,AMBER]:
		var lane := SurfaceTool.new()
		lane.begin(Mesh.PRIMITIVE_TRIANGLES)
		kits[c]=lane
	_cyl(kits[SEAL],Vector3(0,.045,0),.218,.202,.092)
	_cyl(kits[ZINC],Vector3(0,.122,0),.169,.177,.073)
	_cyl(kits[METAL],Vector3(0,h*.5+.03,0),.067,.121,h-.05)
	_cyl(kits[ZINC],Vector3(0,h-.021,0),.083,.079,.105)
	_box(kits[ZINC],Vector3(.118,1.01,0),Vector3(.022,.293,.129))
	_box(kits[SEAL],Vector3(.131,.973,.039),Vector3(.019,.027,.022))
	_box(kits[AMBER],Vector3(.124,1.32,0),Vector3(.021,.083,.094))
	for i in 4:
		var theta := TAU*(float(i)+.125)/4.
		_cyl(kits[ZINC],Vector3(cos(theta)*.154,.159,sin(theta)*.154),.017,.018,.034)
	var path := PackedVector3Array([Vector3(.01,h-.16,0),Vector3(.20,h+.022,0),Vector3(.48,h+.087,0),
		Vector3(.77,h+.102,0),Vector3(1.05,h+.102,0)])
	for i in range(1,path.size()):
		var a := path[i-1]
		var b := path[i]
		_arm(kits[METAL],a,b,.043)
	_cyl(kits[ZINC],Vector3(.95,h+.101,0),.044,.045,.035,Basis(Vector3.BACK,PI*.5))
	_box(kits[SEAL],Vector3(1.26,h+.098,0),Vector3(.61,.102,.275))
	_box(kits[ZINC],Vector3(1.26,h+.148,0),Vector3(.537,.04,.237))
	_box(kits[LENS],Vector3(1.305,h+.04,0),Vector3(.400,.025,.201))
	for i in 3:
		_box(kits[SEAL],Vector3(1.15+float(i)*.11,h+.024,0),Vector3(.012,.012,.206))
	for key: Color in kits:
		var m := StandardMaterial3D.new()
		m.albedo_color = key
		m.metallic = .60 if key in [METAL,ZINC] else .14
		m.roughness = .48 if key==LENS else .81
		var draw := MeshInstance3D.new()
		var tool: SurfaceTool = kits[key]
		tool.set_material(m)
		draw.mesh = tool.commit()
		part.add_child(draw)
	assets.append(spec)

func _cyl(st: SurfaceTool,at: Vector3,top: float,bottom: float,h: float,basis:=Basis.IDENTITY) -> void:
	var item := CylinderMesh.new()
	item.radial_segments = 20
	item.rings=0
	item.height = h
	item.top_radius = top
	item.bottom_radius = bottom
	st.append_from(item,0,Transform3D(basis,at))

func _arm(st: SurfaceTool,a: Vector3,b: Vector3,r: float) -> void:
	var direction := (b-a).normalized()
	var basis := Basis(Quaternion(Vector3.UP,direction))
	_cyl(st,a.lerp(b,.5),r,r,a.distance_to(b)+.025,basis)

func _box(st: SurfaceTool,at: Vector3,size: Vector3) -> void:
	var item := BoxMesh.new()
	item.size=size
	st.append_from(item,0,Transform3D(Basis.IDENTITY,at))
