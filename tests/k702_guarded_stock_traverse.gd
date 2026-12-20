extends SceneTree
## Isolated mounted test. No scene assets or default collision state are written.
const K7 := {
	"host":"res://examples/breakwater_r74/survey_capped_walk/K702InteriorJoinClosedQA.tscn",
	"left":"K702SurveyClosedQALeaf2","right":"K702SurveyClosedQALeaf3","gap":"K702PanelProtectedGap",
	"line":342.,"start":-245.75,"finish":-199.25,"outer_left":-246.75,"outer_right":-198.25,
	"guard_width":3.82,"guard_witness":1.30,"lateral_limit":1.40,"held_length":52.50,
	"axis":Vector3.RIGHT,"cross_axis":Vector3.BACK,"prefix":"K702",
}
const B01 := {
	"host":"res://examples/breakwater_r74/w6_b01_walk/W6B01GatehouseTeeClosedQA.tscn",
	"left":"W6B01North","right":"W6B01South","gap":"W6B01PanelProtectedGap",
	"line":-327.,"start":-66.75,"finish":-53.50,"outer_left":-67.75,"outer_right":-52.50,
	"guard_width":2.32,"guard_witness":.72,"lateral_limit":.60,"held_length":19.25,
	"axis":Vector3.BACK,"cross_axis":Vector3.RIGHT,"prefix":"W6_B01",
	"door":"R71Architecture/B01/west/ClosedPreviewDoor",
}
var fixture: Dictionary
var along: Vector3
var across: Vector3
var line: float
var world: PhysicsDirectSpaceState3D
var door_probe: PhysicsRayQueryParameters3D
var initial_door: Dictionary
var failures: Array = []
var checks := 0
var alternate_hits := 0
var original_hits := 0
var trials: Array = []
var released := false
var restored := false
var alternates_removed := false

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: Variant) -> bool:
	checks+=1
	if not ok: failures.append(label)
	return ok

func tick(n: int) -> void:
	for i in n: await physics_frame

func state(cap: StaticBody3D) -> Array:
	var s := cap.get_child(0) as CollisionShape3D
	return [cap.get_instance_id(),cap.global_transform,cap.collision_layer,cap.collision_mask,s.transform,s.disabled,(s.shape as BoxShape3D).size]

func sweep(probe: CharacterBody3D, cap: StaticBody3D, side: float, u: float) -> bool:
	var s := cap.get_child(0) as CollisionShape3D
	var p := s.global_position+Vector3.UP*.30+across*u
	var direction := along*side
	probe.global_position=p-direction*.72
	var hit := probe.move_and_collide(direction*1.12,true,.001,true)
	return hit!=null and hit.get_collider()==cap

