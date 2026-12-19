extends SceneTree
## Geometry-only owner continuity at actual stock loss points; no rider constructed.
const SOURCE:="res://docs/breakwater-docks/qa/n08-held-stock-matrix.json"
const NORTH:="res://examples/breakwater_r74/n08_west_shift/N08CrossingApproachesQA.tscn"
const SOUTH:="res://examples/breakwater_r74/n08_j06/N08J06HeldApproachQA.tscn"
var failures:Array[String]=[]
var checks:=0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures.append(msg)
func ray(space:PhysicsDirectSpaceState3D,p:Vector2,y:float,exclude:Array[RID]=[])->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,y+1.,p.y),Vector3(p.x,y-1.,p.y),1,exclude)
	return space.intersect_ray(q)
func run()->void:
	var key:=OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "north"
	if key not in ["north","south"]:
		quit(2)
		return
	var evidence:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	var item:Dictionary=evidence[key]
	var id:String=item.span
	var fixture:=load(NORTH if key=="north" else SOUTH) as PackedScene
	var scene:=fixture.instantiate() as Node3D
	root.add_child(scene)
	for i in 5:await physics_frame
	var ground:=scene.get_node("R74Terrain")
	var asphalt:=ground.get_node_or_null(id+"Carriageway/Collision") as StaticBody3D
	var holds:=scene.get_node("RoadBatchHolds")
	ck(asphalt!=null and holds.closed_ready and holds.installed.has(id+"StartHold") and holds.installed.has(id+"EndHold"),"Known asphalt and physical caps")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Only one macro owner")
	if asphalt==null:
		quit(1)
		return
	var space:=scene.get_world_3d().direct_space_state
	var rays:=0
	var max_y_error:=0.
	var max_delta_normal:=0.
	var minimum_normal:=1.
	var cases:=0
	var face_changes:=0
	var diameter_m:=.16
	var witness_summary:Array[Dictionary]=[]
	for tr:Dictionary in item.full_stock_results.spans[0].trials:
		if tr.kind!="brake" or tr.guard_tick>=0:continue
		for witness:Dictionary in tr.loss_trace:
			cases+=1
			var st:float=witness.station
			var u:float=witness.side
			var raw:=Vector2(witness.xyz[0],witness.xyz[2])
			var at:=ray(space,raw,witness.xyz[1])
			ck(not at.is_empty() and at.collider==asphalt,"Actual traced point same owner "+str(st))
			rays+=1
			if at.is_empty(): continue
			var faces:Dictionary={}
			var locals:int=0
			for offset:float in [-.50,0.,.50]:
				for i:int in range(-4,5):
					var s:float=st+offset+diameter_m*float(i)/8.
					var ctr:Vector3=ground.batch_center_at(id,s)
					var right:Vector2=ground.batch_right_at(id,s)
					for j:int in range(-4,5):
						var uu:float=u+diameter_m*float(j)/8.
						var p:=Vector2(ctr.x,ctr.z)+right*uu
						var y:float=ground.batch_surface_y(id,s,uu)
						var hit:=ray(space,p,y)
						rays+=1
						ck(not hit.is_empty() and hit.collider==asphalt,"Local/control actual same owner "+str([st,offset,i,j]))
						if hit.is_empty():continue
						var delta:=absf(hit.position.y-y)
						max_y_error=maxf(max_y_error,delta)
						ck(delta<=.003,"Analytic height consistency")
						minimum_normal=minf(minimum_normal,hit.normal.y)
						max_delta_normal=maxf(max_delta_normal,Vector3(at.normal).angle_to(hit.normal))
						if offset==0.:
							faces[hit.face_index]=true
							locals+=1
						# Do not mistake a second coincident support owner for this surface.
						if i in [-4,0,4] and j in [-4,0,4]:
							var other:=ray(space,p,y,[asphalt.get_rid()])
							rays+=1
							ck(other.is_empty() or other.position.y<y-.003,"No co-located or higher alternate support owner")
			face_changes+=int(faces.size()>1)
			witness_summary.append({"station_m":st,"side_m":u,"face_count_in_16cm_local_patch":faces.size(),"local_samples":locals})
	print("N08_OWNER_CONTINUITY ",JSON.stringify({"scene":key,"span":id,"witnesses":cases,"checks":checks,"failures":failures,"rays":rays,
		"witness_patches_with_multiple_faces":face_changes,"smallest_normal_y":minimum_normal,"max_normal_angle_degrees":rad_to_deg(max_delta_normal),
		"max_analytic_error_mm":max_y_error*1000.,"control_offset_m":.5,"patch_diameter_m":diameter_m,"witness_summary":witness_summary}))
	quit(int(not failures.is_empty() or cases==0))
