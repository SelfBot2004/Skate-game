extends SceneTree
const ALLOWED:Dictionary={
	"K702FollowupClosedQA":[8.25, 4.75, 11.5, 7.75, 15.25, 16.0, 12.25],
	"K703FollowupClosedQA":[17.5, 15.0, 24.75, 26.0],
	"W310SurveyClosedQA":[8.75,10.5],
	"K318SurveyClosedQA":[8.5,15.0],
	"K702SurveyClosedQA":[30.5,27.5,22.5],
	"K703SurveyClosedQA":[27.5,27.5,27.5],
}
var checks := 0
var failures: Array = []

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: Variant) -> void:
	checks+=1
	if not ok: failures.append(label)
func v(p: Vector2,y: float) -> Vector3: return Vector3(p.x,y,p.y)
func ray(world: PhysicsDirectSpaceState3D, p: Vector2,h:float,guards:Array[RID]=[]) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(v(p,h+.3),v(p,h-.3),1,guards))

func run() -> void:
	print("SURVEY_WALK_PHASE load")
	var which:=OS.get_environment("SURVEY_CAPPED_SCENE")
	if not ALLOWED.has(which):
		push_error("Choose a named opt-in survey QA scene")
		quit(2)
		return
	var scene:=load("res://examples/breakwater_r74/survey_capped_walk/"+which+".tscn") as PackedScene
	if scene==null:
		quit(2)
		return
	var map:=scene.instantiate() as Node3D
	var walks:Array[Node3D]=[]
	var earlier_survey_names:Array[String]=[]
	for child:Node in map.get_children():
		if child.has_meta("new_closed_survey_leaf"):
			if String(child.name).begins_with(which+"Leaf"):
				walks.append(child)
			else:
				earlier_survey_names.append(String(child.name))
	if walks.size()!=ALLOWED[which].size():
		push_error("Missing expected independent leaves")
		quit(2)
		return
	for walk: Node3D in walks:
		walk.owner=null
		map.remove_child(walk)
	print("SURVEY_WALK_PHASE mount")
	root.add_child(map)
	for i in 12: await physics_frame
	print("SURVEY_WALK_PHASE ready")
	var terrain := map.get_node("R74Terrain")
	var holds := map.get_node("RoadBatchHolds")
	var world := map.get_world_3d().direct_space_state
	ck(holds.closed_ready and holds.installed.size()==80 and terrain.batch_rejected.is_empty(),"all 80 original holds")
	ck(map.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one original macro owner")
	var inherited: Dictionary = {}
	for id: String in holds.installed:
		inherited[id]=holds.installed[id].footprint.duplicate()
	# Keep both approaches and the existing N05/entrance floor unchanged.
	var controls: Array[Vector2] = []
	for walk: Node3D in walks:
		var bounds: Vector2=walk.limits()
		controls.append(walk.axis(bounds.x-.25))
		controls.append(walk.axis(bounds.y+.25))
		var n:=roundi((bounds.y-bounds.x)/.25)
		for i in n:
			for d: float in [-walk.walk_half_width()-.6,walk.walk_half_width()+.6]:
				controls.append(walk.point_at(bounds.x+.125+.25*i,d))
	var old_walk_probes: Dictionary = {}
	var old_cap_rids:Array[RID]=[]
	for old_name: String in ["ACCB24Walk","ACCB19Walk","W6P04Walk","W6B03Walk","W6B03EastWalk","ACCB25Walk","ACCB07Walk","ACCB13Walk","ACCB15Walk","W6P04WestWalk","W6B01North","W6B01South","W6B04Walk","W6GateWalk","P75StaffWalk"]+earlier_survey_names:
		var old_path: Node3D = map.get_node_or_null(old_name)
		if old_path==null:
			ck(false,["missing pre-existing footway",old_name])
			continue
		ck(old_path.installed and old_path.caps.size()==2,["inherited footway and caps",old_name])
		for panel: StaticBody3D in old_path.caps: old_cap_rids.append(panel.get_rid())
		var old_span: Vector2=old_path.limits()
		for i in 24:
			var station:=lerpf(old_span.x,old_span.y,(i+.5)/24.)
			for offset: float in [-.75,0.,.75]:
				var p: Vector2=old_path.point_at(station,offset)
				old_walk_probes[controls.size()]=old_path.pavement_body
				controls.append(p)
	var baseline: Array[Dictionary] = []
	var old_walk_hits:=0
	for p: Vector2 in controls:
		var hit:=ray(world,p,terrain.macro_y(p),old_cap_rids)
		if old_walk_probes.has(baseline.size()):
			old_walk_hits+=int(hit.get("collider")==old_walk_probes[baseline.size()])
		baseline.append(hit)
	ck(old_walk_hits==1080+72*earlier_survey_names.size(),"expected old deck hits")
	var road_controls: Array[Vector3] = []
	var road_base: Array[Dictionary] = []
	for row: Dictionary in terrain.road_rows:
		for t: float in [.25,.5,.75]:
			var station: float=lerpf(row.start_m,row.end_m,t)
			var point: Vector3=terrain.batch_center_at(row.id,station)
			road_controls.append(point)
			var hit:=ray(world,Vector2(point.x,point.z),point.y)
			ck(not hit.is_empty() and hit.collider is StaticBody3D,["legacy carriageway floor",row.id,station])
			road_base.append(hit)
	ck(road_controls.size()==120,"120 old roadway samples")
	var door := map.get_node_or_null("R71Architecture/B01/west/ClosedPreviewDoor") as Node3D
	ck(door!=null,"native B01 closed west door exists")
	var gate_queries: Array[PhysicsRayQueryParameters3D] = []
	var gate_hits: Array[Dictionary] = []
	if door!=null:
		var normal: Vector3=door.get_parent().global_basis.z
		var q:=PhysicsRayQueryParameters3D.create(door.global_position+normal*.6,door.global_position-normal*.15,1)
		var hit:=world.intersect_ray(q)
		ck(not hit.is_empty() and hit.collider==door,"B01 closed threshold is first collision")
		gate_queries.append(q)
		gate_hits.append(hit)
	for old_name: String in ["W6B01North","W6B01South","P75StaffWalk"]+earlier_survey_names:
		var old: Node3D=map.get_node(old_name)
		var d: Vector2=old.limits()
		for j in old.caps.size():
			var station: float=d.x+.22 if j==0 else d.y-.22
			for u: float in [-1.13,-.55,0.,.55,1.13]:
				for sign: float in [-1.,1.]:
					var h: float=old.top_y(station,u)+.6
					var q:=PhysicsRayQueryParameters3D.create(v(old.point_at(station+sign*.32,u),h),v(old.point_at(station-sign*.32,u),h),1)
					var hit:=world.intersect_ray(q)
					ck(not hit.is_empty() and hit.collider==old.caps[j],["B01 inherited physical side gate",old_name,j,u,sign])
					gate_queries.append(q)
					gate_hits.append(hit)
	ck(gate_queries.size()==61+20*earlier_survey_names.size(),"exact count of original threshold and old cap probes")
	var protected_bodies:Array[StaticBody3D]=[]
	var drive:=terrain.get_node_or_null("P75DriveHold") as StaticBody3D
	var approach:=map.get_node_or_null("P75ApproachHolds")
	ck(drive!=null and approach!=null and approach.closed_ready and approach.installed.size()==4,"original P75 driveway and four road barriers")
	if drive!=null:
		protected_bodies.append(drive)
	if approach!=null:
		for id in approach.installed:
			var body:=approach.get_node_or_null(id) as StaticBody3D
			ck(body!=null,["original named P75 road barrier",id])
			if body!=null: protected_bodies.append(body)
	var p75_locks:Dictionary={}
	var protected_queries:Array[PhysicsRayQueryParameters3D]=[]
	var protected_hits:Array[Dictionary]=[]
	for body:StaticBody3D in protected_bodies:
		p75_locks[body]=body.global_transform
		for u:float in [-.50,0.,.50]:
			var at:=body.global_position+body.global_basis.x*u
			var cross:=body.global_basis.z*.33
			for reverse:float in [-1.,1.]:
				var q:=PhysicsRayQueryParameters3D.create(at+cross*reverse,at-cross*reverse,1)
				var hit:=world.intersect_ray(q)
				ck(not hit.is_empty() and hit.collider==body,["original P75 physical panel",body.name,u,reverse])
				protected_queries.append(q)
				protected_hits.append(hit)
	ck(protected_queries.size()==30,"30 original P75 barrier rays")
	var court_points:Array[Vector2]=[]
	var court_hits:Array[Dictionary]=[]
	for u:float in [1.5,4.5,8.0]:
		for a:float in [1.,5.,9.,12.]:
			var p:Vector2=terrain.p75_to_xz(Vector2(u,a))
			var height:float=terrain.p75_surface_y(p.x,p.y)
			var hit:=ray(world,p,height)
			ck(not hit.is_empty() and String(hit.collider.get_parent().name) in ["P75CourtPavement","P75RearWalk"],["original court floor owner",u,a])
			court_points.append(p)
			court_hits.append(hit)
	for walk: Node3D in walks: map.add_child(walk)
	for i in 22: await physics_frame
	ck(holds.closed_ready and holds.installed.size()==80,"original holds remain closed")
	for id: String in inherited:
		ck(holds.installed.has(id) and holds.installed[id].footprint==inherited[id],["same prior cap footprint",id])
	for i in controls.size():
		var p: Vector2=controls[i]
		var hit:=ray(world,p,terrain.macro_y(p),old_cap_rids)
		ck(hit==baseline[i],["same approach or outside-kerb hit",p])
	for i in road_controls.size():
		var point:=road_controls[i]
		var hit:=ray(world,Vector2(point.x,point.z),point.y)
		ck(not hit.is_empty() and hit==road_base[i],["retained carriageway hit",i])
	for i in gate_queries.size():
		ck(not gate_hits[i].is_empty() and world.intersect_ray(gate_queries[i])==gate_hits[i],["exact retained B01 threshold or gatehouse cap",i])
	for body:StaticBody3D in p75_locks:
		ck(body.global_transform==p75_locks[body],["same original P75 panel",body.name])
	for i in protected_queries.size():
		ck(not protected_hits[i].is_empty() and world.intersect_ray(protected_queries[i])==protected_hits[i],["same P75 panel hit",i])
	for i in court_points.size():
		var p:=court_points[i]
		ck(not court_hits[i].is_empty() and ray(world,p,terrain.p75_surface_y(p.x,p.y))==court_hits[i],["same original court floor",i])
	var totals:=0.
	var spans:Array[Dictionary]=[]
	for i in walks.size():
		var row:=check_span(walks[i],world,ALLOWED[which][i])
		spans.append(row)
		totals+=float(row["walk_m"])
	var target:=0.
	for length:float in ALLOWED[which]:
		target+=length
	ck(absf(totals-target)<.001,"exact total measured pavement length")
	print("SURVEY_CAPPED_WALK ",JSON.stringify({"checks":checks,"errors":failures.slice(0,25),"failure_count":failures.size(),
		"walk_m":totals,"clear_width_m":2.*walks[0].walk_half_width(),"retained_road_caps":inherited.size(),
		"retained_gatehouse_contact_rays":gate_queries.size(),"retained_p75_barrier_rays":protected_queries.size(),"retained_p75_court_rays":court_points.size(),"retained_approach_and_side_rays":controls.size(),"retained_native_roadway_rays":road_controls.size(),"spans":spans}))
	quit(int(not failures.is_empty()))

func check_span(walk:Node3D,world:PhysicsDirectSpaceState3D,expected:float) -> Dictionary:
	ck(walk.installed and walk.caps.size()==2 and absf(walk.built_length_m-expected)<.001,"exact native span and two end caps")
	var d: Vector2=walk.limits()
	var deck := 0
	var guard_hits := 0
	var half:float=walk.walk_half_width()
	var drift := 0.
	var capsule_hits:=0
	if walk.installed:
		var guards: Array[RID]=[]
		for cap: StaticBody3D in walk.caps: guards.append(cap.get_rid())
		for i in roundi((d.y-d.x)/.125):
			var s := d.x+(i+.37)*.125
			for u: float in [-half-.10,-half+.03,-half*.55,-.08,.13,half*.55,half-.03,half+.10]:
				var p: Vector2=walk.point_at(s,u)
				var h: float=walk.top_y(s,u)
				var hit:=ray(world,p,h,guards)
				var delta:=absf(hit.position.y-h) if not hit.is_empty() else INF
				ck(not hit.is_empty() and hit.collider==walk.pavement_body and delta<.005,["native deck or kerb",s,u])
				if delta<INF: drift=maxf(drift,delta)
				deck+=1
		for j in walk.caps.size():
			var s: float=d.x+.22 if j==0 else d.y-.22
			for u: float in [-half-.135,-half+.05,-half*.48,0.,half*.48,half-.05,half+.135]:
				for sign: float in [-1.,1.]:
					for lift: float in [.3,.8]:
						var h: float=walk.top_y(s,u)+lift
						var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(v(walk.point_at(s+sign*.32,u),h),v(walk.point_at(s-sign*.32,u),h),1))
						var ok: bool=not hit.is_empty() and hit.collider==walk.caps[j]
						ck(ok,["physical two-way hold",j,u,sign,lift])
						guard_hits+=int(ok)
		for j in walk.caps.size():
			var s:float=d.x+.22 if j==0 else d.y-.22
			for sign:float in [-1.,1.]:
				var h:float=walk.top_y(s,0.)+.72
				var origin:=v(walk.point_at(s+sign*.62,0.),h)
				var dest:=v(walk.point_at(s-sign*.62,0.),h)
				var shape:=CapsuleShape3D.new()
				shape.radius=.18
				shape.height=1.34
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=shape
				q.collision_mask=1
				q.transform=Transform3D(Basis.IDENTITY,origin)
				q.motion=dest-origin
				var cast:=world.cast_motion(q)
				var ok:=cast.size()==2 and cast[0]>0. and cast[0]<1.
				ck(ok,["capsule motion blocked by hands-off stop",j,sign])
				capsule_hits+=int(ok)
	var a: Vector2=walk.axis(d.x)
	var b: Vector2=walk.axis(d.y)
	return {"id":walk.label(),"walk_m":walk.built_length_m,"plan_chainage_m":[d.x,d.y],"end_points_xz":[[a.x,a.y],[b.x,b.y]],
		"deck_kerb_rays":deck,"physical_cap_hits":guard_hits,"capsule_cap_sweeps":capsule_hits,"max_profile_error_mm":drift*1000.,
		"max_longitudinal_grade_percent":100.*float(walk.get_meta("maximum_longitudinal_grade",0.))}
