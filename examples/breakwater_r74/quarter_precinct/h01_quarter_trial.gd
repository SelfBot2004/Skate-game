extends Node3D
## Original Pack20 continuous ride mesh, unchanged geometry. This trial is
## not the final higher/wider H01 hero specification and opens no access.
const KIT := "res://art/bd04/skate_assets/h01_quarter/"
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const SITE := Vector2(-251.,203.)
const STACK_CLEAR := .009
const MAX_SUBGRADE_SPREAD := .155
const MAX_FLOOR_GRADE := .08
var installed := false
var rejected := ""
var support_probes := 0
var ground_variation_m := INF
var trough_y_m := INF
var faces := 0
var apron_faces := 0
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
	if not global_basis.is_equal_approx(Basis(Vector3.UP,-PI*.5)) or Vector2(global_position.x,global_position.z).distance_to(SITE)>.001:
		rejected="incorrect fixed H01 trial pose"; return
	if not _plan_witness():
		rejected="H01 reservation changed"; return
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
	var render:=_instantiate_kit("visual.glb")
	var source:=_instantiate_kit("collision.glb")
	if render==null or source==null:
		if render!=null:render.free()
		if source!=null:source.free()
		rejected="kit missing or not imported"; return
	add_child(source)
	var pending: Array = []
	for mesh: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var shape:=mesh.mesh.create_trimesh_shape() if mesh.mesh!=null else null
		if shape==null:continue
		pending.append([shape,global_transform.affine_inverse()*mesh.global_transform])
		faces+=shape.get_faces().size()/3
	source.free()
	if pending.size()!=1 or faces!=1800:
		render.free()
		rejected="independent ride mesh counts changed";return
	global_position.y=trough_y_m
	render.name="Pack20OriginalVisual"
	add_child(render)
	body=StaticBody3D.new()
	body.name="H01Pack20Ride"
	body.collision_mask=0
	for row: Array in pending:
		var s:=CollisionShape3D.new()
		s.shape=row[0]
		s.transform=row[1]
		body.add_child(s)
	add_child(body)
	_add_apron()
	for x:float in [7.5]:
		var plate:=StaticBody3D.new()
		plate.name="H01Coping"
		plate.position=Vector3(x,7.5,0.)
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
		coping.append({"start":to_global(Vector3(x,7.575,-5.95)),
			"end":to_global(Vector3(x,7.575,5.95)), "body":plate})
	installed=true

func _instantiate_kit(file:String)->Node3D:
	var path:=KIT+file
	if ResourceLoader.exists(path,"PackedScene"):
		var packed:=load(path) as PackedScene
		if packed!=null:return packed.instantiate() as Node3D
	# Source-only review projects may open before editor import completes.
	# Self-contained Pack20 GLBs can also be loaded without sidecars.
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_file(path,state)!=OK:return null
	return doc.generate_scene(state) as Node3D

func _plan_witness()->bool:
	var source:=JSON.parse_string(FileAccess.get_file_as_string(PLAN)) as Dictionary
	for rec:Dictionary in source.get("items",[]):
		if rec.id!="H01" or rec.bounds.size()!=4:continue
		var outline: Array=rec.bounds
		var a:=Vector2(float(outline[0]),float(outline[1]))
		var b:=Vector2(float(outline[2]),float(outline[3]))
		var footprint:=Rect2(a,b-a)
		if not footprint.is_equal_approx(Rect2(-263,169,24,57)):return false
		for x:float in [-7.,7.]:
			for z:float in [-24.,12.]:
				if not footprint.has_point(SITE+Vector2(x,z)):return false
		return true
	return false

func _add_apron()->void:
	# Ride toe is at x=-3, y=0. Native grade defines the far entry
	# edge; all strips share identical positions at the authored toe.
	var state:=get_world_3d().direct_space_state
	var vertices:=PackedVector3Array()
	var apron:=SurfaceTool.new()
	apron.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 20:
		var zs:=Vector2(lerpf(-6.,6.,float(j)/20.),lerpf(-6.,6.,float(j+1)/20.))
		var row:Array[Vector3]=[]
		for z:float in [zs.x,zs.y]:
			var point:=to_global(Vector3(-22,0,z))
			var h:=state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*2.,point-Vector3.UP*2.,1))
			assert(not h.is_empty())
			row.append(to_local(h.position)+Vector3.UP*.001)
		var c:=Vector3(-3,0,zs.x)
		var d:=Vector3(-3,0,zs.y)
		for v:Vector3 in [row[0],c,row[1],row[1],c,d]:
			vertices.append(v)
			apron.add_vertex(v)
		apron_faces+=2
	var mesh:=MeshInstance3D.new()
	mesh.name="AuthoredNativeEntryApron"
	apron.generate_normals()
	mesh.mesh=apron.commit()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(.305,.298,.265)
	mat.roughness=.95
	mesh.material_override=mat
	add_child(mesh)
	var surface:=ConcavePolygonShape3D.new()
	surface.set_faces(vertices)
	var col:=CollisionShape3D.new()
	col.name="NativeEntryApron"
	col.shape=surface
	body.add_child(col)

func _survey(floor:Node)->Vector2:
	var state:=get_world_3d().direct_space_state
	var low:=INF
	var high:=-INF
	for i in 51:
		for j in 25:
			var p:=to_global(Vector3(lerpf(-24,12,float(i)/50.),0,lerpf(-7,7,float(j)/24.)))
			var h:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*9.,p-Vector3.UP*4.,1))
			support_probes+=1
			if h.is_empty() or h.collider!=floor or h.normal.y<cos(atan(MAX_FLOOR_GRADE)):
				return Vector2(INF,-INF)
			low=minf(low,h.position.y)
			high=maxf(high,h.position.y)
	return Vector2(low,high)
