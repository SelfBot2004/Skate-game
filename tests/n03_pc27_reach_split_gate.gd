extends "res://tests/n03_pc27_reach_gate.gd"
## Same frozen fixtures, probes, collision payloads, footprint exclusions,
## submillimetre linked-floor tolerance and local owner checks as the original.
## Separate processes avoid regenerating the two heavy native maps serially.

const VERSION := "4.8.stable.official.6b1d9928d"
const SCHEMA := "n03_pc27_snapshot_v1"

func run()->void:
	var args := OS.get_cmdline_user_args()
	var v:=Engine.get_version_info()
	var engine:=""
	if v.major==4 and v.minor==8 and v.patch==0 and v.status=="stable" and v.build=="official" and str(v.hash).begins_with("6b1d9928d"):
		engine=VERSION
	if engine!=VERSION or args.size()!=3 or args[0] not in ["baseline","candidate","compare"]:
		printerr("Pinned Godot 4.8; arguments: baseline|candidate|compare BASELINE_FILE CANDIDATE_FILE")
		quit(2)
		return
	if args[0]=="compare":
		compare(args[1],args[2])
		return
	var is_new:bool=args[0]=="candidate"
	await capture(is_new,args[2] if is_new else args[1],engine)

func capture(is_new:bool,file_path:String,engine:String)->void:
	var path:=NEW if is_new else OLD
	print("N03_PC27_SPLIT loading ",path)
	var scene:=mount(path)
	print("N03_PC27_SPLIT mounted ",path)
	for i in 8: await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("NetworkRoadHolds")
	var cap_ok:bool=t.n03_installed and h.closed_ready and h.installed.size()==10
	check(cap_ok,"exact five-arm native fixture and ten physical caps")
	if not cap_ok:
		print("N03_PC27_SPLIT_CAPTURE "+JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var cols:=probes()
	var caps:Dictionary={}
	for id:String in h.installed:
		caps[id]=h.installed[id].footprint.duplicate()
	var snapshot:={"schema":SCHEMA,"engine":engine,"scene":path,"caps":caps,"shapes":geometry(scene),
		"points":cols,"column_hits":cast_columns(scene,cols)}
	if is_new:
		var end_record:Dictionary=h.installed["N03Section05EndHold"]
		check(absf(float(end_record.terminal)-500.75)<.0001 and absf(float(end_record.width)-9.06)<.0001,"only far Arm5 cap moved and matches formation")
		var corridor: Array[Array]=[]
		for j in 28:
			var s:=495.5+j*.25
			corridor.append([around(t,s,0.),t.n03_right_at(s)])
		snapshot["changed"]=corridor
		var local:=measure_arm(scene,t)
		snapshot["local"]=local
		snapshot["local_checks"]=checks-1
		snapshot["local_errors"]=errors.duplicate()
	var f:=FileAccess.open(file_path,FileAccess.WRITE)
	if f==null:
		printerr("Snapshot destination could not be written.")
		quit(2)
		return
	f.store_var(snapshot)
	f.close()
	print("N03_PC27_SPLIT_CAPTURE "+JSON.stringify({"source":path,"checks":checks,"shapes":snapshot.shapes.size(),
		"roads":cols.roads.size(),"reserved_access":cols.reserved_access.size(),"errors":errors.slice(0,25)}))
	quit(int(not errors.is_empty()))

func measure_arm(scene:Node3D,t:Node)->Dictionary:
	var floor_rays:=0
	var max_mm:=0.
	var space:=scene.get_world_3d().direct_space_state
	for i in 64:
		var s:=lerpf(495.55,500.49,(i+.31)/64.)
		for u:float in [-3.61,-2.5,-1.15,-.44,-.08,.112,.514,1.282,2.72,3.56]:
			var p:=around(t,s,u)
			var y:float=t.n03_surface_y(s,u)
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.18,p.y),Vector3(p.x,y-.16,p.y),1)
			var hit:=space.intersect_ray(ray)
			var ok:bool=not hit.is_empty() and str(hit.collider.get_parent().name)=="N03Arm5Carriageway"
			check(ok,["one native asphalt owner",s,u])
			if not ok:continue
			var mm:=absf(hit.position.y-y)*1000.
			max_mm=maxf(max_mm,mm)
			check(mm<=6.,["existing 6mm floor tolerance",s,u,mm])
			ray.exclude=[hit.rid]
			check(space.intersect_ray(ray).is_empty(),["no duplicate floor",s,u])
			floor_rays+=1
	return {"same_arm_asphalt_rays":floor_rays,"max_floor_error_mm":max_mm}

