extends SceneTree
const PREVIEW:="res://examples/breakwater_r74/j19_three_arm/BreakwaterJ19ThreeArmQA.tscn"
var checks:=0
var fail:=0
var errors:Array[String]=[]
func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		fail+=1
		if errors.size()<30:errors.append(label)
func ray(w:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3,skip:Array[RID]=[])->Dictionary:
	return w.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,skip))
func floor_at(w:PhysicsDirectSpaceState3D,p:Vector2,skip:Array[RID]=[])->Dictionary:
	return ray(w,Vector3(p.x,6.,p.y),Vector3(p.x,-2.,p.y),skip)
func run()->void:
	var scene:=load(PREVIEW).instantiate() as Node3D
	print("J19_ALL_ARM_LOADING")
	root.add_child(scene)
	for i in 15:await physics_frame
	var t:=scene.get_node("R74Terrain")
	if t.get("j19_ready")!=true or t.get("e03_mid_join_installed")!=true or t.get("e03_join_installed")!=true or t.get("e05_west_installed")!=true:
		print("J19_ALL_ARM_GATE ",JSON.stringify({"failure_count":1,"errors":[str(t.get("j19_reason"))]}))
		scene.queue_free()
		await process_frame
		quit(1)
		return
	print("J19_ALL_ARM_READY")
	var world:=scene.get_world_3d().direct_space_state
	ck(scene.get_node("J19PadHolds").installed.is_empty(),"no internal divider in bounded engineering preview")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one underlying macro collider")
	var caps:={"E03WestJoinHolds":["E03Section01StartHold",28.16],
		"E03MidJoinHolds":["E03Section01EndHold",123.09],
		"E05WestHolds":["E05Section01EndHold",27.59]}
	var cap_rows:={}
	for owner:String in caps:
		var cap:Node=scene.get_node(owner)
		var id:String=caps[owner][0]
		var type:Dictionary=cap.get("installed").get(id,{})
		ck(cap.get("installed").size()==1 and not type.is_empty(),"exact outside hold "+owner)
		if type.is_empty():continue
		ck(absf(float(type.station)-float(caps[owner][1]))<.0001,"guard at original station "+owner)
		var xz:Vector2=type.xz
		var axis:Vector2=type.axis
		var along:=Vector2(-axis.y,axis.x)
		var hit_count:=0
		for u:float in [-5.9,-3.5,0.,3.5,5.9]:
			for signum:float in [-1.,1.]:
				var p:=xz+axis*u
				var a:=p+along*(.55*signum)
				var b:=p-along*(.55*signum)
				var y:=float(type.bottom)+.63
				var hit:=ray(world,Vector3(a.x,y,a.y),Vector3(b.x,y,b.y))
				var ok:bool=not hit.is_empty() and hit.collider==type.body
				hit_count+=int(ok)
				ck(ok,"bidirectional outer guard stops at lateral "+str([owner,u,signum]))
		cap_rows[owner]={"station":type.station,"stop_rays_passed":hit_count,"guard_width_m":type.width}
	var owners:={"east":"E05West","north":"E03WestJoin","south":"E03MidJoin"}
	var seams:={}
	for portal:String in owners:
		var q:Dictionary=t.j19_portals[portal]
		var c:=Vector2(q.xz[0],q.xz[1])
		var offset:=Vector2(q.right_xz[0],q.right_xz[1])
		var inside:=Vector2(q.inward_xz[0],q.inward_xz[1])
		var supports:=0
		var unique:=0
		var rise:=0.
		for u:float in [-5.25,-4.56,-3.67,-3.3,-2.,-1.,0.,1.,2.,3.3,3.67,4.56,5.25]:
			var lo:=NAN
			var hi:=NAN
			for d:float in [-1.,-.5,-.25,-.08,-.025,-.008,.008,.025,.08,.25,.5,1.,1.4]:
				var p:=c+offset*u+inside*d
				var h:=floor_at(world,p)
				ck(not h.is_empty(),"support "+str([portal,u,d]))
				if h.is_empty():continue
				supports+=1
				var path:=str(scene.get_path_to(h.collider))
				ck(path.begins_with("R74Terrain/"+(str(owners[portal]) if d<0. else "J19Pad")),"correct floor owner "+str([portal,u,d,path]))
				var sk:Array[RID]=[h.collider.get_rid()]
				var second:=floor_at(world,p,sk)
				ck(second.is_empty(),"no secondary floor "+str([portal,u,d]))
				unique+=int(second.is_empty())
				if d==-.008:lo=h.position.y
				if d==.008:hi=h.position.y
			if is_finite(lo) and is_finite(hi):
				rise=maxf(rise,1000.*absf(hi-lo))
		ck(rise<2.,"critical pavement step "+portal)
		seams[portal]={"native_hits":supports,"single_support_columns":unique,"max_height_delta_mm_stations_16mm_apart":rise}
	print("J19_ALL_ARM_GATE ",JSON.stringify({"failure_count":fail,"errors":errors,"checks":checks,
		"geometry_only":true,"seams":seams,"retained_outer_caps":cap_rows,
		"pad_formation_m2":t.j19_projection_m2,"new_road_ledger_m":0}))
	var result:=int(fail>0)
	scene.queue_free()
	await process_frame
	quit(result)
