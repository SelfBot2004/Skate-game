extends Node3D
const MODEL := preload("res://art/docks_props/super-low-poly-container.glb")
const H := 2.59
const TONES := [Color.WHITE,Color(0.82,0.91,0.83),Color(0.96,0.83,0.71)]
var _bounds := AABB()
var _pieces: Array[Dictionary] = []
var _summary := {}

func report() -> Dictionary:
	return _summary.duplicate()

func build(plan: Dictionary, grade: Callable) -> void:
	if not _summary.is_empty(): return
	var model := MODEL.instantiate() as Node3D
	_scan(model,Transform3D.IDENTITY)
	if _pieces.size()!=2 or not _bounds.has_volume():
		model.free()
		_summary={"loaded":false}
		return
	var placements: Array[Array] = [[],[],[]]
	var footings: Array[Transform3D] = []
	var stacks := 0
	var boxes := 0
	for raw in plan.get("containers",[]):
		var x := float(raw.x)
		var z := -float(raw.z)
		var w := float(raw.width)
		var l := float(raw.length)
		var tiers := clampi(int(raw.stack),1,2)
		var heading := Basis(Vector3.UP,PI*0.5+deg_to_rad(float(raw.yaw_deg)))
		var lo := INF
		var hi := -INF
		for u: float in [-0.5,0.0,0.5]:
			for v: float in [-0.5,0.0,0.5]:
				var p := Vector3(x,0,z)+heading*Vector3(w*u,0,l*v)
				var y := float(grade.call(p.x,p.z))
				lo=minf(lo,y)
				hi=maxf(hi,y)
		if not is_finite(lo) or not is_finite(hi) or hi-lo>0.35: continue
		var base := hi+0.015
		var pad := base-lo+0.025
		if pad>0.045:
			footings.append(Transform3D(heading.scaled_local(Vector3(w,pad,l)),Vector3(x,base-pad*0.5,z)))
		for tier in range(tiers):
			var sized := heading.rotated(Vector3.UP,PI if (stacks+tier)%4==2 else 0.0).scaled_local(Vector3(w,H,l)/_bounds.size)
			var at := Vector3(x,base+H*(float(tier)+0.5),z)
			placements[(stacks+2*tier)%3].append(Transform3D(sized,at-sized*_bounds.get_center()))
			boxes+=1
		var body := StaticBody3D.new()
		body.name="BD04_Stack_"+String(raw.id)
		body.collision_layer=1
		body.collision_mask=0
		body.transform=Transform3D(heading,Vector3(x,base+(H*tiers-pad)*0.5,z))
		var shape := BoxShape3D.new()
		shape.size=Vector3(w,H*tiers+pad,l)
		var collider := CollisionShape3D.new()
		collider.shape=shape
		body.add_child(collider)
		add_child(body)
		stacks+=1
	var batches := 0
	for tone in range(TONES.size()):
		for piece in _pieces:
			if placements[tone].is_empty(): continue
			var material := piece.mat.duplicate() as StandardMaterial3D
			material.albedo_color *= TONES[tone]
			_batch(piece.mesh,material,placements[tone],piece.xform,"ContainerFinish")
			batches += 1
	model.free()
	if not footings.is_empty(): _batch(BoxMesh.new(),_color("65676a"),footings,Transform3D.IDENTITY,"ConcreteFootings")
	_placard("BREAKWATER / FREIGHT SHEDS",Vector3(-34.976,4.70,-6.2),PI*0.5)
	_placard("03 / WORKSHOP",Vector3(62.0,3.84,74.976),PI)
	_placard("NORTH QUAY / SERVICE",Vector3(0.0,4.70,-78.976),0.0)
	_details(grade)
	_dispatch_jack(grade)
	_summary={"stacks":stacks,"boxes":boxes,"textured_batches":batches,"loaded":true}

func _color(hex_:String) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex_)
	m.roughness=.94
	return m

func _scan(node: Node3D, parent: Transform3D) -> void:
	var t := parent*node.transform
	if node is MeshInstance3D and node.mesh and node.mesh.get_surface_count()==1:
		var material := node.get_active_material(0) as StandardMaterial3D
		if material and material.albedo_texture:
			_pieces.append({"mesh":node.mesh,"mat":material,"xform":t})
			var bounds: AABB = t*(node as MeshInstance3D).get_aabb()
			_bounds=_bounds.merge(bounds) if _pieces.size()>1 else bounds
	for child in node.get_children():
		if child is Node3D: _scan(child,t)

func _batch(mesh: Mesh, material: Material, poses: Array, local: Transform3D, label: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size(): mm.set_instance_transform(i,poses[i]*local)
	var visual := MultiMeshInstance3D.new()
	visual.name=label
	visual.multimesh=mm
	visual.material_override=material
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual,true)

func _placard(words:String,at:Vector3,heading:float) -> void:
	var label:=Label3D.new()
	label.text=words
	label.position=at
	label.rotation.y=heading
	label.modulate=Color("dfe0cf")
	label.outline_modulate=Color("273030")
	label.pixel_size=.011
	label.font_size=32
	label.outline_size=3
	label.double_sided=false
	add_child(label)

