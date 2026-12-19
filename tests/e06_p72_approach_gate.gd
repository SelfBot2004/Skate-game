extends "res://tests/e01_customs_join_gate.gd"
const E06_ENTRY:="res://examples/breakwater_r74/e06_p72_approach/E06P72ApproachQA.tscn"
const OLD_HOLD=preload("res://examples/breakwater_r74/network_holds/network_road_holds.gd")
const OLD_SPAN:=Vector2(9.75,36.5)
const NEW_SPAN:=Vector2(9.75,45.5)
class Source:
	extends "res://examples/breakwater_r74/terrain/e06_workshop_closed.gd"
	func _ready()->void:pass

func outline(verts:Variant)->Array:
	var p:Array=[]
	for v:Variant in verts:p.append([v.x,v.z] if v is Vector3 else [v.x,v.y])
	return p

func signature(cap:Dictionary)->PackedByteArray:
	var p:=cap.duplicate(true)
	p.erase("body")
	return var_to_bytes(p)

func run()->void:
	var shell:=Node3D.new()
	var t0:=Source.new()
	t0.grid=t0.load_json(t0.TERRAIN).grid
	t0.name="R74Terrain"
	t0.r401_central_spans.assign([OLD_SPAN])
	t0.r401_central_installed=t0._r401_central_prepare()
	shell.add_child(t0)
	var original:=OLD_HOLD.new()
	original.route="E06"
	original.native_prefix="r401_central"
	original.approved_spans.assign([OLD_SPAN])
	original.approved_cut_half=5.36
	shell.add_child(original)
	root.add_child(shell)
	for i in 5:await physics_frame
	var expected:Dictionary=original.installed.get("E06Section01StartHold",{})
	check(not expected.is_empty() and original.installed.size()==2,"original west and east physical closures")
	var old_sig:=signature(expected)
	shell.queue_free()
	for i in 4:await physics_frame
	var scene:Node3D=load(E06_ENTRY).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.extension_ready,"native extended, continuous owner and exact guard inputs")
	if not t.extension_ready:
		print("E06_P72 ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var older:=scene.get_node("R401CentralHolds")
	var newer:=scene.get_node("P72ApproachFarHold")
	var old:Dictionary=older.installed.get("E06Section01StartHold",{})
	var fresh:Dictionary=newer.installed.get("E06P72ApproachEndHold",{})
	check(not old.is_empty() and signature(old)==old_sig,"old far west physical cap exact")
	check(older.closed_ready and newer.closed_ready and older.installed.size()==1 and newer.installed.size()==1,
		"old inside cap removed and new terminal held")
	check(t.r401_central_spans==[NEW_SPAN] and is_equal_approx(float(t.stats.e06_p72_closed_span_m),35.75),
		"exact approved lengths and no additional roadway")
	var cap_outlines:Array=[]
	var rays:=0
	for cap:Dictionary in [old,fresh]:
		if cap.is_empty():continue
		cap_outlines.append(outline(cap.footprint))
		var d:=Vector2(-cap.axis.y,cap.axis.x)
		var shape:=CapsuleShape3D.new()
		shape.radius=.22
		shape.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var p:=Vector3(xy.x,cap.bottom+.65,xy.y)
			for direction:float in [-1.,1.]:
				var off:=Vector3(d.x,0.,d.y)*.75*direction
				var hit:=ray(p+off,p-off)
				check(not hit.is_empty() and hit.collider==cap.body,["bidirectional cap",cap.id,u,direction])
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=shape
				q.transform=Transform3D(Basis.IDENTITY,p+off+Vector3.UP*.34)
				q.motion=-off*2.
				q.collision_mask=1
				var swept:=root.world_3d.direct_space_state.cast_motion(q)
				check(swept.size()==2 and swept[0]>.0 and swept[1]<1.,
					["bidirectional cap capsule",cap.id,u,direction,swept])
				rays+=1
	var max_delta:=0.
	var floors:=0
	var duplicate:=0
	for i in 331:
		var s:=lerpf(10.02,45.24,float(i)/330.)
		for u:float in [-4.57,-3.85,-3.57,-2.61,-1.37,-.23,0.,.24,1.38,2.65,2.98]:
			var p:Vector3=t._r401_central_xyz(s,u,NEW_SPAN)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var delta:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(delta<=.008 and String(hit.collider.get_parent().name).begins_with("E06Workshop"),
				["continuous native E06 road/retained footway",s,u,delta])
			if is_finite(delta):max_delta=maxf(max_delta,delta)
			floors+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.07,p-Vector3.UP*.17,hit.rid).is_empty(),["one live road substrate",s])
				duplicate+=1
	for u:float in [-2.25,-1.,0.,1.,2.25]:
		var a:Vector3=t._r401_central_xyz(35.9,u,NEW_SPAN)+Vector3.UP*.65
		var b:Vector3=t._r401_central_xyz(37.1,u,NEW_SPAN)+Vector3.UP*.65
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["former interior stop absent",u])
	var furniture:=scene.get_node("ServiceVergeFurniture")
	check(furniture.get_child_count()>0,"existing E06 walkway lamps/castings remain")
	var file:=OS.get_environment("E06_P72_FOOTPRINT")
	if not file.is_empty():
		var whole:Array=[]
		var new:Array=[]
		var stations:Array=t._r401_central_stations(NEW_SPAN)
		for i in t._r401_central_cuts.size():
			var p:=outline(t._r401_central_cuts[i].verts)
			whole.append(p)
			if stations[i]>=36.5 and stations[i+1]<=45.5:new.append(p)
		var out:=FileAccess.open(file,FileAccess.WRITE)
		check(out!=null,"exact native footprint writable")
		if out!=null:out.store_string(JSON.stringify({"whole":whole,"new":new,"cap":cap_outlines}))
	print("E06_P72 ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,20),
		"new_hard_m":9.,"joined_hard_m":35.75,"floor_rays":floors,"no_duplicate_ground_rays":duplicate,
		"max_floor_delta_mm":max_delta*1000.,"cap_rays":rays,"cap_capsules":rays}))
	quit(int(not errors.is_empty()))
