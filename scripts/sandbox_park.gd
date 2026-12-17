extends Node3D
## Data-authored free-skate courses. Existing certified courses remain unchanged.
const IDS := ["metro_park", "summit_park"]
const GROUND = preload("res://art/materials/park_ground.tres")
const CONCRETE = preload("res://art/materials/ramp_concrete.tres")
const METRO_CLADDING := {"metro_ink":"172d3d","metro_stone":"a69480","metro_tile":"477b82","metro_sign":"c4f3de","metro_route":"77d5c7"}
var spec: Dictionary = {}
var rails: Array[Dictionary] = []
var materials: Dictionary = {}
var batches: Dictionary = {}
var built := false
var metro := false

func build(id: String) -> bool:
	if built: return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sandbox_parks.json"))
	if not data is Dictionary or not data.has(id): return false
	spec = data[id]
	metro = id == "metro_park"
	built = true
	var w := float(spec.width)
	var d := float(spec.depth)
	var ground := GROUND.duplicate() as StandardMaterial3D
	ground.uv1_scale = Vector3(w / 4.0, d / 6.0, 1.0)
	if metro: ground.albedo_color = Color("bec8ca")
	var base := BoxMesh.new()
	base.size = Vector3(w, 1, d)
	_render(base, Vector3(0,-0.53,0), ground)
	_collision_box(Vector3(0,-0.5,0), base.size)
	for side: float in [-1.0, 1.0]:
		_solid(Vector3(side*(w/2-0.5),0.6,0),Vector3(0.8,1.2,d-1),"steel")
		_solid(Vector3(0,0.6,side*(d/2-0.5)),Vector3(w-2,1.2,0.8),"steel")
	for item: Dictionary in spec.obstacles:
		_obstacle(item)
	for item: Dictionary in spec.scenery:
		_scenery(item)
	var line_number := 0
	for s: Dictionary in spec.spawns:
		line_number += 1
		var start := Vector3(float(s.x)-8,float(s.get("surface_y",0.0))+2.6,float(s.z)+3)
		if metro:
			# Non-solid signs ride above the skater; no fake ground obstacles.
			var blade := start + Vector3(0,0.35,0)
			_batch_box(blade + Vector3(0,0,0.07),Vector3(5.0,0.94,0.08),"metro_ink")
			_batch_box(blade + Vector3(-2.4,0,0.016),Vector3(0.12,0.94,0.015),"metro_route")
			_sign("%02d  %s" % [line_number,str(s.name)],blade,true)
			# Flush-looking paint sits above both render floor and collision plane.
			_batch_box(Vector3(float(s.x),0.010,float(s.z)+4),Vector3(2.4,0.012,0.24),"metro_route")
		else:
			_sign(str(s.name),start)
		for z in range(int(-d/2+18),int(d/2-10),10):
			_batch_box(Vector3(float(s.x)-8,0.012,z),Vector3(0.16,0.02,2.2),"metro_route" if metro else "paint")
	_flush_batches()
	return true

func lane_name(index: int) -> String:
	return str(spec.spawns[clampi(index,0,4)].name)

func spawn_point(index: int) -> Vector3:
	var s: Dictionary = spec.spawns[clampi(index,0,4)]
	return to_global(Vector3(float(s.x),float(s.get("surface_y",0.0))+0.37,float(s.z)))

func contains_world(p: Vector3) -> bool:
	if not p.is_finite(): return false
	var q := to_local(p)
	return absf(q.x)<float(spec.width)/2 and absf(q.z)<float(spec.depth)/2 and q.y > -5 and q.y < 70

func nearest_rail(p: Vector3, heading: Vector3) -> Dictionary:
	var best := 10.0
	var result: Dictionary = {}
	for rail: Dictionary in rails:
		var a: Vector3 = to_global(rail.a)
		var b: Vector3 = to_global(rail.b)
		if heading.dot(b-a)<0:
			var swap := a
			a=b
			b=swap
		var axis := (b-a).normalized()
		if heading.dot(axis)<0.45: continue
		var t := (p-a).dot(axis)
		if t < -9 or t > a.distance_to(b)+1: continue
		var distance := p.distance_to(a+axis*clampf(t,0,a.distance_to(b)))
		if distance<best:
			best=distance
			result={"start":a,"end":b,"body":rail.body}
	return result

