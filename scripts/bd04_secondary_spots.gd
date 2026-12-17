extends Node3D
## More playable spots on their own foundations, independent of legacy physics.
var _ground: Callable
var rails: Array[Dictionary] = []
var _concrete := _material(Color("8b938f"))
var _edge := _material(Color("bcad8b"))
var _steel := _material(Color("535b5b"))
var _poured := ShaderMaterial.new()

static func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=0.86
	return m

func build(ground: Callable) -> void:
	if not rails.is_empty(): return
	_ground=ground
	_poured.shader=preload("res://art/bd04/bd04_poured_apron.gdshader")
	_poured.set_shader_parameter("detail",preload("res://art/bd04/bd04_pavement_detail.png"))
	# O08: 8 m, aligned with the 28 m approach / rollout.
	_rail(&"O08",Vector2(17,18),Vector2(0,1),8.0,0.08,0.4)
	# O15–O18: two quiet northern freight lines, above the graded quay.
	var freight := Vector2.RIGHT.rotated(deg_to_rad(-9))
	_rail(&"O15",Vector2(-29,-82),freight,7.0,0.30,0.4)
	_deck(Vector2(-30,-80),freight,11.0,0.08,0.020,0.8,_steel,false)
	var bridge := Vector2.RIGHT.rotated(deg_to_rad(-10))
	_deck(Vector2(20,-70.5),bridge,12.0,3.0,0.45,2.2,_concrete)
	_rail(&"O18",Vector2(21,-73),bridge,5.0,0.08,0.35)
	# O19–O20: side bank and a separately accessible hip in plan S13.
	_wall_bank(Vector2(65,-26),Vector2(0.17,-0.985),12.0,3.4,1.9)
	_deck(Vector2(62,-23),Vector2(0.17,-0.985),4.0,2.0,0.6,1.5,_concrete)
	# O21–O24: lane beside container doors and a low gate refuge with flush toes.
	var container := Vector2(0.342,-0.940)
	_rail(&"O21",Vector2(66,22),container,7.0,0.35,0.45)
	_deck(Vector2(65,25),container,4.0,2.0,0.62,1.75,_concrete)
	var gate := Vector2.RIGHT.rotated(deg_to_rad(15))
	_deck(Vector2(-11,63),gate,9.0,0.34,0.15,1.8,_edge)
	_deck(Vector2(-11,61),gate,4.0,1.8,0.15,0.9,_concrete)
	# O25–O26: the seven step-safe risers and an independent smooth bank.
	_workshop_steps(Vector2(64,63))
	_deck(Vector2(69,63),Vector2(0,1),8.0,2.0,1.05,3.4,_poured)

	# A quiet shore-side technical pocket, beyond R02.
	_deck(Vector2(86.3,-1.5),Vector2(0,1),16.0,2.15,0.32,4.0,_poured,true,true)
	_rail(&"Q06",Vector2(89.10,-0.30),Vector2(0,1),7.0,0.16,0.36)

func _sample(p: Vector2) -> float:
	return float(_ground.call(p.x,p.y))

func _point(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x,y,p.y)

func _box(name_: String, at: Vector3, dims: Vector3, angle: float, mat: Material, layer := 0) -> Node3D:
	var holder := StaticBody3D.new()
	holder.name=name_
	holder.position=at
	holder.rotation.y=angle
	holder.collision_layer=layer
	holder.collision_mask=0
	var b:=BoxMesh.new()
	b.size=dims
	b.material=mat
	var vis:=MeshInstance3D.new()
	vis.mesh=b
	holder.add_child(vis)
	if layer != 0:
		var shape:=BoxShape3D.new()
		shape.size=dims
		var col:=CollisionShape3D.new()
		col.shape=shape
		holder.add_child(col)
	add_child(holder)
	return holder

func _rail(id: StringName, center: Vector2, axis: Vector2, length_: float, width: float, height: float) -> void:
	axis=axis.normalized()
	var a:=center-axis*(length_*0.5)
	var b:=center+axis*(length_*0.5)
	var y:=maxf(_sample(a),maxf(_sample(b),_sample(center)))+height
	var angle:=atan2(axis.x,axis.y)
	const BEAM := 0.09
	var body:=_box(String(id),_point(center,y-BEAM*0.5),Vector3(width,BEAM,length_),angle,_steel,16)
	for p: Vector2 in [a.lerp(b,0.13),a.lerp(b,0.87)]:
		var base:=_sample(p)
		var h:=maxf(0.07,y-BEAM-base)
		_box("Support",_point(p,base+h*0.5),Vector3(0.09,h,0.10),angle,_steel)
	rails.append({"id":id,"a":_point(a,y),"b":_point(b,y),"body":body})

