extends SceneTree
## Dedicated native witness of J16's held footprint. No rider steering,
## camera, control/portal state, new bodies, or broadphase additions.
const MAP:=preload("res://examples/breakwater_r74/e02_lower_join/EastClosedRoadLinksQA.tscn")
const REG:="res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
const HOLD_RADIUS:=8.
const EXPECTED_ROADS:=["E01","E02","E04"]
const WITNESS_TAGS:=["E01EastHolds","RoadBatchHolds"]
const PANEL_IDS:=["E01Section01EndHold","E02LowerJoinStartHold"]
var failures:Array=[]
var checks:=0

func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:Variant)->void:
	checks+=1
	if not ok:failures.append(msg)

func xy(p:Vector2,y:float)->Vector3:return Vector3(p.x,y,p.y)
func position_dict(p:Vector2)->Array:return [p.x,p.y]
func vshot(space:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3)->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func run()->void:
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(REG))
	var key:Dictionary={}
	if raw is Dictionary:
		for rec:Dictionary in raw.get("junctions",[]):
			if rec.id=="J16":key=rec;break
	ck(not key.is_empty() and key.get("status")=="proposed" and key.get("roads")==EXPECTED_ROADS,"the original J16 is still a proposal")
	if key.is_empty():
		print("EAST_J16_PROTECTION ",JSON.stringify({"checks":checks,"failures":failures}))
		quit(1);return
	var centre:=Vector2(key.point_xz[0],key.point_xz[1])
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for _i:int in 12:await physics_frame
	var road:=scene.get_node("R74Terrain")
	var world:=scene.get_world_3d().direct_space_state
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"retain a single canonical macro owner")
	var panels:Array[Dictionary]=[]
	var report:Array[Dictionary]=[]
	var barrier_rays:=0
	for i:int in 2:
		var owner:=scene.get_node(WITNESS_TAGS[i])
		var s:Dictionary=owner.installed.get(PANEL_IDS[i],{})
		ck(owner.closed_ready and not s.is_empty(),["actual inherited closure",PANEL_IDS[i]])
		if s.is_empty():continue
		panels.append(s)
		var body:StaticBody3D=s.body
		var axis:Vector2=s.axis
		var along:=Vector2(axis.y,-axis.x)
		var pos:Vector2=s.xz
		var shape:CollisionShape3D=body.find_children("*","CollisionShape3D",false,false)[0]
		var depth:float=shape.shape.size.z
		var w:float=s.width*.5
		var local:=centre-pos
		# True projected point-to-oriented-box horizontal clearance.
		var out_x:=maxf(0.,absf(local.dot(axis))-w)
		var out_y:=maxf(0.,absf(local.dot(along))-depth*.5)
		var radius_margin:=Vector2(out_x,out_y).length()-HOLD_RADIUS
		ck(radius_margin>0.20,["terminal fully outside J16 envelope",PANEL_IDS[i],radius_margin])
		var own:=0
		# Rehearsal especially needs edge-level posts and both directions.
		for f:float in [-.995,-.92,-.67,-.28,0.,.28,.67,.92,.995]:
			var p:=pos+axis*(w*f)
			for d:float in [-1.,1.]:
				for above:float in [.245,.79,1.12]:
					var hit:=vshot(world,xy(p+along*.33*d,s.bottom+above),xy(p-along*.33*d,s.bottom+above))
					var closure:bool=not hit.is_empty() and hit.collider==body
					ck(closure,["edge-to-edge native curtain",PANEL_IDS[i],f,d,above])
					own+=int(closure)
		barrier_rays+=own
		report.append({"panel":PANEL_IDS[i],"center_xz_m":position_dict(pos),"physical_width_m":s.width,
			"depth_m":depth,"margin_from_surveyed_j16_8m_reservation_m":radius_margin,"bidirectional_hits":own})
	# Positive controls well before each panel; do not confuse macro terrain
	# under the reserved junction for an already built/connected carriageway.
	for i:int in 2:
		var c:Vector3=road.e01_east_center_at(168.25) if i==0 else road.batch_center_at("E02LowerJoin",12.)
		var hit:=vshot(world,c+Vector3.UP*.60,c-Vector3.UP*.30)
		ck(not hit.is_empty() and "Carriageway" in str(hit.collider.get_parent().name),["actual hard road positive control",i,hit.get("collider")])
	var owners:Dictionary={}
	var protected_columns:=0
	# 0.50m lattice including exact center and boundary. This is an XZ
	# collision floor audit, not a claim nobody can walk over raw terrain.
	for x:int in range(-16,17):
		for z:int in range(-16,17):
			var local:=Vector2(x,z)*.50
			if local.length()>HOLD_RADIUS+.000001:continue
			var p:=centre+local
			var y:float=road.macro_y(p)
			var hit:=vshot(world,xy(p,y+5.),xy(p,y-2.))
			var tag:String="no hit" if hit.is_empty() else str(hit.collider.name)
			if not hit.is_empty() and tag=="Collision":tag=str(hit.collider.get_parent().name)
			owners[tag]=int(owners.get(tag,0))+1
			ck(not "Carriageway" in tag and not "Hold" in tag,["no authored opening in J16 hold",p,tag])
			protected_columns+=1
	var panel_separation:float=INF
	if panels.size()==2:
		panel_separation=(panels[0].xz as Vector2).distance_to(panels[1].xz)
	print("EAST_J16_PROTECTION ",JSON.stringify({"checks":checks,"failures":failures,"center_xz_m":position_dict(centre),
		"radius_m":HOLD_RADIUS,"controlled_roads":EXPECTED_ROADS,"protected_columns":protected_columns,"protected_floor_owners":owners,
		"panel_center_separation_m":panel_separation,"bidirectional_barrier_rays":barrier_rays,"panels":report,
		"scope":"held geometry witness only; does not approve road use, walking bypasses, rider duration or release"}))
	quit(int(not failures.is_empty()))
