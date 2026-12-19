extends SceneTree
const MAP := preload("res://examples/breakwater_r74/w6_b08_pavement/W6B08PavementQA.tscn")
var failures: Array[String]=[]
var checks:=0

func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label)
func shoot(space:PhysicsDirectSpaceState3D,p:Vector2,y:float)->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+2.,p.y),Vector3(p.x,y-1.,p.y),1))

func run()->void:
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for i:int in 10:await physics_frame
	var walk:=scene.get_node("W6B08Pavement")
	var road:=scene.get_node("R74Terrain")
	var holds:=scene.get_node("RoadBatchHolds")
	ck(walk.installed,"Expected exact stock substrate and fully installed pavement")
	ck(holds.closed_ready and holds.installed.size()==80,"Existing 40 closed road ribbons keep 80 original caps")
	ck(road.batch_rejected.is_empty() and is_equal_approx(float(road.stats.get("batch_length_m",0.)),666.),"Retained N08 continuous and prior road fixtures")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"One original macro terrain body")
	if not walk.installed:
		print("W6_B08_PAVEMENT_GATE ",JSON.stringify({"checks":checks,"failures":failures}))
		quit(1)
		return
	var space:=scene.get_world_3d().direct_space_state
	var max_floor_delta:=0.
	var crossfall:=0.
	for i:int in 204:
		var z:=-140.0+(float(i)+.31)*.125
		var right:float=0.
		var left:float=0.
		for u:float in [-1.08,-.91,-.57,-.22,.22,.57,.91,1.08]:
			var p:Vector2=walk.point_at(z,u)
			var expected:float=walk.top_y(z,u)
			var hit:=shoot(space,p,expected)
			var matches:bool=not hit.is_empty() and hit.collider==walk.pavement_body
			ck(matches,"Solid exact deck or kerb "+str(Vector2(z,u)))
			if matches:
				var delta:=absf(hit.position.y-expected)
				max_floor_delta=maxf(max_floor_delta,delta)
				ck(delta<.005,"Deck/camber height "+str(Vector2(z,u)))
				if u==-.91:left=hit.position.y
				if u==.91:right=hit.position.y
		crossfall=maxf(crossfall,absf(right-left)/1.82)
		for u:float in [-1.30,1.30]:
			var p:Vector2=walk.point_at(z,u)
			var y:float=road.macro_y(p)
			var hit:=shoot(space,p,y)
			ck(not hit.is_empty() and hit.collider.name=="MacroFormationCollision"
				and absf(hit.position.y-y)<.006,"Unchanged ground outside kerbs "+str(Vector2(z,u)))
	var exact_walls:=0
	for z:float in [-139.75,-138.11,-134.23,-130.35,-126.47,-122.59,-118.70,-114.75]:
		for side:float in [-1.,1.]:
			var outside:Vector2=walk.point_at(z,1.32*side)
			var centre:Vector2=walk.point_at(z,.94*side)
			var y:float=walk.top_y(z,side)-.055
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(outside.x,y,outside.y),Vector3(centre.x,y,centre.y),1))
			var ok:bool=not hit.is_empty() and hit.collider==walk.pavement_body
			exact_walls+=int(ok)
			ck(ok,"No clip through physical kerb face "+str(Vector2(z,side)))
	for s:float in [90.,99.7,103.2,152.2]:
		var p:Vector3=road.batch_center_at("N08WestShiftApproach",s)
		var hit:=shoot(space,Vector2(p.x,p.z),p.y)
		# The ordinary 94m point can be directly below the existing barrier.
		var valid:bool=not hit.is_empty() and (hit.collider.get_parent().name=="N08WestShiftApproachCarriageway" or hit.collider.is_in_group("road_batch_terminal_guard"))
		ck(valid,"Road and existing terminal retain their own native collision "+str(s))
	var held:=shoot(space,Vector2(-151,230.),road.macro_y(Vector2(-151,230.)))
	ck(not held.is_empty() and held.collider!=walk.pavement_body,"PC49 crossing has no new footway overlay")
	print("W6_B08_PAVEMENT_GATE ",JSON.stringify({"checks":checks,"failures":failures,
		"walk_m":walk.built_length_m,"walk_width_m":2.,"kerb_each_m":.16,"measured_worst_crossfall_percent":crossfall*100.,
		"maximum_grade_percent":100.*float(walk.get_meta("maximum_longitudinal_grade")),
		"deck_kerb_rays":1632,"preserved_exterior_macro_rays":408,"exact_kerb_side_hits":exact_walls,
		"max_floor_delta_mm":max_floor_delta*1000.}))
	quit(int(not failures.is_empty()))
