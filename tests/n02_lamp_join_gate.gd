extends "res://tests/n02_east_independent_native_gate.gd"
## Compares the actual loaded Godot scenes, not profile-only arithmetic.
const JOINED := "res://examples/breakwater_r74/n02_join/N02LampJoinQA.tscn"
const OUTER := ["N02P75WestOuterHold","N02P75WestJ05Hold","N02P75EastJ05Hold","N02EastEastEndStop"]
const DISPLACED := ["N02P75EastOuterHold","N02EastWestEndStop"]
const DENSITY := [-4.40,-3.9,-3.55,-2.61,-1.25,-.16,.16,1.25,2.61,3.55,3.9,5.10]

func guard_set(world: Node) -> Dictionary:
	var keep := {}
	for group: String in ["P75ApproachHolds","N02EastRoadHolds"]:
		for id in world.get_node(group).installed:
			var entry:Dictionary=world.get_node(group).installed[id]
			keep[id] = {"s":entry.station,"footprint":entry.footprint}
	return keep

func stable_probes(t:Node3D) -> PackedVector2Array:
	var out:=PackedVector2Array()
	for s:float in [220.7,224.,230.,237.2,247.,258.,265.1,271.,277.5,278.5,289.75,291.1,300.,310.,325.,340.]:
		for u:float in [-7.25,-6.35,-5.42,-3.51,-2.27,-1.17,.12,1.49,2.8,3.51,5.44,6.35,7.25]:
			out.append(t._n02_xz(s,u))
	for s:float in [280.23,282.13,283.94,285.8,287.7]:
		for u:float in [-10.5,-8.1,-7.13,7.12,8.07,10.5]:
			out.append(t._n02_xz(s,u))
	return out

func cut_rings(t:Node3D) -> Array:
	var rings:Array=[]
	for key:String in ["_p75_road_cuts","_n02_east_cuts"]:
		for row in t.get(key):
			var ring:Array=[]
			for p:Vector3 in row.verts: ring.append([p.x,p.z])
			rings.append(ring)
	return rings

func _run() -> void:
	var smoke := "--smoke" in OS.get_cmdline_user_args()
	var old_guards:Dictionary={}
	var old_cuts:Array=[]
	var witnesses := PackedVector2Array()
	var exact_support:Array=[]
	if not smoke:
		var before:=view("BreakwaterR74N02EastQA.tscn")
		if before==null: quit(2); return
		await settle()
		var terrain := before.get_node("R74Terrain") as Node3D
		ck(terrain.n02_east_installed and terrain.p75_road_installed,"loaded original approaches")
		witnesses=stable_probes(terrain)
		exact_support=snapshot(witnesses)
		old_guards=guard_set(before)
		old_cuts=cut_rings(terrain)
		before.queue_free()
		await settle()
	var after:=view(JOINED)
	if after==null: quit(2); return
	await settle()
	var t := after.get_node("R74Terrain") as Node3D
	ck(t.n02_east_installed and t.p75_road_installed,"both replacement approaches installed")
	var new_guards:=guard_set(after)
	ck(new_guards.size()==4,["exactly four retained caps",new_guards])
	for id:String in OUTER:
		ck(new_guards.has(id),["retained",id])
		if not smoke: ck(old_guards.get(id)==new_guards.get(id),["unchanged geometry",id])
	for id:String in DISPLACED:
		ck(not new_guards.has(id) and after.find_child(id,true,false)==null,["internal-only cap removed",id])
	if not smoke:compare(witnesses,exact_support)
	var close_sec := [279.724,279.93,280.13,280.999,281.245,281.255,282.312,283.989,284.011,285.603,286.745,286.755,287.917,288.15,288.77]
	for i in range(64):
		close_sec.append(280.018+float(i)*.125)
	var stats_bounds := [INF,-INF]
	var samples:=0
	for station:float in close_sec:
		var expected_prefix:="P75RoadEast" if station<284. else "N02East"
		for u:float in DENSITY:
			var xz:Vector2=t._n02_xz(station,u)
			var floor := rays(xz)
			samples+=1
			ck(floor.size()==1,["single road support",station,u,floor])
			if floor.is_empty():continue
			var top:Dictionary=floor[0]
			var accuracy:float=absf(top.y-t.joined_surface_at(station,u))
			max_plane_error=maxf(max_plane_error,accuracy)
			ck(String(top.owner).begins_with(expected_prefix),["strip owner",station,u,top.owner])
			ck(accuracy<.003,["surface analytic delta",station,u,accuracy])
			if absf(u)<3.55:
				ck(top.normal.y>.995,["road normal",station,u,top.normal])
				stats_bounds[0]=minf(stats_bounds[0],top.y)
				stats_bounds[1]=maxf(stats_bounds[1],top.y)
	var w_step := true
	for u:float in [-4.25,-3.1,-1.41,0.,1.41,3.1,3.96]:
		var lo:=rays(t._n02_xz(283.996,u))
		var hi:=rays(t._n02_xz(284.004,u))
		var diff := absf(lo[0].y-hi[0].y) if lo.size()==1 and hi.size()==1 else INF
		w_step = w_step and diff<.001
	ck(w_step,"<1 mm at seven actual cross-section points around shared edge")
	for id:String in OUTER:
		if not new_guards.has(id):continue
		var s:float=new_guards[id].s
		var c:Vector3=t.n02_center_at(s)
		var n:Vector2=t.n02_right_at(s)
		var axis:=Vector3(-n.y,0,n.x)
		for offset:float in [-5.1,-3.4,0.,3.4,5.1]:
			var p:=c+Vector3(n.x,0,n.y)*offset+Vector3.UP*.55
			for direction:float in [-1.,1.]:
				var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p+axis*direction*.35,p-axis*direction*.35,1))
				ck(not hit.is_empty() and label(hit.collider)==id,["retained physical barrier",id,offset,direction])
	var art:=after.get_node("N02EastUtilityArt")
	ck(art.pieces >= 12 and after.get_node("N02EastHeldLamp").installed,"east utility art and original lamp still mounted")
	var result:={"checks":checks,"failed":fail,"issues":bad,"mode":"smoke" if smoke else "paired_native","sampled_join_columns":samples,"max_plane_error_mm":max_plane_error*1000.,"stable_outside":report,"retained_caps":new_guards.keys()}
	var export_path:=OS.get_environment("N02_JOIN_RINGS")
	if not export_path.is_empty():
		var output:=FileAccess.open(export_path,FileAccess.WRITE)
		output.store_string(JSON.stringify({"before":old_cuts,"after":cut_rings(t)}))
	print("N02_LAMP_JOIN ",JSON.stringify(result))
	quit(0 if fail==0 else 1)
