extends SceneTree
## Capture unchanged terrain and original named holds around the unbuilt N02 gap.
const HOST := "res://examples/breakwater_r74/road_batch/NorthServiceRoadBatchQA.tscn"
const LEAF := ["NorthServiceN02S34750", "NorthServiceN02S37800"]
const CASES := [355.25, 367.50, 368.75, 370.75, 372.75, 374.00, 378.00]
var issues: Array = []

func _initialize() -> void: run.call_deferred()
func ck(ok: bool, label: Variant) -> void:
	if not ok: issues.append(label)
func v2(v: Vector2) -> Array: return [v.x,v.y]
func v3(v: Vector3) -> Array: return [v.x,v.y,v.z]
func query(world: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array[RID]=[]) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))

func run() -> void:
	var output := OS.get_environment("N02_INBOARD_SOURCE_OUT")
	if not output.begins_with("/tmp/") or FileAccess.file_exists(output):
		quit(2)
		return
	var host := (load(HOST) as PackedScene).instantiate() as Node3D
	root.add_child(host)
	for n in 36: await physics_frame
	var t := host.get_node("R74Terrain")
	var holds := host.get_node("RoadBatchHolds")
	var world := host.get_world_3d().direct_space_state
	ck(t.batch_rejected.is_empty() and is_equal_approx(float(t.stats.get("batch_length_m",0)),615.25),"original 615.25m host")
	ck(holds.closed_ready and holds.installed.size()==2*t.road_rows.size(),"all original lane barriers")
	var exclusions: Array[RID] = []
	var ids: Array = holds.installed.keys()
	ids.sort()
	for id in ids:
		var cap: StaticBody3D = holds.installed[id].body
		exclusions.append(cap.get_rid())
	var cap_rows: Dictionary = {}
	var control_rows: Array = []
	for i in LEAF.size():
		var id: String = LEAF[i]
		for suffix: String in ["StartHold","EndHold"]:
			var key := id+suffix
			var spec: Dictionary = holds.installed[key]
			var axis: Vector2 = spec.axis
			var perp := Vector3(-axis.y,0,axis.x)*.27
			var footprints: Array = []
			for p: Vector2 in spec.footprint: footprints.append(v2(p))
			var cap_hits := 0
			for f in [-.42,-.2,0.,.2,.42]:
				var p: Vector2 = spec.xz+axis*float(spec.width)*f
				var q := Vector3(p.x,float(spec.bottom)+.60,p.y)
				for sign in [-1.,1.]:
					var h := query(world,q+perp*sign,q-perp*sign)
					var ok: bool = not h.is_empty() and h.collider==spec.body
					ck(ok,["original physical hold",key,f,sign])
					cap_hits += int(ok)
			cap_rows[key] = {"station":spec.station,"terminal":spec.terminal,"footprint_xz":footprints,
				"position_xz":v2(spec.xz),"axis_xz":v2(axis),"width":spec.width,"bottom":spec.bottom,"physical_rays":cap_hits}
		var s := 354.72 if i==0 else 378.53
		for off in [-3.56,-1.8,0.,1.8,3.56]:
			var p: Vector2 = t._batch_xz(t._batch_by_id[id],s,off)
			var y: float = t.batch_surface_y(id,s,off)
			var h := query(world,Vector3(p.x,y+.24,p.y),Vector3(p.x,y-.24,p.y),exclusions)
			ck(not h.is_empty() and h.collider.get_parent().name==id+"Carriageway",["old asphalt on each side",id,off])
			if not h.is_empty(): control_rows.append({"station":s,"offset":off,"native_xyz":v3(h.position),"owner":str(h.collider.get_parent().name)})
	var source: Dictionary = t._batch_by_id[LEAF[0]]
	var columns: Array = []
	var roi: Rect2
	for s: float in CASES:
		var center: Vector3 = t._batch_center(source,s)
		var ax: Vector2 = t._batch_right(source,s)
		if s==367.50: roi=Rect2(Vector2(center.x,center.z),Vector2.ZERO).grow(8.)
		if s==374.00: roi=roi.expand(Vector2(center.x,center.z)).grow(2.)
		var cells: Array = []
		for off in [-6.26,-5.5,-3.65,-1.9,0.,1.9,3.65,3.81,3.85]:
			var p: Vector2 = t._batch_xz(source,s,off)
			var y: float = t.macro_y(p)
			var h := query(world,Vector3(p.x,y+.40,p.y),Vector3(p.x,y-.40,p.y),exclusions)
			ck(not h.is_empty(),["native floor column",s,off])
			if h.is_empty(): continue
			var owner := str(h.collider.name)
			if owner=="Collision": owner=str(h.collider.get_parent().name)
			cells.append({"u":off,"native_xyz":v3(h.position),"normal":v3(h.normal),"owner":owner,"raster_y":y})
		columns.append({"s":s,"centre_xyz":v3(center),"positive_xz":v2(ax),"columns":cells})
	var originals: Array = host.find_children("MacroFormationCollision","StaticBody3D",true,false)
	ck(originals.size()==1,"only the original macro body")
	var faces: Array = []
	if originals.size()==1:
		var cs := originals[0].get_child(0) as CollisionShape3D
		var xyz := (cs.shape as ConcavePolygonShape3D).get_faces()
		for i in range(0,xyz.size(),3):
			var a := cs.global_transform*xyz[i]
			var b := cs.global_transform*xyz[i+1]
			var c := cs.global_transform*xyz[i+2]
			var bound := Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z))
			if roi.intersects(bound,true): faces.append([i/3,v3(a),v3(b),v3(c)])
	ck(not faces.is_empty(),"actual native macro triangles")
	var tested := {"host":HOST,"scope":"unchanged native N02 source; no candidate construction",
		"engine":Engine.get_version_info().string,"hz":Engine.physics_ticks_per_second,"all_old_cap_ids":ids,
		"named_old_caps":cap_rows,"legacy_asphalt":control_rows,"columns_by_station":columns,"native_macro_faces":faces,
		"macro_capture_bounds_xz":[v2(roi.position),v2(roi.end)],"errors":issues}
	var file := FileAccess.open(output,FileAccess.WRITE)
	if file==null:
		quit(3)
		return
	file.store_string(JSON.stringify(tested))
	file.close()
	print("N02_INBOARD_CAPTURE ",JSON.stringify({"errors":issues,"faces":faces.size(),"old_caps":ids.size(),
		"original_cap_rays":40,"columns":columns.size()}))
	quit(int(not issues.is_empty()))
