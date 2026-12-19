extends SceneTree
## Closed geometry/footway/cap test. This is not a stock or device rider gate.
const SCENE := "res://examples/breakwater_r74/road_batch_followup/EastFollowupRoadsQA.tscn"
const STOCK_METRES := 584.75
const SITES := {
	"EastExtraE01Verge": {"from":146.25,"to":151.25,"width":7.3,"side":1.},
	"EastExtraE05WorkshopEast": {"from":97.75,"to":104.75,"width":7.0,"side":-1.},
}
const PAVEMENT_TOLERANCE := .008
var errors := []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, witness: Variant) -> void:
	checks += 1
	if not ok: errors.append(witness)

func ray(a: Vector3, b: Vector3) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func native_point(t: Node, name: String, s: float, u: float) -> Vector3:
	var c: Vector3 = t.batch_center_at(name,s)
	var n: Vector2 = t.batch_right_at(name,s)
	return Vector3(c.x+n.x*u,t.batch_surface_y(name,s,u),c.z+n.y*u)

func installed_cut_polygons(t: Node, row: Dictionary) -> Array:
	# The shared generator stores actual polygons in indexed cells rather
	# than in its render parts. Resolve each surveyed ribbon quad back to
	# that live index, checking all four actual emitted positions.
	var output := []
	var span := Vector2(row.start_m,row.end_m)
	var stations: Array = t._batch_stations(row,span)
	for i in range(1,stations.size()):
		var a: float = stations[i-1]
		var b: float = stations[i]
		var u: float = t._batch_cut(row,1.)
		var v: float = -t._batch_cut(row,-1.)
		var expected: Array = [t._batch_xyz(row,a,u,span),t._batch_xyz(row,a,v,span),
			t._batch_xyz(row,b,v,span),t._batch_xyz(row,b,u,span)]
		var bounds: Rect2 = t._poly_box(expected)
		var found := false
		for tile: Vector2i in t._batch_cells(bounds):
			for cut: Dictionary in t._batch_bins.get(tile,[]):
				if cut.verts.size()==4 and expected.all(func(p: Vector3):return p in cut.verts):
					var polygon := []
					for p: Vector3 in cut.verts: polygon.append([p.x,p.z])
					output.append(polygon)
					found = true
					break
			if found: break
		check(found,["actual cut index missing expected quad",row.id,a,b])
	return output

func run() -> void:
	var scene: Node3D = (load(SCENE) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 34: await physics_frame
	var t := scene.get_node("R74Terrain")
	var hs := scene.get_node("RoadBatchHolds")
	check(t.batch_rejected.is_empty(),["native rejected",t.batch_rejected])
	check(t.road_rows.size()==36 and is_equal_approx(float(t.stats.get("batch_length_m",0.)),STOCK_METRES+12.),
		["native total",t.road_rows.size(),t.stats.get("batch_length_m",0.)])
	check(hs.closed_ready and hs.installed.size()==72,["existing and added caps",hs.installed.size()])
	var rows := {}
	for id: String in SITES:
		var expected: Dictionary = SITES[id]
		var key: int = t.road_rows.find_custom(func(r: Dictionary):return r.id==id)
		check(key>=0,["span missing",id])
		if key<0: continue
		var rr: Dictionary = t.road_rows[key]
		var from: float = expected.from
		var to: float = expected.to
		var w: float = expected.width*.5
		var side: float = expected.side
		check(is_equal_approx(float(rr.start_m),from) and is_equal_approx(float(rr.end_m),to)
			and is_equal_approx(float(rr.width_m),w*2.),["approved shape disagrees",id])
		var geometry: Dictionary = {"hard_s_m":[from,to],"cut":[],"caps":[],"floor_rays":0,"cap_rays":0,
			"longitudinal_gap_controls":0,"max_floor_delta_mm":0.}
		geometry.cut = installed_cut_polygons(t,rr)
		check(not geometry.cut.is_empty(),["no formation faces",id])
		var num := ceili((to-from-1.)/.20)
		for j in num+1:
			var s := lerpf(from+.50,to-.50,float(j)/num)
			for u: float in [-w*.90,-w*.53,0.,w*.53,w*.90,side*(w+.25),side*(w+1.06),side*(w+1.89)]:
				var p := native_point(t,id,s,u)
				var h := ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
				var path := String(h.collider.get_parent().name) if not h.is_empty() else ""
				var d := absf(h.position.y-p.y) if not h.is_empty() else INF
				check(path.begins_with(id) and d<=PAVEMENT_TOLERANCE,["floor",id,s,u,path,d])
				if is_finite(d): geometry.max_floor_delta_mm=maxf(geometry.max_floor_delta_mm,d*1000.)
				geometry.floor_rays += 1
		for end_kind: String in ["StartHold","EndHold"]:
			var spec: Dictionary = hs.installed.get(id+end_kind,{})
			check(not spec.is_empty(),["missing approved cap",id,end_kind])
			if spec.is_empty(): continue
			var footprint := []
			for corner: Vector2 in spec.footprint: footprint.append([corner.x,corner.y])
			geometry.caps.append(footprint)
			var p2: Vector2 = spec.xz
			var n: Vector2 = spec.axis
			var tangent := Vector2(n.y,-n.x)
			for lateral: float in [-.465,-.36,-.24,-.12,0.,.12,.24,.36,.465]:
				var q: Vector2 = p2+n*float(spec.width)*lateral
				var p := Vector3(q.x,spec.bottom+.60,q.y)
				for d: float in [-1.,1.]:
					var shift := Vector3(tangent.x*d,0.,tangent.y*d)*.28
					var hit := ray(p+shift,p-shift)
					check(not hit.is_empty() and hit.collider==spec.body,["solid two-sided cap",id,end_kind,lateral,d])
					geometry.cap_rays += 1
			var beyond: float = spec.terminal+spec.outward*1.38
			for u: float in [-w*.80,0.,w*.80]:
				var at := native_point(t,id,beyond,u)
				var h := ray(at+Vector3.UP*.21,at-Vector3.UP*.21)
				check(not h.is_empty() and not String(h.collider.get_parent().name).begins_with(id),["no extension past formation",id,beyond,u])
				geometry.longitudinal_gap_controls += 1
		rows[id] = geometry
	var out := OS.get_environment("EAST_EXTRA_EXPORT")
	if not out.is_empty():
		var file := FileAccess.open(out,FileAccess.WRITE)
		check(file!=null,"native export opened")
		if file!=null:
			var previous := {"native_cuts":{},"caps":{}}
			for road: Dictionary in t.road_rows:
				var old_id: String = road.id
				if old_id in SITES: continue
				previous.native_cuts[old_id] = installed_cut_polygons(t,road)
			for old_cap: Dictionary in hs.installed.values():
				if old_cap.span_id in SITES: continue
				var polygon := []
				for p: Vector2 in old_cap.footprint: polygon.append([p.x,p.y])
				previous.caps[old_cap.id] = polygon
			file.store_string(JSON.stringify({"candidate":rows,"prior_batch":previous}))
	var result := {}
	for id: String in rows:
		var r: Dictionary = rows[id].duplicate()
		r.erase("cut")
		r.erase("caps")
		result[id]=r
	print("EAST_EXTRA_ROADS ",JSON.stringify({"checks":checks,"errors":errors,"metres":t.stats.batch_length_m,
		"caps":hs.installed.size(),"native":result}))
	quit(int(not errors.is_empty()))
