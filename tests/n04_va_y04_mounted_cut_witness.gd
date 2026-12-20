extends SceneTree
## Unmodified held district: export true overlapping source faces and perimeter grades.
const MAP := preload("res://examples/breakwater_r74/BreakwaterR74N04Y05JoinTrialQA.tscn")
const WALK := "res://examples/breakwater_r74/n04_va_y04_integrated/closed-path-grade.json"
var checks := 0
var failures: Array[String] = []
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok and failures.size() < 50:
		failures.append(msg)

func vec(raw: Array) -> Vector3:
	return Vector3(raw[0],raw[1],raw[2])

func pos(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func ray(a: Vector3, b: Vector3, exclude: Array[RID]=[]) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))

func extract(body: StaticBody3D, region: Rect2) -> Array:
	var cs := body.get_child(0) as CollisionShape3D
	var shape := cs.shape as ConcavePolygonShape3D
	var faces := shape.get_faces()
	var output: Array = []
	for i: int in range(0,faces.size(),3):
		var a := cs.to_global(faces[i])
		var b := cs.to_global(faces[i+1])
		var c := cs.to_global(faces[i+2])
		var bound := Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z))
		if bound.intersects(region,true):
			output.append([pos(a),pos(b),pos(c)])
	return output

func run() -> void:
	print("N04_MOUNTED_BUILD_START")
	var scene := MAP.instantiate() as Node3D
	root.add_child(scene)
	for tick: int in 8:
		await physics_frame
	var terrain := scene.get_node("R74Terrain") as Node3D
	var workshop := scene.get_node("WorkshopDressing") as Node3D
	var holds := scene.get_node("N04BasinHolds") as Node3D
	space=scene.get_world_3d().direct_space_state
	check(terrain.generated and terrain.n04_installed and terrain.survey_ok and workshop.installed, "real N04 and Y04 geometry mounted")
	check(holds.closed_ready and holds.installed.size()==6, "all existing N04 outside holds mounted")
	var macro := terrain.get_node("MacroFormationCollision") as StaticBody3D
	check(scene.find_children("*","StaticBody3D",true,false).filter(func(b: Node) -> bool: return b.name=="MacroFormationCollision").size()==1, "one original macro assembly")
	var locked := workshop.get_node("LockedServiceGate") as Node3D
	var gate_hits := 0
	for off: float in [-2.8,-1.4,0.,1.4,2.8]:
		var x:= -89.22
		var z:= 215.+off
		var p:=Vector3(x,terrain.macro(x,z)+1.1,z)
		for sign0: float in [-1.,1.]:
			var r:=ray(p+Vector3.RIGHT*.48*sign0,p-Vector3.RIGHT*.48*sign0)
			check(not r.is_empty() and locked.is_ancestor_of(r.collider),"actual locked Y04 gate stops both directions")
			if not r.is_empty() and locked.is_ancestor_of(r.collider):
				gate_hits+=1
	var cap_hits := 0
	var excluded: Array[RID] = []
	for row: Dictionary in holds.installed.values():
		var cap: StaticBody3D=row.body
		var p: Vector3=cap.global_position + Vector3.UP*.8
		var n: Vector3=cap.global_basis.z*.35
		for side: float in [-1.,1.]:
			var r:=ray(p+n*side,p-n*side)
			check(r.get("collider")==cap,"unchanged mounted panel "+str(cap.name))
			if r.get("collider")==cap: cap_hits+=1
		excluded.append(cap.get_rid())
	var source := {}
	var region := Rect2(-88.5,202.5,18.,23.)
	source["MacroFormationCollision"]=extract(macro,region)
	for bod: String in ["VA_Y04HeldApproachSurface","WorkshopApronSurface"]:
		source[bod]=extract(terrain.get_node(bod) as StaticBody3D,region)
	for prefix: String in ["N04Y05Join","N04Arm3"]:
		for name0: String in ["Carriageway","RightKerb","RightFootway","RightFeather","TieInCaps"]:
			var key:=prefix+name0
			var body:=terrain.get_node(key+"/Collision") as StaticBody3D
			source[key]=extract(body,region)
	var raw: Variant=JSON.parse_string(FileAccess.get_file_as_string(WALK))
	var perimeter: Array=[]
	var owners: Dictionary={}
	var ramp_idx:=0
	for rows: Array in raw.ramps:
		for i: int in range(1,rows.size()-1):
			for e: int in [0,4]:
				var p:=vec(rows[i][e])
				var mid:=vec(rows[i][2])
				var d:=p-mid
				d.y=0.
				d=d.normalized()
				for w: float in [.005,.12]:
					var q:=p+d*w
					var h:=ray(q+Vector3.UP*.85,q-Vector3.UP*2.5,excluded)
					check(not h.is_empty(),"original mounted perimeter support")
					if h.is_empty(): continue
					var owner: String=str(h.collider.name)
					if owner=="Collision": owner=str(h.collider.get_parent().name)
					owners[owner]=int(owners.get(owner,0))+1
					perimeter.append([ramp_idx,i,e,w,pos(p),pos(h.position),owner])
		ramp_idx+=1
	var output:={"scope":"ACTUAL_UNCHANGED_HELD_DISTRICT_READ_ONLY","checks":checks,
		"failures":failures,"locked_gate_native_hits":gate_hits,
		"original_held_panel_native_hits":cap_hits,"owners":owners,
		"perimeter":perimeter,"native_triangles":source,"host":scene.scene_file_path}
	var out := OS.get_environment("N04_VA_MOUNTED_EXPORT")
	check(not out.is_empty(),"caller gives explicit disposable export path")
	if not out.is_empty():
		var f := FileAccess.open(out,FileAccess.WRITE)
		check(f!=null,"can store native extraction")
		if f!=null: f.store_string(JSON.stringify(output)+"\n")
	print("N04_VA_Y04_NATIVE_MOUNTED_WITNESS "+JSON.stringify({"checks":checks,"failures":failures,"gate_hits":gate_hits,"stop_hits":cap_hits,"edge_samples":perimeter.size(),"owners":owners}))
	quit(int(not failures.is_empty()))
