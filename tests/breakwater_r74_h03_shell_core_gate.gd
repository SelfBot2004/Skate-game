extends SceneTree
const Stage := preload("res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn")
var n := 0
var errors: Array = []
var max_depth_error := 0.
var max_edge_step := 0.
var min_y := INF
var state: PhysicsDirectSpaceState3D

func _initialize() -> void:
	run.call_deferred()

func ck(v:bool,issue:Variant) -> void:
	n+=1
	if not v and errors.size()<25: errors.append(issue)

func ray(p:Vector2,except: Array[RID] = []) -> Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,4.,p.y),Vector3(p.x,-8.,p.y),1,except))

func run() -> void:
	var scene := Stage.instantiate() as Node3D
	root.add_child(scene)
	await physics_frame
	await physics_frame
	state = root.world_3d.direct_space_state
	var terrain := scene.get_node("R74Terrain")
	var bowl := terrain.get_node_or_null("H03Bowl/Collision") as StaticBody3D
	ck(terrain.h03_generated and bowl!=null,"native bowl complete")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single native macro owner")
	if bowl==null:
		print(errors)
		quit(1)
		return
	for i in range(80):
		for j in range(70):
			var p := Vector2(-225.58+float(i)*.8,166.39+float(j)*.8)
			var h := ray(p)
			var ok: bool = not h.is_empty() and h.collider==bowl
			ck(ok,["native unique shell",p])
			if not ok: continue
			var err := absf(h.position.y-terrain.h03_surface_y(p))
			max_depth_error=maxf(max_depth_error,err)
			min_y=minf(min_y,h.position.y)
			ck(ray(p,[bowl.get_rid()]).is_empty() and err<.024 and h.normal.y>.42,
				["no second floor, actual smooth profile",p,err,h.normal.y])
	for i in 96:
		for edge in range(4):
			var horizontal := edge==0 or edge==2
			var t := (float(i)+.382)/96.
			var p := Vector2(lerpf(-226,-162,t),166. if edge==0 else 222.) if horizontal else Vector2(-226. if edge==1 else -162.,lerpf(166,222,t))
			var norm := Vector2.DOWN if edge==0 else Vector2.UP if edge==2 else Vector2.RIGHT if edge==1 else Vector2.LEFT
			var a := ray(p+norm*.002)
			var b := ray(p-norm*.002)
			if b.is_empty() or a.is_empty():
				ck(false,["outside/inside edge has no ground",p,edge])
				continue
			var dr := absf(a.position.y-b.position.y)
			max_edge_step=maxf(max_edge_step,dr)
			ck(a.collider==bowl and b.collider!=bowl and dr<.002,
				["touching floor seam; no coplanar collision",p,dr,a.collider.name,b.collider.name])
	for x in [-215.27,-208.13,-201.92,-195.08]:
		for z in [188.52,191.73,195.16,199.47]:
			var h := ray(Vector2(x,z))
			ck(not h.is_empty() and absf(h.position.y+1.291)<.0001,["2m flat shelf",x,z,h])
	var deep := ray(Vector2(-183,194))
	ck(not deep.is_empty() and deep.collider==bowl and absf(deep.position.y+5.291)<.0001,"6m pinned depth")
	var dry: Rect2 = terrain.cuts.H03D
	ck(ray(dry.get_center()).is_empty(),"H03D not touched by shell")
	print(JSON.stringify({"checks":n,"errors":errors,"max_profile_error_m":max_depth_error,
		"max_edge_step_m":max_edge_step,"measured_r5_low_y":deep.position.y if not deep.is_empty() else null,
		"observed_grid_min_y":min_y,"stats":terrain.stats}))
	quit(0 if errors.is_empty() else 1)