func _obstacle(item: Dictionary) -> void:
	var p := Vector3(float(item.x),0,float(item.z))
	var w := float(item.width)
	var l := float(item.length)
	var h := float(item.height)
	var kind := str(item.kind)
	if kind=="rail":
		var body := _collision_box(p+Vector3(0,h-0.055,0),Vector3(w,0.11,l),16)
		body.add_to_group("grind_rail")
		_batch_box(p+Vector3(0,h-0.055,0),Vector3(w,0.11,l),"gold")
		for f: float in [-0.36,0.0,0.36]:
			_batch_box(p+Vector3(0,h/2,l*f),Vector3(0.12,h,0.12),"steel")
		rails.append({"a":p+Vector3(0,h,-l/2),"b":p+Vector3(0,h,l/2),"body":body})
		return
	if kind=="ledge":
		_solid(p+Vector3(0,h/2,0),Vector3(w,h,l),"concrete")
		for side: float in [-1.0,1.0]:
			_batch_box(p+Vector3(side*(w/2-0.04),h+0.01,0),Vector3(0.08,0.025,l),"gold")
		return
	if kind=="stairs":
		# Low-to-high stairs, then a smooth ride-off bank and ground return.
		for i in range(6):
			var y := h*float(i+1)/6
			_solid(p+Vector3(0,y/2,-l/2+(float(i)+0.5)*l/12),Vector3(w,y,l/12),"concrete")
		_profile(p,w,PackedVector2Array([Vector2(0,h),Vector2(l/2,0)]))
		return
	var points := PackedVector2Array()
	for i in range(33):
		var t := float(i)/32.0
		var y := 0.0
		match kind:
			"roller": y=h*pow(sin(PI*t),2)
			"bank", "catch": y=h*minf(minf(t/0.32,(1-t)/0.32),1.0)
			"table": y=h*minf(minf(t/0.28,(1-t)/0.28),1.0)
			"drop":
				# Accessible bank up, raised platform, long smooth roll-in.
				if t<0.30: y=h*0.5*(1-cos(PI*t/0.30))
				elif t<0.38: y=h
				else: y=h*0.5*(1+cos(PI*(t-0.38)/0.62))
			"kicker": y=h*pow(t,2)
			"quarter": y=h*(1-cos(t*PI/2))
		points.append(Vector2((t-0.5)*l,y))
	_profile(p,w,points)

func _profile(p: Vector3,w: float,points: PackedVector2Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size()-1):
		var a := points[i]
		var b := points[i+1]
		var la := Vector3(-w/2,a.y,a.x)
		var ra := Vector3(w/2,a.y,a.x)
		var lb := Vector3(-w/2,b.y,b.x)
		var rb := Vector3(w/2,b.y,b.x)
		_quad(st,la,ra,rb,lb)
		if a.y>0.001 or b.y>0.001:
			_quad(st,Vector3(la.x,0,la.z),la,lb,Vector3(lb.x,0,lb.z))
			_quad(st,ra,Vector3(ra.x,0,ra.z),Vector3(rb.x,0,rb.z),rb)
	for i: int in [0,points.size()-1]:
		var v := points[i]
		if v.y>0.001:
			if i==0: _quad(st,Vector3(-w/2,0,v.x),Vector3(w/2,0,v.x),Vector3(w/2,v.y,v.x),Vector3(-w/2,v.y,v.x))
			else: _quad(st,Vector3(w/2,0,v.x),Vector3(-w/2,0,v.x),Vector3(-w/2,v.y,v.x),Vector3(w/2,v.y,v.x))
	var mesh := st.commit()
	_render(mesh,p,CONCRETE)
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision=true
	_collider(p,shape,1)

func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	for tri: Array in [[a,b,c],[a,c,d]]:
		var n: Vector3 = (tri[2]-tri[0]).cross(tri[1]-tri[0])
		if n.length_squared()<0.00000001: continue
		for v: Vector3 in tri:
			st.set_normal(n.normalized())
			st.set_uv(Vector2(v.x,v.z)/4.0)
			st.add_vertex(v)