func _details(grade:Callable) -> void:
	var bases: Array[Transform3D]=[]
	var rims: Array[Transform3D]=[]
	for q: Vector2 in [Vector2(91.17,29.2),Vector2(91.58,11.75),Vector2(91.25,-8.8),Vector2(91.52,-26.1)]:
		var y:=float(grade.call(q.x,q.y))
		bases.append(Transform3D(Basis.IDENTITY.scaled_local(Vector3(.27,.39,.27)),Vector3(q.x,y+.195,q.y)))
		rims.append(Transform3D(Basis.IDENTITY.scaled_local(Vector3(.36,.075,.36)),Vector3(q.x,y+.40,q.y)))
	var cylinder:=CylinderMesh.new()
	cylinder.height=1.0
	cylinder.top_radius=.5
	cylinder.bottom_radius=.5
	cylinder.radial_segments=8
	cylinder.rings=0
	_batch(cylinder,_color("4c534e"),bases,Transform3D.IDENTITY,"QuayMooringPosts")
	_batch(cylinder,_color("b3a16b"),rims,Transform3D.IDENTITY,"QuayReflectiveCaps")
	var p:=Vector3(-43,float(grade.call(-43.0,-33.75)),-33.75)
	var slats: Array[Transform3D]=[]
	for i in range(3):
		var r:=Basis(Vector3.UP,deg_to_rad(float(9+4*i)))
		for s in range(5):
			var q:=p+r*Vector3(float(i)*.035,.11+float(i)*.13,-.33+float(s)*.165)
			slats.append(Transform3D(r.scaled_local(Vector3(1.15,.038,.137)),q))
		for foot: float in [-.44,0.0,.44]:
			var q:=p+r*Vector3(foot+float(i)*.035,.048+float(i)*.13,0)
			slats.append(Transform3D(r.scaled_local(Vector3(.11,.092,.85)),q))
	_batch(BoxMesh.new(),_color("857055"),slats,Transform3D.IDENTITY,"EmptyPalletReturns")

## Original compact unloaded jack rolled under a loaded pallet on the dispatch apron.
func _dispatch_jack(grade:Callable)->void:
	var basis:=Basis(Vector3.UP,deg_to_rad(-13.))
	var p:=Vector3(35,0,-44)+basis*Vector3(.72,0,.12)
	p.y=float(grade.call(p.x,p.z))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cube:=BoxMesh.new()
	var wheel:=CylinderMesh.new()
	wheel.radial_segments=12
	wheel.rings=0
	wheel.height=1.
	wheel.top_radius=.5
	wheel.bottom_radius=.5
	var ochre:=Color("b78943")
	var rubber:=Color("30393a")
	var steel:=Color("657172")
	var wood:=Color("887456")
	var axle:=Basis(Vector3.BACK,PI*.5)
	for x:float in [-.205,.205]:
		_jack_mesh(st,cube,ochre,Vector3(x,.075,-.39),Vector3(.137,.067,.92))
		_jack_mesh(st,cube,steel,Vector3(x,.055,-.908),Vector3(.108,.043,.138),Basis(Vector3.RIGHT,-.26))
		_jack_mesh(st,wheel,rubber,Vector3(x,.038,-.76),Vector3(.076,.075,.076),axle)
	for x:float in [-.123,.123]:
		_jack_mesh(st,wheel,rubber,Vector3(x,.10,.215),Vector3(.20,.114,.20),axle)
		_jack_mesh(st,wheel,steel,Vector3(x+signf(x)*.058,.10,.215),Vector3(.082,.009,.082),axle)
	_jack_mesh(st,cube,ochre,Vector3(0,.135,.077),Vector3(.55,.136,.25))
	_jack_mesh(st,wheel,steel,Vector3(0,.247,.224),Vector3(.132,.224,.132))
	var a:=Vector3(0,.33,.24)
	var b:=Vector3(0,.862,.63)
	_jack_mesh(st,wheel,steel,(a+b)*.5,Vector3(.04,a.distance_to(b),.04),Basis(Quaternion(Vector3.UP,(b-a).normalized())))
	for x:float in [-.118,.118]:
		_jack_mesh(st,cube,rubber,Vector3(x,.906,.647),Vector3(.035,.126,.032),Basis(Vector3.RIGHT,-.18))
	_jack_mesh(st,cube,rubber,Vector3(0,.975,.656),Vector3(.264,.043,.038))
	for x:float in [-.365,0.,.365]:
		_jack_mesh(st,cube,wood,Vector3(x,.061,-.637),Vector3(.075,.122,.75))
	for i in 4:
		_jack_mesh(st,cube,wood.lightened(.025*float(i%2)),Vector3(0,.139,-.928+float(i)*.189),Vector3(.855,.033,.156))
	for x:float in [-.176,.176]:
		_jack_mesh(st,cube,Color("818274"),Vector3(x,.269,-.647),Vector3(.333,.225,.570))
		_jack_mesh(st,cube,Color("656b60"),Vector3(x,.387,-.647),Vector3(.342,.018,.58))
		_jack_mesh(st,cube,ochre,Vector3(x,.401,-.647),Vector3(.035,.013,.593))
	st.generate_normals()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.83
	st.set_material(mat)
	var m:=MeshInstance3D.new()
	m.name="DispatchPalletJackAndLoad"
	m.mesh=st.commit()
	m.transform=Transform3D(basis,p)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _jack_mesh(st:SurfaceTool,src:PrimitiveMesh,c:Color,p:Vector3,sz:Vector3,b:Basis=Basis.IDENTITY)->void:
	for v:Vector3 in src.get_faces():
		st.set_smooth_group(-1)
		st.set_color(c)
		st.add_vertex(p+b*(v*sz))
