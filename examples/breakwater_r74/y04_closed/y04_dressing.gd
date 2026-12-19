extends Node3D
const GATE_X := -89.22
@export_node_path("Node3D") var terrain_path := NodePath("../Y04Terrain")
var t: Node3D
var plan: Dictionary
var mats: Dictionary
var installed := false

func _ready() -> void:
	t = get_node_or_null(terrain_path)
	if t == null or not t.survey_ok or not t.generated:
		return
	plan = JSON.parse_string(FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("Y04_props.json")))
	if plan.site != "Y04" or Vector2(plan.mouth[0],plan.mouth[1])!=Vector2(-89,215) or int(plan.ingress_width)!=6:
		push_error("Y04 survey mismatch; no dressing")
		return
	for part in plan.parts:
		place(part)
	fence("NorthBoundary",Vector2(-133.82,211.22),Vector2(GATE_X,211.22))
	fence("SouthBoundary",Vector2(-133.82,252.78),Vector2(GATE_X,252.78))
	fence("WestBoundary",Vector2(-133.82,211.22),Vector2(-133.82,252.78))
	fence("EastNorthBoundary",Vector2(GATE_X,211.22),Vector2(GATE_X,212.0))
	fence("LockedServiceGate",Vector2(GATE_X,212.0),Vector2(GATE_X,218.0),true)
	fence("EastSouthBoundary",Vector2(GATE_X,218.0),Vector2(GATE_X,252.78))
	var sign_label := Label3D.new()
	sign_label.name = "LockedYardSign"
	sign_label.text = "Y04 WORKSHOP\nSERVICE GATE CLOSED"
	sign_label.font_size = 28
	sign_label.pixel_size = .011
	sign_label.position = Vector3(GATE_X+.075,t.macro(GATE_X,215.0)+1.81,215.0)
	sign_label.rotation_degrees.y = 90
	add_child(sign_label)
	installed = true

func col(code: String) -> StandardMaterial3D:
	if code not in mats:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(code)
		mat.roughness = .83
		mats[code] = mat
	return mats[code]

func visual(parent: Node3D,p: Vector3,size: Vector3,c: String) -> void:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	m.material = col(c)
	n.mesh = m
	n.position = p
	parent.add_child(n)

func collider(parent: Node3D, size: Vector3, centre: Vector3) -> void:
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	s.shape = b
	s.position = centre
	parent.add_child(s)

