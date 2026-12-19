extends SceneTree
const Park:=preload("res://examples/breakwater_r74/skate_expansion/courtyard_practice.gd")
const Rider:=preload("res://scripts/rider.gd")
const SCENE:="res://examples/breakwater_r74/BreakwaterR74T07RT25PracticeQA.tscn"
var checks:=0
var fails:Array[String]=[]

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:fails.append(label)

func ray(at:Vector3)->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*3.,at-Vector3.UP*3.,1))

func walk_trial(host:Node3D,speed:float,direction:float,offset:float)->Dictionary:
	var basis:=host.global_basis.z.normalized()*direction
	var point:=host.to_global(Vector3(offset,0.,-direction*3.4))
	var hit:=ray(point)
	if hit.is_empty():return {"start":"missing"}
	var r:=Rider.new()
	root.add_child(r)
	r.reset_at(hit.position+Vector3.UP*.302)
	for i in 20:
		await physics_frame
		await process_frame
	r.heading=basis
	r.velocity=basis*speed
	var reached:=false
	var deck_ticks:=0
	var peak:=0.
	for i in 225:
		await physics_frame
		await process_frame
		var p:=host.to_local(r.global_position)
		peak=maxf(peak,p.y)
		if absf(p.z)<.45 and r.is_on_floor():deck_ticks+=1
		if p.z*direction>2.6:
			reached=true
			break
	r.free()
	return {"speed_mps":speed,"direction":direction,"offset":offset,"traversed":reached,"deck_ticks":deck_ticks,
		"max_root_height_above_origin":peak}

func run()->void:
	var scene:=load(SCENE).instantiate() as Node3D
	root.add_child(scene)
	for i in 10:await physics_frame
	var assets:=scene.get_node("T07RT25PracticeDressing")
	check(assets.placements.size()==2,"both actual prefabs seated")
	if not fails.is_empty():
		print("COURTYARD_PRACTICE ",JSON.stringify({"checks":checks,"failures":fails,"rejected":assets.rejected}))
		quit(1)
		return
	var trials:Array=[]
	var info:={}
	for key:String in assets.placements:
		var placed:Dictionary=assets.placements[key]
		var host:Node3D=placed.host
		var spec:Dictionary=Park.PLACES[key]
		var art:=host.get_node("SourceVisualLOD1").find_children("*","MeshInstance3D",true,false)
		check(art.size()==1,key+" authored source mesh")
		var fit:Vector3=spec.fit
		var report=placed.duplicate()
		report.erase("host")
		info[key]=report
		var rows: Array[float]=[]
		if key=="T07":
			for i in 31:rows.append(lerpf(-1.90,.25,float(i)/30.))
		else:
			for i in 33:rows.append(lerpf(-2.98,2.98,float(i)/32.))
		for x:float in [-.75,0.,.75]:
			for z:float in rows:
				var expected:=Park.quarter_y(z) if key=="T07" else Park._smooth(z)
				var at:=host.to_global(Vector3(x*fit.x,expected*fit.y,z*fit.z))
				var hit:=ray(at)
				check(not hit.is_empty() and hit.collider.name==&"AuthoredRideSkin" and absf(hit.position.y-at.y)<.003,key+" smooth independent ride collision "+str(Vector2(x,z)))
		for s:float in [spec.approach.x,spec.approach.y]:
			for x:float in [-.75,0.,.75]:
				var at:=host.to_global(Vector3(x*fit.x,0.,s))
				var h:=ray(at)
				check(not h.is_empty() and h.collider.name==&"MacroFormationCollision",key+" clear approach/run-out "+str(Vector2(x,s)))
		if key=="RT25":
			for dir:float in [-1.,1.]:
				for speed:float in [3.4,4.8]:
					for u:float in [-.28,0.,.28]:
						trials.append(await walk_trial(host,speed,dir,u))
	print("COURTYARD_PRACTICE ",JSON.stringify({"checks":checks,"failures":fails,"prefabs":info,"rt25_stock_trials":trials}))
	quit(0 if fails.is_empty() else 1)
