extends "res://tests/breakwater_premade_asset_pass.gd"
const OLD := "res://examples/breakwater_r74/n03_arm_reaches/N03ArmReachesQA.tscn"
const NEW := "res://examples/breakwater_r74/n03_early_link/N03EarlyLinkQA.tscn"
const ARMS := [0]
const NEW_START := [31.]
const OLD_START := [41.5]
const PILOT_END := 39.

func load_fixture(path:String)->Node3D:
	var fixture:Node3D=(load(path) as PackedScene).instantiate()
	root.add_child(fixture)
	return fixture

func coordinates(pol:Variant)->Array:
	var row:Array=[]
	for v:Vector3 in pol:row.append([v.x,v.z])
	return row

func captures(t:Node,h:Node)->Dictionary:
	var cuts:Array=[]
	var caps:Dictionary={}
	for cut:Dictionary in t._closed_cuts:
		cuts.append(coordinates(cut.verts))
	for id:String in h.installed:
		var rec:Dictionary=h.installed[id]
		var corners:Array=[]
		for p:Vector2 in rec.footprint:corners.append([p.x,p.y])
		caps[id]=corners
	return {"cuts":cuts,"caps":caps}

func around(t:Node,s:float,u:float,y:float)->Vector3:
	var c:Vector3=t.n03_center_at(s)
	var r:Vector2=t.n03_right_at(s)
	return Vector3(c.x+r.x*u,y,c.z+r.y*u)