func place(data: Array) -> void:
	var id: String = data[0]
	var kind: String = data[1]
	var x: float = data[2]
	var z: float = data[3]
	var w: float = data[4]
	var h: float = data[5]
	var d: float = data[6]
	var ground: float = t.macro(x,z)
	# Use the lowest footprint corner as base, avoiding floating a foot
	# over unchanged survey grade. Tiny foot sink is intentional.
	for sx: float in [-1.0,1.0]:
		for sz: float in [-1.0,1.0]:
			ground=minf(ground,t.macro(x+sx*w*.5,z+sz*d*.5))
	var body := StaticBody3D.new()
	body.name = id
	body.set_meta("survey_rect_xz",Rect2(x-w/2.,z-d/2.,w,d))
	body.set_meta("survey_role",kind)
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(x,ground,z)
	add_child(body)
	collider(body,Vector3(w,h,d),Vector3(0,h*.5,0))
	match kind:
		"locker":
			visual(body,Vector3(0,h*.52,0),Vector3(w,h*.95,d*.89),"#465957")
			for s in [-.26,.0,.26]:
				visual(body,Vector3(w*s,h*.53,d*.458),Vector3(w*.245,h*.86,.040),"#607370")
				visual(body,Vector3(w*(s+.071),h*.52,d*.482),Vector3(.052,.16,.032),"#b5a968")
		"bench":
			for sx in [-.43,.43]:
				for sz in [-.43,.43]:
					visual(body,Vector3(w*sx,h*.40,d*sz),Vector3(.095,h*.80,.095),"#3f4e49")
			visual(body,Vector3(0,h*.77,0),Vector3(w,.093,d),"#807157")
			visual(body,Vector3(0,h*.24,0),Vector3(w*.96,.07,d*.91),"#5b635a")
			visual(body,Vector3(.26,h*.88,d*.31),Vector3(.39,.2,.26),"#8d653a")
		"rack","cage":
			var paint := "#617672" if kind=="rack" else "#656a58"
			for sx in [-.47,.47]:
				for sz in [-.46,.46]:
					visual(body,Vector3(w*sx,h*.5,d*sz),Vector3(.084,h,.084),paint)
			for y in [.11,h*.46,h*.94]:
				visual(body,Vector3(0,y,d*.46),Vector3(w,.062,.056),paint)
				visual(body,Vector3(0,y,-d*.46),Vector3(w,.062,.056),paint)
				for sx in [-.47,.47]:
					visual(body,Vector3(w*sx,y,0),Vector3(.062,.056,d),paint)
			if kind=="cage":
				for i in range(11):
					visual(body,Vector3(lerpf(-w*.47,w*.47,float(i)/10),h*.53,d*.46),Vector3(.033,h*.81,.029),paint)
			for i in range(3):
				var cx := lerpf(-w*.31,w*.31,float(i)/2)
				visual(body,Vector3(cx,h*.20,0),Vector3(w*.22,h*.29,d*.66),["#9a7750","#7b745c","#627778"][i])
		"pallet":
			for j in range(4):
				for i in range(5):
					visual(body,Vector3(lerpf(-w*.42,w*.42,float(i)/4),h*float(j+.55)/4.,0),Vector3(w*.145,.086,d*.96),"#8a7456")
				for zz in [-.36,0.,.36]:
					visual(body,Vector3(0,h*float(j+.21)/4.,d*zz),Vector3(w*.92,.081,.12),"#6a5d48")
		"skip":
			visual(body,Vector3(0,.13,0),Vector3(w*.94,.26,d*.88),"#6f6955")
			for zz in [-.45,.45]:
				visual(body,Vector3(0,h*.53,d*zz),Vector3(w,.10+h*.86,.093),"#81643a")
			for xx in [-.47,.47]:
				visual(body,Vector3(w*xx,h*.54,0),Vector3(.10,.10+h*.86,d),"#8c7042")
			for i in range(7):
				visual(body,Vector3(lerpf(-w*.44,w*.44,float(i)/6),h*.51,d*.48),Vector3(.05,h*.87,.057),"#66593e")

func fence(id: String,a: Vector2,b: Vector2,gate: bool=false) -> void:
	var root := Node3D.new()
	root.name = id
	add_child(root)
	var length := a.distance_to(b)
	var n := maxi(1,ceili(length/2.6))
	for i in n:
		var lo := a.lerp(b,float(i)/n)
		var hi := a.lerp(b,float(i+1)/n)
		var centre := lo.lerp(hi,.5)
		var y := minf(t.macro(lo.x,lo.y),t.macro(hi.x,hi.y))
		var part := StaticBody3D.new()
		part.name = ("LockedGateLeaf" if gate else "Screen") + ("%02d" % i)
		root.add_child(part)
		part.collision_layer = 1
		part.collision_mask = 0
		part.position = Vector3(centre.x,y,centre.y)
		var dir := (hi-lo).normalized()
		part.rotation.y = atan2(-dir.y,dir.x)
		var span := lo.distance_to(hi)+.035
		collider(part,Vector3(span,2.45,.14),Vector3(0,1.18,0))
		for height in [.17,1.06,2.28]:
			visual(part,Vector3(0,height,0),Vector3(span,.068,.095),"#9b8552" if gate else "#54635a")
		var pickets := maxi(1,ceili(span/.27))
		for j in range(pickets+1):
			visual(part,Vector3(lerpf(-span*.5,span*.5,float(j)/pickets),1.15,0),Vector3(.085 if j==0 else .035,2.29,.086 if j==0 else .035),"#48564e")
		if gate and i == 1:
			visual(part,Vector3(0,1.80,.04),Vector3(1.55,.52,.056),"#253b37")
