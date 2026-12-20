extends SceneTree
## Isolated authored-section trial; never touches the held district.
const U := [-5.46,-3.66,-3.529,-3.5,-.24,-.12,0.,.12,.24,3.5,3.529,3.66,5.46]
const OPEN := [[41.035,45.225],[36.740,40.930]]
var errors: Array[String] = []
var checks := 0
var worst_mm := 0.
var max_kerb_grade := 0.
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok and errors.size()<20: errors.append(msg)
# Integrated trapezoidal rise rate: zero derivative at both ends,
# bounded constant middle slope. Shortens the recovery without a kink.
func kerb_rise(distance: float) -> float:
	const LENGTH := 3.28
	const RAMP := .55
	var d := clampf(distance,0.,LENGTH)
	var v := .12/(LENGTH-RAMP)
	if d<RAMP: return v*d*d/(2.*RAMP)
	if d>LENGTH-RAMP: return .12-v*(LENGTH-d)*(LENGTH-d)/(2.*RAMP)
	return v*(d-.5*RAMP)

func vertex(row: Array, u: float) -> Vector3:
	var a := absf(u)
	var opening: Array = OPEN[int(u>0.)]
	var d := maxf(float(opening[0])-row[0],row[0]-float(opening[1]))
	var height := kerb_rise(d)
	var edge: float = row[2]-.0676
	var y: float
	if a<=3.5:
		y=row[2]-.02*(a*a/.48 if a<.24 else a-.12)
	elif a<=3.529:
		y=edge+height*(a-3.5)/.029
	else:
		y=edge+height+maxf(a-3.66,0.)*.015
	return Vector3(row[1]+u*row[4],y,row[3]+u*row[5])
func run() -> void:
	var json = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("E05_GRADE_SECTIONS")))
	if not json is Array or json.size()<2:
		quit(2)
		return
	var faces := PackedVector3Array()
	var probes := PackedVector3Array()
	for i in range(json.size()-1):
		var rr: Array = json[i]
		var nn: Array = json[i+1]
		for side: float in [-3.66,3.66]:
			max_kerb_grade=maxf(max_kerb_grade,absf(vertex(rr,side).y-vertex(nn,side).y)/(nn[0]-rr[0])*100.)
		for j in range(U.size()-1):
			var a:=vertex(rr,U[j])
			var b:=vertex(rr,U[j+1])
			var c:=vertex(nn,U[j])
			var d:=vertex(nn,U[j+1])
			faces.append_array(PackedVector3Array([a,b,c,b,d,c]))
			probes.append((a+b+c)/3.)
			probes.append((b+d+c)/3.)
	var body:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision=true
	collision.shape=shape
	body.add_child(collision)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var state := root.world_3d.direct_space_state
	for p: Vector3 in probes:
		var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.2,p-Vector3.UP*.2)
		var hit:=state.intersect_ray(q)
		check(not hit.is_empty() and hit.collider==body,"missing sole owner %s"%p)
		if not hit.is_empty():
			var mm:=absf(hit.position.y-p.y)*1000.
			worst_mm=maxf(worst_mm,mm)
			check(mm<.1,"grade sample %s error %s mm"%[p,mm])
	var q31: Array=json[0]
	for t: Array in [[0.,.5488],[-3.5,.4812],[3.5,.4812],[-3.66,.6012],[3.66,.6012]]:
		check(absf(vertex(q31,t[0]).y-t[1])<1e-6,"s31 authored elevation")
	for side: float in [-1.,1.]:
		var op: Array=OPEN[int(side>0.)]
		for row: Array in json:
			if row[0]>=op[0] and row[0]<=op[1]:
				check(absf(vertex(row,side*3.5).y-vertex(row,side*3.66).y)<1e-6,"opening remains flush")
	check(max_kerb_grade<5.3,"kerb recovery exceeds 5.3%")
	print("E05_PC18_GRADE_KERNEL "+JSON.stringify({"checks":checks,"errors":errors,"section_count":json.size(),"owner_count":1,"triangle_count":faces.size()/3,"ray_count":probes.size(),"max_height_error_mm":worst_mm,"max_kerb_long_grade_percent":max_kerb_grade,"scope":"isolated hard section; original district, macro feather, external crossing approaches and caps not mounted"}))
	quit(int(not errors.is_empty()))
