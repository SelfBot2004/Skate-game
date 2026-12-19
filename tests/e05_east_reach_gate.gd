extends "res://tests/e01_customs_join_gate.gd"
const PATH:="res://examples/breakwater_r74/e05_east_reach/E05EastReachQA.tscn"
const OLD_HOLD=preload("res://examples/breakwater_r74/network_holds/network_road_holds.gd")
const WST=preload("res://examples/breakwater_r74/terrain/e02_wst15_join_trial.gd")
const SPAN:=Vector2(122.,177.5)
class OldRoad:
	extends "res://examples/breakwater_r74/terrain/e05_east_closed.gd"
	func _ready()->void:pass

func poly(verts:Variant)->Array:
	var out:Array=[]
	for p:Variant in verts:out.append([p.x,p.z] if p is Vector3 else [p.x,p.y])
	return out

func spec_bytes(cap:Dictionary)->PackedByteArray:
	var a:=cap.duplicate(true);a.erase("body")
	return var_to_bytes(a)

func peer_witness(grid:Dictionary)->Dictionary:
	var peer:=WST.new()
	peer.grid=grid
	peer.e02_spans.assign([Vector2(52.,145.)])
	peer.n02_half_width_m=3.65
	peer.n02_pave_half_m=5.61
	peer.n02_cut_half_m=6.26
	if not peer._e02_prepare():
		peer.free()
		return {}
	var src:=peer._e02_build(Vector2(52.,145.))
	if src.is_empty():
		peer.free()
		return {}
	var cuts:Array=[]
	for cut:Dictionary in src.cuts:cuts.append(poly(cut.verts))
	var guards:Array=[]
	for station:float in [52.16,144.84]:
		var v:=peer.e02_center_at(station)
		var n:=peer.e02_right_at(station)
		var d:=Vector2(-n.y,n.x)
		var xy:=Vector2(v.x,v.z)
		guards.append(poly([xy-n*6.31-d*.09,xy+n*6.31-d*.09,xy+n*6.31+d*.09,xy-n*6.31+d*.09]))
	peer.free()
	return {"formation":cuts,"caps":guards}

func run()->void:
	var src:=Node3D.new()
	var t0:=OldRoad.new()
	t0.grid=t0.load_json(t0.TERRAIN).grid
	t0.name="R74Terrain"
	t0.e05_west_installed=t0._e05_west_prepare()
	src.add_child(t0)
	var legacy:=OLD_HOLD.new()
	legacy.route="E05"
	legacy.native_prefix="e05_west"
	legacy.approved_spans.assign([Vector2(122.,155.25)])
	legacy.approved_cut_half=6.11
	src.add_child(legacy)
	root.add_child(src)
	for i in 5:await physics_frame
	var old:Dictionary=legacy.installed.get("E05Section01StartHold",{})
	check(not old.is_empty() and legacy.installed.size()==2,"original both legacy stops")
	var keep:=spec_bytes(old)
	src.queue_free()
	for i in 4:await physics_frame
	var scene:Node3D=load(PATH).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.reach_ready,"single surveyed reach native")
	if not t.reach_ready:
		print("E05_EAST_REACH ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var low:=scene.get_node("E05WestHolds")
	var high:=scene.get_node("E05EastReachHold")
	var start:Dictionary=low.installed.get("E05Section01StartHold",{})
	var end:Dictionary=high.installed.get("E05EastReachEndHold",{})
	check(low.closed_ready and high.closed_ready and low.installed.size()==1 and high.installed.size()==1,
		"only exact far west and new far east stops")
	check(not start.is_empty() and spec_bytes(start)==keep,"old PC50-side stop geometry byte-identical")
	check(not end.is_empty() and end.terminal==177.5 and t.e05_west_spans==[SPAN],"new reserved east closure fixed")
	var cap_polys:Array=[]
	var terminal_rays:=0
	for cap:Dictionary in [start,end]:
		if cap.is_empty():continue
		cap_polys.append(poly(cap.footprint))
		var h:=Vector2(-cap.axis.y,cap.axis.x)
		var capsule:=CapsuleShape3D.new()
		capsule.radius=.22
		capsule.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var at:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var centre:=Vector3(at.x,cap.bottom+.65,at.y)
			for dir:float in [-1.,1.]:
				var off:=Vector3(h.x,0.,h.y)*.75*dir
				var r:=ray(centre+off,centre-off)
				check(not r.is_empty() and r.collider==cap.body,["bidirectional cap panel",cap.id,u,dir])
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=capsule
				q.transform=Transform3D(Basis.IDENTITY,centre+off+Vector3.UP*.34)
				q.motion=-off*2.
				q.collision_mask=1
				var result:=root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,["bidirectional cap capsule",cap.id,u,dir])
				terminal_rays+=1
	var delta_max:=0.
	var floors:=0
	var single:=0
	for i in 441:
		var s:=lerpf(122.25,177.23,float(i)/440.)
		for u:float in [-3.71,-3.46,-2.3,-.21,0.,.31,1.43,2.3725,3.47,3.77]:
			var p:Vector3=t._e05_west_xyz(s,u,SPAN)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var dx:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(dx<=.008 and String(hit.collider.get_parent().name).begins_with("E05West"),
				["native carriageway and kerb support",s,u,dx])
			if is_finite(dx):delta_max=maxf(delta_max,dx)
			floors+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.065,p-Vector3.UP*.175,hit.rid).is_empty(),["one floor after replaced lips",s])
				single+=1
	for station:float in [174.37,174.375,174.38,174.51,174.529583333333,174.55,174.62,174.625,174.63]:
		for off:float in [-.008,0.,.008]:
			var p:Vector3=t._e05_west_xyz(station,off,SPAN)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			check(not hit.is_empty() and String(hit.collider.get_parent().name)=="E05WestCarriageway",
				["local exact centre-ray regression",station,off])
	for station:float in [155.25,158.25,170.5]:
		for u:float in [-2.5,0.,2.5]:
			var a:Vector3=t._e05_west_xyz(station-.65,u,SPAN)+Vector3.UP*.6
			var b:Vector3=t._e05_west_xyz(station+.65,u,SPAN)+Vector3.UP*.6
			check(ray(a,b).is_empty() and ray(b,a).is_empty(),["retired internal stop clear",station,u])
	var file:=OS.get_environment("E05_EAST_REACH_FOOTPRINT")
	if not file.is_empty():
		var cells:Array=[]
		var bridge:Array=[]
		var ext:Array=[]
		var pins:Array=t.reach_stations(SPAN)
		for i in t._e05_west_cuts.size():
			var p:=poly(t._e05_west_cuts[i].verts)
			cells.append(p)
			if pins[i]>=155.25 and pins[i+1]<=158.25:bridge.append(p)
			if pins[i]>=170.5 and pins[i+1]<=177.5:ext.append(p)
		var peer:=peer_witness(t.grid)
		check(not peer.is_empty(),"compiled untouched E02 WST source witness")
		var rec:=FileAccess.open(file,FileAccess.WRITE)
		check(rec!=null,"native merged road footprint export")
		if rec!=null:rec.store_string(JSON.stringify({"whole":cells,"bridge":bridge,"extension":ext,"caps":cap_polys,"e02_peer":peer}))
	print("E05_EAST_REACH ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,20),
		"new_hard_m":10.,"joined_hard_m":55.5,"floor_rays":floors,"single_ground_rays":single,
		"max_floor_delta_mm":delta_max*1000.,"cap_rays":terminal_rays,"cap_capsules":terminal_rays}))
	quit(int(not errors.is_empty()))
