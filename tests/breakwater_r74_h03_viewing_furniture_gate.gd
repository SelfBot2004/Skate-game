extends SceneTree
const SCENE := "res://examples/breakwater_r74/BreakwaterR74H03DressedQA.tscn"
var checks:=0
var failures: Array[String]=[]

func _initialize() -> void: run.call_deferred()

func require(ok: bool,label: String) -> void:
	checks+=1
	if not ok: failures.append(label)

func ray(a: Vector3,b: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func run() -> void:
	var stage:=load(SCENE).instantiate() as Node3D
	root.add_child(stage)
	for _i in 10: await physics_frame
	var props:=stage.get_node("H03ViewingFurniture")
	require(props.placed==3,"all three pre-existing kit parts placed")
	require(stage.get_node("R74Terrain").h03_generated,"bowl still installed")
	require(stage.get_node("H03ClosedPerimeter").installed,"perimeter still installed")
	require(stage.get_node("ViewingFurnitureReview").is_current(),"furniture overview camera")
	for label: String in ["Bench","Planter","Bin"]:
		var host:=props.get_node_or_null(label) as StaticBody3D
		if host==null:
			require(false,"missing "+label)
			continue
		require(host.find_children("*","MeshInstance3D",true,false).size()>=3,label+" original mesh groups")
		for s:CollisionShape3D in host.find_children("*","CollisionShape3D",true,false):
			var c:=s.global_position
			var hit:=ray(c+Vector3.UP*1.8,c-Vector3.UP*.22)
			require(not hit.is_empty() and hit.collider==host,label+" actual blocker")
	for z:float in [186.,187.,188.,189.,190.,191.,192.,193.,194.,195.]:
		var fence:=ray(Vector3(-163.,1.14,z),Vector3(-160.,1.14,z))
		require(not fence.is_empty() and fence.collider.is_in_group("h03_closed_perimeter_panel"),"intact east fence "+str(z))
		for x:float in [-160.94,-160.62,-160.31,-158.38,-158.07,-157.72]:
			var at:=Vector3(x,0,z)
			var hit:=ray(at+Vector3.UP*3.,at-Vector3.UP*2.)
			require(not hit.is_empty() and hit.collider.name==&"MacroFormationCollision","unoccupied exterior strip "+str(Vector2(x,z)))
	for pos: Vector2 in [Vector2(-183.,194.),Vector2(-218.,195.),Vector2(-165.,186.)]:
		var at:=Vector3(pos.x,0.,pos.y)
		var hit:=ray(at+Vector3.UP*12.,at-Vector3.UP*8.)
		require(not hit.is_empty() and hit.collider.get_parent().name==&"H03Bowl","unchanged bowl collision "+str(pos))
	print("H03_VIEWING_FURNITURE "+JSON.stringify({"checks":checks,"failures":failures,
		"placements":props.placed,"max_ground_variation_m":props.max_ground_variation_m}))
	quit(0 if failures.is_empty() else 1)
