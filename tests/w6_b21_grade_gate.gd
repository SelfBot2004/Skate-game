extends SceneTree

const ENTRY := "res://examples/breakwater_r74/w6_b21_grade/W6B21GradeTransitionQA.tscn"
const ORIGINAL_HASH := "a46c8b34878683451fde392751ea3ef5651d9b726c743e00cfd8932c975d3942"

var checks := 0
var errors: Array = []

func _initialize() -> void:
	run.call_deferred()

func require(ok: bool, witness: Variant) -> void:
	checks += 1
	if not ok: errors.append(witness)

func ray(a: Vector3, b: Vector3, except: RID = RID()) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1)
	query.hit_back_faces = false
	if except.is_valid(): query.exclude = [except]
	return root.world_3d.direct_space_state.intersect_ray(query)

func run() -> void:
	var scene: Node3D = load(ENTRY).instantiate()
	root.add_child(scene)
	for _i in 36: await physics_frame
	var terrain := scene.get_node("R74Terrain")
	var holds := scene.get_node("EastFootwayHolds")
	var road_holds := scene.get_node("RoadBatchHolds")
	require(terrain.walk_rows.size()==3 and terrain.walk_rejected.is_empty(), terrain.walk_rejected)
	require(holds.closed_ready and holds.installed.size()==6 and road_holds.closed_ready and road_holds.installed.size()==82, "six footway and 82 road holds")
	if not terrain.walk_rows.has("B21WorkshopMiddle"):
		print("W6_B21_GRADE ", JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var r: Dictionary = terrain.walk_rows.B21WorkshopMiddle
	var max_y_error := 0.
	var max_grade := 0.
	var max_crossfall := 0.
	var points := 0
	var recent: Array[Vector3] = []
	for i in 81:
		var station := lerpf(37.76, 41.72, i/80.)
		var today: Array[Vector3] = []
		for u: float in [-.91,-.53,.01,.47,.90]:
			var p: Vector3 = terrain.walk_point(r, station, u)
			var h := ray(p+Vector3.UP*.05, p-Vector3.UP*.04)
			var top := not h.is_empty() and String(h.collider.get_parent().name) == "B21WorkshopMiddlePavement"
			require(top, ["native ramp support", station, u])
			if not top: continue
			var err := absf(h.position.y-p.y)
			max_y_error=maxf(max_y_error,err)
			require(err<.001, ["grade profile Y",station,u,err])
			var second := ray(p+Vector3.UP*.05,p-Vector3.UP*.12,h.rid)
			require(second.is_empty(),["second collider under transition",station,u])
			today.append(h.position)
			points+=1
		if today.size()==5:
			var crossfall := absf(today[4].y-today[0].y)/1.81
			max_crossfall=maxf(max_crossfall,crossfall)
			require(crossfall<.025,["crossfall",station,crossfall])
			if recent.size()==5:
				for l in 5:
					var g := absf(today[l].y-recent[l].y)/.0495
					max_grade=maxf(max_grade,g)
					require(g<.05,["longitudinal grade",station,l,g])
		recent=today
	var raised := []
	for station: float in [37.76,39.75,41.70]:
		var p: Vector3=terrain.walk_point(r,station,1.095)
		var q: Vector3=terrain.walk_point(r,station,1.145)
		var a:=ray(p+Vector3.UP*.06,p-Vector3.UP*.045)
		var b:=ray(q+Vector3.UP*.06,q-Vector3.UP*.045)
		var delta: float = a.position.y-b.position.y if not a.is_empty() and not b.is_empty() else INF
		raised.append(delta*1000.)
	require(raised[0]>.06*1000. and raised[1]>22. and raised[1]<65. and absf(raised[2])<1., ["raised, lowered and flush kerb measured",raised])
	var cols := 0
	var foot: Dictionary = {}
	for id: String in terrain.walk_rows:
		var row: Dictionary=terrain.walk_rows[id]
		var cut:= []
		var caps:= []
		for data: Dictionary in row.cuts:
			var poly:= []
			for pt: Vector3 in data.verts: poly.append([pt.x,pt.z])
			cut.append(poly)
		for key: String in [id+"StartHold",id+"EndHold"]:
			var cap: Dictionary=holds.installed.get(key,{})
			require(not cap.is_empty(),["cap exists",key])
			if cap.is_empty(): continue
			var poly:= []
			for pt: Vector2 in cap.footprint: poly.append([pt.x,pt.y])
			caps.append(poly)
			var axis: Vector2=cap.axis
			var along:=Vector3(axis.y,0.,-axis.x)*.33
			for side: float in [-.42,-.22,0.,.22,.42]:
				var xy: Vector2=cap.xz+axis*side*float(cap.width)
				var p:=Vector3(xy.x,float(cap.bottom)+.60,xy.y)
				for f: float in [-1.,1.]:
					var h:=ray(p+along*f,p-along*f)
					require(not h.is_empty() and h.collider==cap.body,["held",key,side,f])
					cols+=1
		foot[id]={"cut":cut,"caps":caps}
	var hash:=JSON.stringify(foot).sha256_text()
	require(hash==ORIGINAL_HASH,["existing outline and barriers unchanged",hash])
	print("W6_B21_GRADE ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,18),
		"ramp_samples":points,"bidirectional_cap_rays":cols,"max_height_error_mm":max_y_error*1000.,
		"longitudinal_grade_max_pct":max_grade*100.,"crossfall_max_pct":max_crossfall*100.,
		"kerb_reveal_mm_at_s37_76_39_75_41_70":raised,"footprint_sha256":hash,"new_walk_m":0.,"new_road_m":0.}))
	quit(int(not errors.is_empty()))