func _ribbon(p: Vector2, axis: Vector2, width: float, count: int, length_: float, sampler: Callable, mat: Material, solid: bool, fascia := false) -> void:
	axis=axis.normalized()
	var side:=Vector2(-axis.y,axis.x)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(count):
		var a:=length_*(float(i)/float(count)-0.5)
		var b:=length_*(float(i+1)/float(count)-0.5)
		var l0:=p+axis*a-side*width*0.5
		var r0:=p+axis*a+side*width*0.5
		var l1:=p+axis*b-side*width*0.5
		var r1:=p+axis*b+side*width*0.5
		for data: Array in [[l0,a,0.0],[l1,b,0.0],[r0,a,1.0],[r0,a,1.0],[l1,b,0.0],[r1,b,1.0]]:
			var q: Vector2=data[0]
			st.add_vertex(_point(q,float(sampler.call(q,data[1],data[2]))))
		if fascia:
			for side_id in range(2):
				var qa: Vector2 = l0 if side_id==0 else r0
				var qb: Vector2 = l1 if side_id==0 else r1
				var high_a:=_point(qa,float(sampler.call(qa,a,float(side_id))))
				var high_b:=_point(qb,float(sampler.call(qb,b,float(side_id))))
				var low_a:=_point(qa,_sample(qa)-.006)
				var low_b:=_point(qb,_sample(qb)-.006)
				var faces: Array = [high_a,low_a,low_b,high_a,low_b,high_b] if side_id==0 else [low_a,high_a,high_b,low_a,high_b,low_b]
				for v: Vector3 in faces: st.add_vertex(v)
	st.generate_normals()
	var mesh:=st.commit()
	mesh.surface_set_material(0,mat)
	var vis:=MeshInstance3D.new()
	vis.mesh=mesh
	add_child(vis)
	if solid:
		var body:=StaticBody3D.new()
		body.collision_layer=1
		var c:=CollisionShape3D.new()
		var shape:=mesh.create_trimesh_shape()
		shape.backface_collision=true
		c.shape=shape
		body.add_child(c)
		add_child(body)

func _deck(center: Vector2, axis: Vector2, length_: float, width: float, height: float, run: float, mat: Material, solid := true, fascia := false) -> void:
	_ribbon(center,axis,width,ceili(length_*6),length_,
		func(p:Vector2,x:float,_u:float) -> float:
			var t:=clampf((length_*0.5-absf(x))/run,0.0,1.0)
			return _sample(p)+0.022+height*(0.5-0.5*cos(PI*t)),
		mat,solid,fascia)

func _wall_bank(center: Vector2, axis: Vector2, length_: float, width: float, height: float) -> void:
	# Flat ends and eased cross-bank create a ride-on pocket without a forced hit.
	var along:=axis.normalized()
	var cross:=Vector2(-along.y,along.x)
	const SECTORS:=16
	for i in range(SECTORS):
		var u0:=float(i)/SECTORS
		var u1:=float(i+1)/SECTORS
		var sub:=center+cross*(width*((u0+u1)*0.5-0.5))
		_ribbon(sub,along,width/SECTORS,36,length_,
			func(p:Vector2,x:float,_u:float) -> float:
				var across:=clampf((p-center).dot(cross)/width+0.5,0.0,1.0)
				var ends:=smoothstep(0.0,3.1,length_*0.5-absf(x))
				return _sample(p)+0.022+height*ends*pow(across,1.65),
			_concrete if i < SECTORS-1 else _edge,true)

func _workshop_steps(center: Vector2) -> void:
	const TREAD:=0.47
	for i in range(7):
		var p:=center+Vector2(0,(float(i)-3.0)*TREAD)
		var base:=_sample(p)
		var height:=0.15*float(i+1)
		_box("WorkshopRiser",_point(p,base+height*0.5),Vector3(1.55,height,TREAD),0,_concrete,1)
	# Box approximates the visible angled stair handrail, separate from a ride-flat rail.
	var parent:=_box("WorkshopHandrail",_point(center+Vector2(-1.0,0),_sample(center)+1.24),Vector3(0.08,0.08,3.3),0,_steel)
	parent.rotation.x=-0.32

func best_rail(pos: Vector3, heading: Vector3, extra: Dictionary = {}, freight: Dictionary = {}) -> Dictionary:
	var available:=rails.duplicate()
	if not extra.is_empty():
		available.append({"id":&"O09","a":to_local(extra.start),"b":to_local(extra.end),"body":extra.body})
	if not freight.is_empty():
		available.append({"id":&"L07","a":to_local(freight.start),"b":to_local(freight.end),"body":freight.body})
	var point:=to_local(pos)
	var forward:=Vector2(heading.x,heading.z).normalized()
	var best:=INF
	var out: Dictionary={}
	for candidate in available:
		var a:Vector3=candidate.a
		var b:Vector3=candidate.b
		var along:=Vector2(b.x-a.x,b.z-a.z).normalized()
		if forward.dot(along) < 0:
			var q:=a
			a=b
			b=q
			along=-along
		if forward.dot(along) < 0.52 or absf(point.y-a.y)>1.9: continue
		var delta:=Vector2(point.x-a.x,point.z-a.z)
		var station:=delta.dot(along)
		var side:=absf(delta.cross(along))
		if station < -8.0 or station > a.distance_to(b)+0.8 or side>1.8: continue
		var cost:=side*2.2+absf(point.y-a.y)*0.55+maxf(-station,0.0)*0.18
		if cost < best:
			best=cost
			out={"start":to_global(a),"end":to_global(b),"body":candidate.body,"id":candidate.id}
	return out
