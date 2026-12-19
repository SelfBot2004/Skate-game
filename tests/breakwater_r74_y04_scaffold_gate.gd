extends SceneTree

const Staging := preload("res://examples/breakwater_r74/y04_scaffold/Y04ScaffoldStaging.tscn")
const DEFAULT := "res://examples/breakwater_r74/BreakwaterR74BendQA.tscn"
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, reason: String) -> void:
	checks += 1
	if not value: failures.append(reason)

func ray(site: Node3D, a: Vector3, b: Vector3, except: Array[RID]) -> Array:
	var h := site.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(a,b,1,except))
	return [str(h.collider.get_path()),h.position,h.normal] if not h.is_empty() else []

func ground_trace(site: Node3D, except: Array[RID]) -> Array:
	var traces: Array = []
	for i in range(36):
		for j in range(35):
			var x := -133.45+i*1.257
			var z := 211.49+j*1.19
			traces.append(ray(site,Vector3(x,6,z),Vector3(x,-2,z),except))
	# Existing locked gate normal rays.
	for z: float in [212.25,213.2,214.2,215.2,216.2,217.2,217.75]:
		var r := ray(site,Vector3(-85,1.50,z),Vector3(-92,1.50,z),except)
		check(not r.is_empty() and "LockedGateLeaf" in r[0],"native locked gate")
		traces.append(r)
	for z: float in [162.6,171.2,180.1,197.1,211.9]:
		var r := ray(site,Vector3(-230,4,z),Vector3(-230,-2,z),except)
		traces.append(r)
	return traces

func run() -> void:
	var choice:= OS.get_cmdline_user_args()
	var path:= choice[0] if not choice.is_empty() else DEFAULT
	var site := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(site)
	for i in 3: await physics_frame
	var old:=site.get_node_or_null("Y04ScaffoldStaging")
	if old:
		site.remove_child(old)
		old.queue_free()
		for i in 2: await physics_frame
	var work:=site.get_node("WorkshopDressing")
	check(work.installed,"pre-existing closed workshop installed")
	var before:=ground_trace(site,[])
	check(before.all(func(hit): return not hit.is_empty()),"surveyed baseline floor and gate")
	var nblockers:=site.find_children("*","CollisionObject3D",true,false).size()
	var module:=Staging.instantiate()
	site.add_child(module)
	for i in 3: await physics_frame
	check(module.installed and module.get_child_count()==2,"both original source bays installed")
	if not module.installed:
		print(JSON.stringify({"failures":failures})); quit(1); return
	var rx: Array[RID] = []
	var reserve: Array[Rect2] = []
	for region: Array in work.plan.clear_internal_xz:
		reserve.append(Rect2(region[0],region[1],region[2]-region[0],region[3]-region[1]))
	for host in work.find_children("*","StaticBody3D",true,false):
		if host.has_meta("survey_rect_xz"): reserve.append(host.get_meta("survey_rect_xz"))
	var out: Array = []
	for body: StaticBody3D in module.get_children():
		rx.append(body.get_rid())
		var envelope: Rect2 = body.get_meta("survey_rect_xz")
		for region in reserve: check(not region.intersects(envelope.grow(.39)),"safe from swept lanes and prior parts")
		check(envelope.position.x>-133.2 and envelope.end.x<-90.0 and envelope.position.y>212 and envelope.end.y<252,"fully within locked guard")
		out.append([envelope.position.x,envelope.position.y,envelope.end.x,envelope.end.y])
	var first:Rect2 = module.get_child(0).get_meta("survey_rect_xz")
	var second:Rect2 = module.get_child(1).get_meta("survey_rect_xz")
	check(not first.grow(.08).intersects(second),"staged bay bases separate")
	check(site.find_children("*","CollisionObject3D",true,false).size()==nblockers+2,"only two local cage volumes added")
	var after:=ground_trace(site,rx)
	for i in before.size():
		check(before[i]==after[i],"preexisting floor, gate or path mismatch at probe %d"%i)
	for row in module.get_children():
		var e: Rect2 = row.get_meta("survey_rect_xz")
		var p:=e.get_center()
		for du:float in [-.44,0.0,.44]:
			for dv:float in [-.44,0.0,.44]:
				var v:= Vector3(p.x+e.size.x*du,5,p.y+e.size.y*dv)
				var h:=ray(site,v,v-Vector3.UP*6,[])
				check(not h.is_empty() and h[0].ends_with(str(row.name)),"native solid reserve under model")
		for dv:float in [-.60,.60]:
			var v:= Vector3(p.x,5,p.y+e.size.y*dv)
			check(ray(site,v,v-Vector3.UP*6,[])==ray(site,v,v-Vector3.UP*6,rx),"unobstructed surrounding floor")
	print(JSON.stringify({"assertions":checks,"failure_count":failures.size(),"first_failures":failures.slice(0,12),"baseline_native_samples":before.size(),"added_colliders":2,"bounds_xz":out,"scope":"closed staged props only"}))
	quit(0 if failures.is_empty() else 1)