func run()->void:
	var old:=load_fixture(OLD)
	for i in range(6):await physics_frame
	var ot:=old.get_node("R74Terrain")
	var oh:=old.get_node("NetworkRoadHolds")
	check(ot.n03_installed and oh.closed_ready,"original closed roads and ten caps mounted")
	if not oh.closed_ready:
		print("N03_EARLY_LINK "+JSON.stringify({"errors":errors})); quit(1); return
	var before:=geometry(old)
	var pre:=captures(ot,oh)
	var old_spans:Array[Vector2]=ot.n03_spans.duplicate()
	var controls:=probes()
	var old_floors:=cast_columns(old,controls)
	old.free()
	for i in range(3):await physics_frame
	var cand:=load_fixture(NEW)
	for i in range(6):await physics_frame
	var t:=cand.get_node("R74Terrain")
	var h:=cand.get_node("NetworkRoadHolds")
	check(t.n03_installed and t.e02_installed and h.closed_ready and h.installed.size()==10,"candidate same isolated ten ends")
	if not h.closed_ready:
		print("N03_EARLY_LINK "+JSON.stringify({"errors":errors})); quit(1); return
	var after:=geometry(cand)
	var exact_count:=0
	var affected_prefixes:=["R74Terrain/N03Arm1",
		"R74Terrain/MacroFormationCollision","NetworkRoadHolds/N03Section01StartHold"]
	for key:String in before:
		if affected_prefixes.any(func(prefix:String)->bool:return key.begins_with(prefix)):
			continue
		var ok:bool=after.has(key) and before[key]==after[key]
		check(ok,["unrelated collision shape remains exact",key])
		exact_count+=int(ok)
	check(before.size()==after.size(),"original collider count retained")
	var projected_flags:=0
	var now:=cast_columns(cand,controls)
	for kind:String in controls:
		for i in range(controls[kind].size()):
			var q:Vector2=controls[kind][i]
			var delta_zone:=false
			# Keep every registered crossing and junction column in the comparator.
			if kind=="roads":
				for k in range(1):
					for j in range(81):
						var s:=lerpf(NEW_START[k]-1.25,OLD_START[k],float(j)/80.)
						var p:Vector3=t.n03_center_at(s)
						var n:Vector2=t.n03_right_at(s)
						var d:=q-Vector2(p.x,p.z)
						if absf(d.dot(n))<6.27 and absf(d.cross(n))<.23:
							delta_zone=true;break
					if delta_zone:break
			if delta_zone:continue
			var a:Array=old_floors[kind][i]
			var b:Array=now[kind][i]
			var ok:bool=a.size()==b.size() and (a.is_empty() or (a[0]==b[0] and absf(a[1]-b[1])<=.00020))
			check(ok,["protected floor unchanged",kind,q,a,b])
			projected_flags+=int(ok)
	var world:=cand.get_world_3d().direct_space_state
	var floor_rays:=0
	var cap_rays:=0
	var passed_cap_rays:=0
	var segments:Array=[]
	var addition:=0.
	var internal_clear:=0.
	var max_err:=0.
	for k in range(1):
		var arm:int=ARMS[k]
		var start:float=NEW_START[k]
		var end:float=OLD_START[k]
		var actual_new:Vector2=t.n03_spans[arm]
		var actual_old:Vector2=old_spans[arm]
		check(actual_new.x==start and actual_old.x==end and actual_new.y==actual_old.y,
			["exact measured extension retaining old far terminal",actual_new,actual_old])
		segments.append({"new_s_m":[PILOT_END,actual_old.x],"new_metres":actual_old.x-PILOT_END})
		addition+=actual_old.x-PILOT_END
		for j in range(71):
			var s:=lerpf(start+.025,end-.025,(j+.37)/71.)
			for u:float in [-5.1,-3.60,-2.4,-.685,.107,1.13,3.19,5.49]:
				var y:float=t.n03_surface_y(s,u)
				var p:=around(t,s,u,y)
				var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.20,p-Vector3.UP*.20,1)
				var hit:=world.intersect_ray(ray)
				var ok:bool=not hit.is_empty() and str(hit.collider.get_parent().name).begins_with("N03Arm%d" % (arm+1))
				check(ok,["exact road/support owner",s,u])
				if not ok:continue
				var dy:=absf(hit.position.y-y)
				max_err=maxf(max_err,dy)
				check(dy<=.006,["road within 6 mm",s,u,dy])
				ray.exclude=[hit.rid]
				check(world.intersect_ray(ray).is_empty(),["no duplicate floor",s,u])
				floor_rays+=1
		for side:String in ["Start","End"]:
			var end_id:="N03Section%02d%sHold"%[arm+1,side]
			var cap:Dictionary=h.installed[end_id]
			check(absf(cap.terminal-(start if side=="Start" else actual_new.y))<.00001,["exact outside barrier chainage",end_id])
			var station:float=cap.station
			var med:float=cap.bottom+.80
			for u:float in [-5.7,-3.,0.,3.,5.7]:
				for sign_dir:float in [-1.,1.]:
					var ray:=PhysicsRayQueryParameters3D.create(around(t,station+sign_dir*.51,u,med),around(t,station-sign_dir*.51,u,med),1)
					var hit:=world.intersect_ray(ray)
					var stopped:bool=not hit.is_empty() and hit.collider==cap.body
					check(stopped,["physical stopped rays",end_id,u,sign_dir])
					passed_cap_rays+=int(stopped)
					cap_rays+=1
		for u:float in [-5.49,-3.,0.,3.,5.49]:
			var y:float=t.n03_surface_y(PILOT_END,u)+.80
			for sign_dir:float in [-1.,1.]:
				var ray:=PhysicsRayQueryParameters3D.create(around(t,PILOT_END-1.,u,y),around(t,end+1.,u,y),1)
				if sign_dir<0.:
					var tmp:=ray.from
					ray.from=ray.to
					ray.to=tmp
				var clear:=world.intersect_ray(ray).is_empty()
				check(clear,["former internal approaches no longer blocked",u,sign_dir])
				internal_clear+=int(clear)
	var fp:=OS.get_environment("N03_EARLY_LINK_FOOTPRINT")
	if fp!="":
		var file:=FileAccess.open(fp,FileAccess.WRITE)
		check(file!=null,"required footprint export writable")
		if file!=null:file.store_string(JSON.stringify({"old":pre,"new":captures(t,h)}))
	var evidence:={"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,40),
		"segments":segments,"new_metres":addition,"floor_rays":floor_rays,
		"maximum_floor_error_mm":max_err*1000.,
		"physical_caps":{"closed":passed_cap_rays==cap_rays and cap_rays==20,"stops":passed_cap_rays,"rays":cap_rays},
		"internal_clearance_rays":internal_clear,"unrelated_exact_colliders":exact_count,"protected_floor_columns":projected_flags}
	print("N03_EARLY_LINK "+JSON.stringify(evidence))
	quit(int(not errors.is_empty()))