func _scenery(item: Dictionary) -> void:
	var p := Vector3(float(item.x),0,float(item.z))
	var size := Vector3(float(item.width),float(item.height),float(item.length))
	if item.kind=="lamp":
		# Decorative lamp beyond riding lanes; simple post collision.
		_solid(p+Vector3.UP*size.y/2,size,"steel")
		_batch_box(p+Vector3.UP*size.y,Vector3(0.85,0.18,0.45),"gold")
	else:
		var base_key := "brick" if item.kind=="building" else "steel"
		if metro and item.kind=="building":
			# Colour is part of the existing volume; cladding offsets never coplane.
			base_key = "metro_stone"
		_solid(p+Vector3.UP*size.y/2,size,base_key)
		if metro and item.kind=="building":
			_metro_facade(p,size)
			return
		for i in range(3):
			var inward := -signf(p.x)
			_batch_box(p+Vector3(inward*(size.x/2+0.015),size.y*0.68,(i-1)*size.z/3),Vector3(0.05,1.1,2.0),"glass")

func _metro_facade(p: Vector3,size: Vector3) -> void:
	var inward := -signf(p.x)
	var front := p + Vector3(inward*(size.x/2),0,0)
	# Broad tile base, shallow inset-look windows and light stone lintels.
	# All details batch into existing unit-box multimeshes and cast no shadows.
	_batch_box(front+Vector3(inward*0.041,0.34,0),Vector3(0.08,0.68,size.z-0.28),"metro_ink")
	_batch_box(front+Vector3(inward*0.026,size.y-0.31,0),Vector3(0.05,0.32,size.z-0.28),"metro_tile")
	_batch_box(front+Vector3(inward*0.022,1.14,0),Vector3(0.04,0.61,size.z-0.28),"metro_tile")
	for col: float in [-1.0,0.0,1.0]:
		var window := front + Vector3(inward*0.024,size.y*0.64,col*size.z*0.27)
		_batch_box(window,Vector3(0.044,1.56,2.42),"metro_ink")
		_batch_box(window+Vector3(inward*0.028,0,0),Vector3(0.016,1.31,2.15),"glass")
		_batch_box(window+Vector3(inward*0.036,-0.8,0),Vector3(0.064,0.13,2.52),"metro_stone")

func _material(key: String) -> Material:
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		var colors := {"steel":"394651","gold":"e4bb61","concrete":"a9b1b0","brick":"8e6258","glass":"74b6c2","paint":"a9d953"}
		m.albedo_color=Color(str(METRO_CLADDING.get(key,colors.get(key,"ffffff"))))
		m.roughness=0.9
		materials[key]=m
	return materials[key]

func _solid(p: Vector3,size: Vector3,key: String) -> void:
	_batch_box(p,size,key)
	_collision_box(p,size)

func _batch_box(p: Vector3,size: Vector3,key: String) -> void:
	if not batches.has(key): batches[key]=[]
	batches[key].append(Transform3D(Basis.from_scale(size),p))

func _flush_batches() -> void:
	for key: String in batches:
		var multimesh := MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		var unit := BoxMesh.new()
		unit.size=Vector3.ONE
		multimesh.mesh=unit
		multimesh.instance_count=batches[key].size()
		for i in range(multimesh.instance_count): multimesh.set_instance_transform(i,batches[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh=multimesh
		node.material_override=_material(key)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	batches.clear()

func _render(mesh: Mesh,p: Vector3,mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	node.position=p
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _collision_box(p: Vector3,size: Vector3,layer := 1) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size=size
	return _collider(p,shape,layer)

func _collider(p: Vector3,shape: Shape3D,layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position=p
	body.collision_layer=layer
	body.collision_mask=0
	var node := CollisionShape3D.new()
	node.shape=shape
	body.add_child(node)
	add_child(body)
	return body

func _sign(label: String,p: Vector3, use_metro_style := false) -> void:
	var node := Label3D.new()
	node.text=label.to_upper()
	node.position=p
	node.rotation.y=PI
	node.font_size=60
	node.pixel_size=0.012
	node.modulate=Color(str(METRO_CLADDING.metro_sign)) if use_metro_style else Color("dcf8a1")
	node.outline_size=3 if use_metro_style else 5
	if use_metro_style: node.pixel_size=0.009
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
