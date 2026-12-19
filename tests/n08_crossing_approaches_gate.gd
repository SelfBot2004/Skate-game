extends SceneTree
## Exact accepted stock road owner and checked geometry, not SkateRider approval.
const T := preload("res://examples/breakwater_r74/n08_west_shift/N08CrossingApproachesQA.tscn")
const ID := "N08WestShiftApproach"
const START := 88.75
const END := 153.25
var checks:=0
var errors:Array[String]=[]
var ray_count:=0
var guard_near_count:=0
var max_yerr:=0.
func _initialize()->void: run.call_deferred()
func ck(ok:bool,name:String)->void:
	checks+=1
	if not ok:errors.append(name)
func run()->void:
	var sc := T.instantiate() as Node3D
	root.add_child(sc)
	for i in 5: await physics_frame
	var ground := sc.get_node("R74Terrain")
	var holds := sc.get_node("RoadBatchHolds")
	var space := sc.get_world_3d().direct_space_state
	var asphalt := ground.get_node_or_null(ID+"Carriageway/Collision") as StaticBody3D
	ck(ground.batch_rejected.is_empty(),"No rejected batch spans "+str(ground.batch_rejected))
	ck(ground.road_rows.size()==40 and absf(ground.stats.batch_length_m - 666.)<.00001,"No other road spans reinstated/removed")
	ck(holds.closed_ready and holds.installed.size()==80,"Exact 80 closed cap bodies; new approach occupies two")
	ck(sc.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Sole macro collision owner")
	ck(not ground.has_node("NorthN08S09350Carriageway") and not holds.installed.has("NorthN08S09350StartHold"),"No duplicate old approach body/cap")
	ck(asphalt != null,"Exact native carriageway collider exists")
	var lamp := sc.get_node("L_N08_05_LocalFurnitureStrip")
	var lamp_pole := lamp.get_node_or_null("L_N08_05") as StaticBody3D
	ck(lamp.installed and lamp_pole!=null and Vector2(lamp_pole.position.x,lamp_pole.position.z).distance_to(Vector2(-158.925,283.99))<.00005,"Exact old local concept lamp retained")
	if asphalt==null or not holds.installed.has(ID+"StartHold") or not holds.installed.has(ID+"EndHold"):
		printerr(errors)
		quit(2)
		return
	var exclude: Array[RID]=[]
	for spec:Dictionary in holds.installed.values():
		exclude.append(spec.body.get_rid())
	for i in range(259):
		var s:=lerpf(START+.035,END-.035,float(i)/258.)
		var c:Vector3=ground.batch_center_at(ID,s)
		var n:Vector2=ground.batch_right_at(ID,s)
		for u:float in [-3.449,-2.93,-1.75,-.61,0.,.65,1.75,2.91,3.449]:
			var p:=Vector2(c.x,c.z)+n*u
			var y:float=ground.batch_surface_y(ID,s,u)
			var a:=Vector3(p.x,y+2.,p.y)
			var b:=Vector3(p.x,y-1.,p.y)
			var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))
			var exact:bool=not h.is_empty() and h.collider==asphalt
			ck(exact,"Exact carriageway %.3f/%.3f" % [s,u])
			if exact:
				ray_count+=1
				var expected_error:=absf(y - h.position.y)
				max_yerr=maxf(expected_error,max_yerr)
				ck(expected_error<.003,"Analytic support level %.3f/%.3f delta %.8f" % [s,u,expected_error])
				if i%8==0:
					var skip:=exclude.duplicate()
					skip.append(asphalt.get_rid())
					var under:=space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,skip))
					ck(under.is_empty(),"No second support owner in asphalt %.3f/%.3f" % [s,u])
	# Probe across the two former cap planes. Only this independent
	# fixture drops those internal stopping planes as part of extension.
	for s:float in [93.5,151.5]:
		var aa:Vector3=ground.batch_center_at(ID,s-.65)
		var bb:Vector3=ground.batch_center_at(ID,s+.65)
		for y:float in [.24,.55,.97]:
			var a:=aa+Vector3.UP*y
			var b:=bb+Vector3.UP*y
			ck(space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty(),"Former portal unobstructed at %.2f" % s)
	# Export exact native footings plus outer cap rectangle geometry for
	# an independent plan overlay (not just stock analytic centres).
	var vertices := {}
	for n:Node in ground.get_children():
		if not str(n.name).begins_with(ID): continue
		var body := n.get_node_or_null("Collision") as StaticBody3D
		if body==null: continue
		var sh := body.get_child(0) as CollisionShape3D
		var mesh := sh.shape as ConcavePolygonShape3D
		if mesh==null: continue
		var pts:Array=[]
		for v:Vector3 in mesh.get_faces():
			var p:Vector3=sh.global_transform*v
			pts.append([p.x,p.y,p.z])
		vertices[n.name]=pts
	var footprints:Dictionary={}
	for suffix:String in ["StartHold","EndHold"]:
		var spec:Dictionary=holds.installed[ID+suffix]
		var cap:StaticBody3D=spec.body
		var ss:float=START if suffix=="StartHold" else END
		var cs:float=spec.station
		ck(absf(cs-ss)<.85 and absf(cs-ss)>.10,"Cap is just inside design end")
		var cuts:Array=[]
		for p:Vector2 in spec.footprint:cuts.append([p.x,p.y])
		footprints[suffix]=cuts
		var axis:Vector2=spec.axis
		var run:=Vector2(axis.y,-axis.x)
		for u:float in [-.94,-.72,-.36,0.,.36,.72,.94]:
			for dir:float in [-1.,1.]:
				var p:Vector2=spec.xz+axis*float(spec.width)*.5*u
				var c:Vector2=run*.41*dir
				var y:float=spec.bottom+.7
				var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x+c.x,y,p.y+c.y),Vector3(p.x-c.x,y,p.y-c.y),1))
				var exact:bool=not h.is_empty() and h.collider==cap
				ck(exact,"Exact physical outer cap ray "+suffix)
				guard_near_count+=int(exact)
	var path := OS.get_environment("N08_CROSSING_FOOTPRINT")
	if not path.is_empty():
		var f := FileAccess.open(path,FileAccess.WRITE)
		ck(f!=null,"Native footprint written")
		if f: f.store_string(JSON.stringify({"regions":vertices,"outer_holds":footprints}))
	print("N08_CROSSING_APPROACHES ",JSON.stringify({"checks":checks,"errors":errors,"profile_rays_exact":ray_count,"max_level_error_mm":max_yerr*1000.,"outer_hold_rays":guard_near_count,"hard_chainage_m":[START,END],"increment_over_previous_held_58m":6.5,"status":"CLOSED_BOUNDED_ROAD_APPROACHES_NO_PC49_PC24_OPENING"}))
	quit(int(not errors.is_empty()))