func read_snapshot(path:String)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return {}
	var data:Variant=f.get_var(false)
	if not data is Dictionary:return {}
	return data

func compare(old_path:String,new_path:String)->void:
	var old:=read_snapshot(old_path)
	var new:=read_snapshot(new_path)
	if old.get("schema")!=SCHEMA or new.get("schema")!=SCHEMA or old.get("engine")!=VERSION or new.get("engine")!=VERSION or old.get("scene")!=OLD or new.get("scene")!=NEW:
		printerr("Malformed, missing or wrong-scene native snapshots.")
		quit(2)
		return
	if old.points!=new.points or old.caps.keys()!=new.caps.keys() or old.caps.size()!=10 or new.changed.size()!=28:
		printerr("Incomparable probe grids, unexpected changed corridor or incomplete end barriers.")
		quit(2)
		return
	var unchanged:=0
	check(old.shapes.size()==new.shapes.size(),"same shape count")
	for path:String in old.shapes:
		if path.begins_with("R74Terrain/N03Arm5") or path.begins_with("R74Terrain/MacroFormationCollision") or path.begins_with("NetworkRoadHolds/N03Section05EndHold"):
			continue
		var same:bool=new.shapes.get(path)==old.shapes[path]
		check(same,["unchanged collider",path])
		unchanged+=int(same)
	var same_caps:=0
	for id:String in old.caps:
		if id!="N03Section05EndHold":
			var same:bool=new.caps[id]==old.caps[id]
			check(same,["same original cap footprint",id])
			same_caps+=int(same)
	var held_samples:=0
	var excluded:=0
	for key:String in old.points:
		if old.points[key].size()!=old.column_hits[key].size() or old.points[key].size()!=new.column_hits[key].size():
			printerr("Incomplete protected ray samples.")
			quit(2)
			return
		for i in old.points[key].size():
			var point:Vector2=old.points[key][i]
			var inside:=false
			if key=="roads":
				for station:Array in new.changed:
					var d:Vector2=point-station[0]
					var right:Vector2=station[1]
					if absf(d.dot(right))<6.31 and absf(d.cross(right))<.20:
						inside=true
						break
			if inside:
				excluded+=1
				continue
			var a:Array=old.column_hits[key][i]
			var b:Array=new.column_hits[key][i]
			var same:bool=a.size()==b.size() and (a.is_empty() or (a[0]==b[0] and absf(a[1]-b[1])<=.00020))
			check(same,["preserved protected floor",key,point,a,b])
			held_samples+=int(same)
	checks+=2+int(new.local_checks)
	errors.append_array(new.local_errors)
	print("N03_PC27_NATIVE "+JSON.stringify({"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,25),
		"existing_exact_shapes":unchanged,"unchanged_protected_columns":held_samples,"same_arm_asphalt_rays":new.local.same_arm_asphalt_rays,
		"old_caps_preserved":same_caps,"physical_caps":new.caps.size(),"max_floor_error_mm":new.local.max_floor_error_mm,"candidate_s_m":[496.,500.75],
		"changed_road_columns":excluded,"road_probe_columns":old.points.roads.size(),"access_probe_columns":old.points.reserved_access.size(),
		"baseline_snapshot_sha256":FileAccess.get_sha256(old_path),"candidate_snapshot_sha256":FileAccess.get_sha256(new_path)}))
	quit(int(not errors.is_empty()))