func stop(map: Node3D, walk: Node3D, x: float, label: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name=label
	b.collision_mask=0
	b.collision_layer=1
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=along*.12+across*float(fixture.guard_width)+Vector3.UP*1.14
	s.shape=box
	b.add_child(s)
	var station: float=walk.station_for_point(along*x+across*line)
	b.position=along*x+across*line+Vector3.UP*(walk.top_y(station,0.)+.52)
	map.add_child(b)
	return b

func first_stops(probe: CharacterBody3D, caps: Array[StaticBody3D], label: String, alternate: bool) -> bool:
	var passed := true
	for i in caps.size():
		for u: float in [-float(fixture.guard_witness),0.,float(fixture.guard_witness)]:
			for side: float in [-1.,1.]:
				var ok := sweep(probe,caps[i],side,u)
				if ok:
					if alternate: alternate_hits+=1
					else: original_hits+=1
				passed=ck(ok,[label,i,side,u]) and passed
	return passed

func run() -> void:
	var argv := OS.get_cmdline_user_args()
	if not argv.is_empty() and argv!=PackedStringArray(["w6-b01"]):
		push_error("Expected no arguments (K7) or w6-b01")
		quit(2)
		return
	fixture=K7 if argv.is_empty() else B01
	along=fixture.axis
	across=fixture.cross_axis
	line=fixture.line
	print(str(fixture.prefix)+"_GUARD_PHASE mount")
	var map := (load(fixture.host) as PackedScene).instantiate() as Node3D
	root.add_child(map)
	await tick(40)
	var left := map.get_node(fixture.left) as Node3D
	var right := map.get_node(fixture.right) as Node3D
	var gap := map.get_node(fixture.gap) as Node3D
	var old := map.get_node("RoadBatchHolds")
	if not ck(left.installed and right.installed and gap.installed and gap.exact_pins==18 and gap.caps.is_empty() and left.caps.size()==2 and right.caps.size()==2,"original joined floor") or not ck(old.closed_ready and old.installed.size()==80,"80 original road closures"):
		finish()
		return
	world=map.get_world_3d().direct_space_state
	if fixture.has("door"):
		var door := map.get_node(fixture.door) as StaticBody3D
		var n: Vector3=door.get_parent().global_basis.z
		door_probe=PhysicsRayQueryParameters3D.create(door.global_position+n*.6,door.global_position-n*.15,1)
		initial_door=world.intersect_ray(door_probe)
		if not ck(initial_door.get("collider")==door,"original B01 door first hit"):
			finish()
			return
	var roads: Dictionary = {}
	for id in old.installed: roads[id]=old.installed[id].footprint.duplicate()
	var inner: Array[StaticBody3D] = [left.caps[1],right.caps[0]]
	var outer: Array[StaticBody3D] = [left.caps[0],right.caps[1]]
	var originals: Array[StaticBody3D] = [outer[0],inner[0],inner[1],outer[1]]
	var snapshots: Array = []
	for cap in originals: snapshots.append(state(cap))
	var probe := CharacterBody3D.new()
	probe.collision_layer=0
	probe.collision_mask=1
	var cs := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius=.22
	capsule.height=1.5
	cs.shape=capsule
	probe.add_child(cs)
	map.add_child(probe)
	var alt: Array[StaticBody3D] = [stop(map,left,fixture.outer_left,"TestOuterLowerChainage"),stop(map,right,fixture.outer_right,"TestOuterUpperChainage")]
	await tick(2)
	var initial := first_stops(probe,originals,"original stops before",false)
	var alternate := first_stops(probe,alt,"alternate stops before",true)
	if initial and alternate:
		for cap in inner: cap.collision_layer=0
		released=true
		await tick(2)
		if door_probe!=null: ck(world.intersect_ray(door_probe)==initial_door,"B01 door exact during trial")
		var maintained := first_stops(probe,outer,"original outside stops still active",false)
		maintained=first_stops(probe,alt,"alternate stops after isolated inner disable",true) and maintained
		for cap in inner:
			for direction: float in [-1.,1.]:
				ck(not sweep(probe,cap,direction,0.),["inner temporarily disabled",cap.name,direction])
		if maintained and failures.is_empty():
			var decks: Array[Node3D] = [left.pavement_body,gap.pavement_body,right.pavement_body]
			for direction: float in [1.,-1.]:
				await traverse(map,left if direction>0. else right,decks,direction)
	for i in inner.size(): inner[i].collision_layer=int(snapshots[i+1][2])
	await tick(2)
	var exact := true
	for i in originals.size(): exact=ck(state(originals[i])==snapshots[i],["exact original panel restored",i]) and exact
	restored=first_stops(probe,originals,"original physical stops restored",false) and exact
	if restored:
		for cap in alt: cap.queue_free()
		await tick(2)
		alternates_removed=not is_instance_valid(alt[0]) and not is_instance_valid(alt[1])
	if door_probe!=null: ck(world.intersect_ray(door_probe)==initial_door,"B01 door exact after trial")
	ck(restored and alternates_removed,"restore originals before removing alternate stops")
	ck(old.closed_ready and old.installed.size()==80,"all road stops still installed")
	for id in roads: ck(old.installed.has(id) and old.installed[id].footprint==roads[id],["original road stop",id])
	ck(released and trials.size()==2,"both directions executed")
	finish()

func traverse(map: Node3D, start_deck: Node3D, decks: Array[Node3D], direction: float) -> void:
	var from_x: float = fixture.start if direction>0. else fixture.finish
	var goal: float = fixture.finish if direction>0. else fixture.start
	var spawn_s: float=start_deck.station_for_point(along*from_x+across*line)
	var rider := SkateRider.new()
	rider.heading=along*direction
	map.add_child(rider)
	rider.global_position=along*from_x+across*line+Vector3.UP*(start_deck.top_y(spawn_s,0.)+.325)
	await tick(24)
	var lost := 0
	var off_deck := 0
	var ran := 0
	var lateral := 0.
	var peak := 0.
	var reached := false
	var worst_position_error := 0.
	var owners: Array[String] = []
	var ordered: Array[Node3D] = []
	var loss_samples: Array = []
	var skip: Array[RID] = [rider.get_rid()]
	ck(rider.is_on_floor(),"stock rider initially settled on the approach")
	for n in 2400:
		var p := rider.global_position
		if (goal-p.dot(along))*direction<=.20:
			reached=true
			break
		var want := (along*direction+across*(line-p.dot(across))*.45).normalized()
		rider.steer=clampf(rider.heading.signed_angle_to(want,Vector3.UP)*2.,-1.,1.)
		var speed := rider.velocity.slide(Vector3.UP).length()
		peak=maxf(peak,speed)
		rider.throttle=clampf((1.70-speed)*1.6,-.6,.8)
		await physics_frame
		ran=n+1
		p=rider.global_position
		lateral=maxf(lateral,absf(p.dot(across)-line))
		var h := world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.25,p-Vector3.UP*.85,1,skip))
		var supported: bool = not h.is_empty() and h.collider in decks
		if not supported: off_deck+=1
		elif ordered.is_empty() or ordered[-1]!=h.collider:
			ordered.append(h.collider)
			owners.append(str(h.collider.name))
		if not rider.is_on_floor():
			lost+=1
			if loss_samples.size()<12: loss_samples.append([n,p.x,p.y,p.z,supported,str(h.get("collider")) if not supported else str(h.collider.name)])
		var overshoot := maxf(float(fixture.outer_left)+.17-p.dot(along),p.dot(along)-(float(fixture.outer_right)-.16))
		worst_position_error=maxf(worst_position_error,overshoot)
		if overshoot>0.: break
	var expected: Array[Node3D] = decks.duplicate()
	if direction<0.: expected.reverse()
	var error := absf(goal-rider.global_position.dot(along))
	var ok := reached and error<=.20 and lost==0 and off_deck==0 and ordered==expected and lateral<float(fixture.lateral_limit) and worst_position_error==0.
	ck(ok,["stock two seams without contact loss",direction,lost,off_deck,error,owners])
	trials.append({"direction":direction,"ticks":ran,"actual_travel_m":absf(rider.global_position.dot(along)-from_x),"finish_error_m":error,"floor_loss_ticks":lost,"off_deck_ticks":off_deck,"ordered_deck_owners":owners,"peak_speed_mps":peak,"max_lateral_error_m":lateral,"loss_samples":loss_samples})
	rider.queue_free()
	await tick(2)

func finish() -> void:
	print(str(fixture.prefix)+"_GUARDED_STOCK ",JSON.stringify({"checks":checks,"errors":failures,"native_held_floor_m":fixture.held_length,"nominal_window_m":float(fixture.finish)-float(fixture.start),"alternate_sweep_hits":alternate_hits,"original_sweep_hits":original_hits,"process_only_inner_released":released,"all_originals_restored":restored,"alternates_removed_after_restoration":alternates_removed,"stock_trials":trials,"scope":"isolated opt-in process only; no active route or released APK"}))
	quit(int(not failures.is_empty()))
