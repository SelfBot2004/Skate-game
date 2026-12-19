extends Node3D
## Original Pack20 continuous ride mesh, unchanged geometry. This trial is
## not the final higher/wider H02 hero specification and opens no access.
const KIT := "res://art/bd04/skate_assets/h02_halfpipe/"
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const SITE := Vector2(-289.,199.)
const HALF_LENGTH := 12.465
const HALF_WIDTH := 6.025
const STACK_CLEAR := .009
const MAX_SUBGRADE_SPREAD := .155
const MAX_FLOOR_GRADE := .08
var installed := false
var rejected := ""
var support_probes := 0
var ground_variation_m := INF
var trough_y_m := INF
var faces := 0
var body: StaticBody3D
var coping: Array[Dictionary] = []

func _ready() -> void:
	install.call_deferred()

func install() -> void:
	if installed: return
	var ancestor:=get_parent()
	var terrain:Node
	while ancestor!=null and terrain==null:
		terrain=ancestor.get_node_or_null("R74Terrain")
		ancestor=ancestor.get_parent()
	if terrain==null or terrain.get("generated")!=true:
		rejected="no generated native district"; return
	if not global_basis.is_equal_approx(Basis.IDENTITY) or Vector2(global_position.x,global_position.z).distance_to(SITE)>.001:
		rejected="incorrect fixed H02 trial pose"; return
	if not _plan_witness():
		rejected="H02 reservation changed"; return
	for _i in 3:await get_tree().physics_frame
	var floor:=terrain.get_node_or_null("MacroFormationCollision")
	if floor==null:
		rejected="no native macro floor"; return
	var extrema:=_survey(floor)
	if extrema.x>extrema.y:
		rejected="blocked native floor "+str(support_probes); return
	ground_variation_m=extrema.y-extrema.x
	if ground_variation_m>MAX_SUBGRADE_SPREAD:
		rejected="foundation variance exceeds prototype bound"; return
	trough_y_m=extrema.y+STACK_CLEAR
	var art:=load(KIT+"visual.glb") as PackedScene
	var ride:=load(KIT+"collision.glb") as PackedScene
	if art==null or ride==null:
		rejected="kit missing or not imported"; return
	var source:=ride.instantiate() as Node3D
	add_child(source)
	var pending: Array = []
	for mesh: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var shape:=mesh.mesh.create_trimesh_shape() if mesh.mesh!=null else null
		if shape==null:continue
		pending.append([shape,global_transform.affine_inverse()*mesh.global_transform])
		faces+=shape.get_faces().size()/3
	source.free()
	if pending.size()!=1 or faces!=2772:
		rejected="independent ride mesh counts changed";return
	global_position.y=trough_y_m
	var render:=art.instantiate() as Node3D
	render.name="Pack20OriginalVisual"
	add_child(render)
	body=StaticBody3D.new()
	body.name="H02Pack20Ride"
	body.collision_mask=0
	for row: Array in pending:
		var s:=CollisionShape3D.new()
		s.shape=row[0]
		s.transform=row[1]
		body.add_child(s)
	add_child(body)
	for x:float in [-10.3,10.3]:
		var plate:=StaticBody3D.new()
		plate.name="H02CopingEast" if x>0 else "H02CopingWest"
		plate.position=Vector3(x,5.8,0.)
		plate.collision_layer=16
		plate.collision_mask=0
		plate.add_to_group("grind_rail")
		var shape:=CylinderShape3D.new()
		shape.radius=.075
		shape.height=12.
		var leaf:=CollisionShape3D.new()
		leaf.shape=shape
		leaf.rotation.x=PI*.5
		plate.add_child(leaf)
		add_child(plate)
		coping.append({"start":to_global(Vector3(x,5.875,-5.95)),
			"end":to_global(Vector3(x,5.875,5.95)), "body":plate})
	installed=true

func _plan_witness()->bool:
	var source:=JSON.parse_string(FileAccess.get_file_as_string(PLAN)) as Dictionary
	for rec:Dictionary in source.get("items",[]):
		if rec.id!="H02" or rec.bounds.size()!=4:continue
		var outline: Array=rec.bounds
		var a:=Vector2(float(outline[0]),float(outline[1]))
		var b:=Vector2(float(outline[2]),float(outline[3]))
		var footprint:=Rect2(a,b-a)
		if not footprint.is_equal_approx(Rect2(-309,166,40,66)):return false
		for x:float in [-15.,15.]:
			for z:float in [-8.,8.]:
				if not footprint.has_point(SITE+Vector2(x,z)):return false
		return true
	return false

func _survey(floor:Node)->Vector2:
	var state:=get_world_3d().direct_space_state
	var low:=INF
	var high:=-INF
	for i in 51:
		for j in 25:
			var p:=global_position+Vector3(lerpf(-15,15,float(i)/50.),0,lerpf(-8,8,float(j)/24.))
			var h:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*9.,p-Vector3.UP*4.,1))
			support_probes+=1
			if h.is_empty() or h.collider!=floor or h.normal.y<cos(atan(MAX_FLOOR_GRADE)):
				return Vector2(INF,-INF)
			low=minf(low,h.position.y)
			high=maxf(high,h.position.y)
	return Vector2(low,high)
