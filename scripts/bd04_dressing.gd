extends Node3D
## Isolated loadable dressing. All geometry is decorative/noncolliding.
## Supply actual ground height as callable (east, north) -> engine-local Y.
## Offset this Node3D into the chosen course; don't add a map offset in the callback.
const LIGHT_BUDGET := 2
const STAFF_VAN := preload("res://art/bd04/sketchfab/van.glb")
const NEARBY_M := 36.0
const STYLES := {
	"iron": Color("#404c51"), "zinc": Color("#86928c"), "glass": Color("#294653"),
	"rubber": Color("#22282c"), "dock_yellow": Color("#a99b42"), "wood": Color("#6d5840"),
	"cable": Color("#34302b"), "bin_blue": Color("#435968"), "van": Color("#97a6a3"),
	"car_blue": Color("#405a70"), "car_red": Color("#764943"), "fixture": Color("#bcaa79")
}
var _groups: Dictionary = {}
var _fixture_material: StandardMaterial3D
var _light_poses: Array[Transform3D] = []
var _lights: Array[SpotLight3D] = []
var _focus: Node3D
var _dusk := false
var _tick := 0.0
var _cube := BoxMesh.new()
var _post := CylinderMesh.new()

func _ready() -> void:
	set_process(false)

func build(plan: Dictionary, ground_height := Callable()) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_groups.clear()
	_light_poses.clear()
	_lights.clear()
	_post.radial_segments = 8
	_post.rings = 0
	_post.top_radius = 0.5
	_post.bottom_radius = 0.5
	_post.height = 1.0
	for p in plan.get("props", []):
		var x := float(p.x)
		var n := float(p.z)
		var base := Vector3(x,_height(ground_height,x,n),-n)
		_prop(String(p.kind),base,deg_to_rad(float(p.yaw_deg)),String(p.id))
	for p in plan.get("lamps", []):
		var x := float(p.x)
		var n := float(p.z)
		_lamp(Vector3(x,_height(ground_height,x,n),-n),float(p.height),Vector2(float(p.lit_x)-x,n-float(p.lit_z)),String(p.kind))
	for key in _groups:
		var group: Dictionary = _groups[key]
		var material := StandardMaterial3D.new()
		material.albedo_color = STYLES[group.style]
		material.roughness = 0.8
		if group.style == "fixture":
			_fixture_material = material
			material.emission = Color("#ffd197")
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = _post if group.post else _cube
		batch.instance_count = group.xforms.size()
		for i in group.xforms.size():
			batch.set_instance_transform(i,group.xforms[i])
		var nodes := MultiMeshInstance3D.new()
		nodes.name = "BD04_" + String(key)
		nodes.multimesh = batch
		nodes.material_override = material
		nodes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nodes)
	for i in LIGHT_BUDGET:
		var light := SpotLight3D.new()
		light.visible = false
		light.shadow_enabled = false
		light.spot_range = 22.0
		light.spot_angle = 38.0
		light.spot_attenuation = 1.4
		light.light_energy = 1.20
		light.light_color = Color("#ffdaaf")
		add_child(light)
		_lights.append(light)
	_refresh_lights()

func _height(ground: Callable, x: float, n: float) -> float:
	if ground.is_valid():
		var y: Variant = ground.call(x,n)
		if (y is float or y is int) and is_finite(float(y)):
			return float(y)
	# Standalone preview fallback only: north apron follows terrace.
	return 1.2 * smoothstep(58.0,70.0,n)

func set_preview_dusk(active: bool, focus: Node3D = null) -> void:
	_dusk = active
	_focus = focus
	set_process(active and is_instance_valid(focus))
	_refresh_lights()

func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 0.16:
		_tick = 0.0
		_refresh_lights()

func _refresh_lights() -> void:
	if is_instance_valid(_fixture_material):
		_fixture_material.emission_enabled = _dusk
		_fixture_material.emission_energy_multiplier = 1.5
	for lamp in _lights:
		lamp.visible = false
	if not _dusk or not is_instance_valid(_focus):
		return
	var pos := to_local(_focus.global_position)
	var ids: Array[int] = [-1,-1]
	var dist: Array[float] = [NEARBY_M * NEARBY_M,NEARBY_M * NEARBY_M]
	for i in _light_poses.size():
		var from := _light_poses[i].origin
		var dd := Vector2(from.x-pos.x,from.z-pos.z).length_squared()
		if dd < dist[0]:
			ids[1] = ids[0]
			dist[1] = dist[0]
			ids[0] = i
			dist[0] = dd
		elif dd < dist[1]:
			ids[1] = i
			dist[1] = dd
	for i in _lights.size():
		if ids[i] >= 0:
			_lights[i].transform = _light_poses[ids[i]]
			_lights[i].visible = true

func _instance(style: String, pos: Vector3, dim: Vector3, orient := Basis.IDENTITY, is_post := false) -> void:
	# Group once by material and prototype; no one-node-per-prop draw overhead.
	var key := style + ("_rod" if is_post else "_box")
	if not _groups.has(key):
		_groups[key] = {"style":style,"post":is_post,"xforms":[]}
	_groups[key].xforms.append(Transform3D(orient.scaled_local(dim),pos))

func _lamp(base: Vector3, h: float, xy: Vector2, category: String) -> void:
	var dir := Vector3(xy.x,0.0,xy.y).normalized()
	if dir.length_squared() < 0.1:
		dir = Vector3.FORWARD
	var mast := "mast" in category
	var yaw := atan2(dir.x,dir.z)
	var basis := Basis(Vector3.UP,yaw)
	var size := 0.22 if mast else 0.105
	var arm := 0.68 if mast else 0.92
	_instance("iron",base+Vector3.UP*h*0.5,Vector3(size,h,size),Basis.IDENTITY,true)
	_instance("zinc",base+Vector3.UP*0.065,Vector3(size+0.14,0.13,size+0.14),Basis.IDENTITY,true)
	var top := base+Vector3.UP*(h-0.12)
	_instance("iron",top+dir*(arm*0.45),Vector3(size*0.75,size*0.75,arm),basis)
	var lens := top+dir*arm
	_instance("iron",lens,Vector3(0.43,0.14,0.57) if mast else Vector3(0.25,0.10,0.53),basis)
	_instance("fixture",lens-Vector3.UP*0.063,Vector3(0.34,0.046,0.45) if mast else Vector3(0.19,0.036,0.43),basis)
	var glow := lens-Vector3.UP*0.12
	var tgt := base+dir*clampf(xy.length(),3.1,14.0)
	_light_poses.append(Transform3D(Basis.looking_at(tgt-glow),glow))

func _prop(kind: String, base: Vector3, yaw: float, id: String) -> void:
	var facing := Basis(Vector3.UP,yaw)
	var bp := func(local: Vector3): return base+facing*local
	match kind:
		"gate sign":
			for side in [-0.58,0.58]:
				_instance("zinc",bp.call(Vector3(side,1.04,0)),Vector3(0.078,2.08,0.078),facing,true)
			_instance("iron",bp.call(Vector3(0,1.65,0)),Vector3(1.54,0.65,0.08),facing)
			_instance("dock_yellow",bp.call(Vector3(0,1.65,0.046)),Vector3(1.42,0.52,0.017),facing)
			for h in [1.77,1.64,1.54]:
				_instance("iron",bp.call(Vector3(0,h,0.057)),Vector3(0.95,0.019,0.013),facing)
		"bollard pair":
			for side in [-0.60,0.60]:
				_instance("iron",bp.call(Vector3(side,0.44,0)),Vector3(0.15,0.88,0.15),facing,true)
				_instance("dock_yellow",bp.call(Vector3(side,0.73,0)),Vector3(0.157,0.18,0.157),facing,true)
		"gate cabinet":
			_instance("iron",bp.call(Vector3(0,0.14,0)),Vector3(0.45,0.28,0.44),facing)
			_instance("zinc",bp.call(Vector3(0,0.59,0)),Vector3(0.61,0.62,0.44),facing)
			_instance("dock_yellow",bp.call(Vector3(0,0.67,0.228)),Vector3(0.13,0.10,0.01),facing)
		"cable reel":
			var turn := facing*Basis(Vector3.FORWARD,PI*0.5)
			_instance("cable",bp.call(Vector3(0,0.56,0)),Vector3(0.74,0.60,0.74),turn,true)
			for x in [-0.34,0.34]:
				_instance("wood",bp.call(Vector3(x,0.56,0)),Vector3(1.12,0.10,1.12),turn,true)
		"bin cluster":
			for x in [-0.49,0.37]:
				_instance("bin_blue",bp.call(Vector3(x,0.53,0.09*x)),Vector3(0.66,0.92,0.57),facing)
				_instance("iron",bp.call(Vector3(x,1.04,0.09*x)),Vector3(0.70,0.10,0.63),facing)
		"parked van", "parked car":
			var van := kind == "parked van"
			var car:Node3D=STAFF_VAN.instantiate() if van else _unbranded_staff_car(id)
			car.name="Imported_"+id
			add_child(car)
			car.position=base
			car.rotation.y=yaw-PI*.5+(PI if id=="D09" else 0.)
			for mesh in car.find_children("*","MeshInstance3D",true,false):
				mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for slot:int in mesh.mesh.get_surface_count():
					var material:Material=mesh.mesh.surface_get_material(slot)
					if material is StandardMaterial3D and ((not van and material.resource_name=="Material") or (van and material.resource_name=="Shvan92_bodymat")):
						var paint:=material.duplicate() as StandardMaterial3D
						paint.albedo_color=Color("aeb8ae") if van else (Color("526a82") if id=="D08" else Color("7d4d44"))
						paint.metallic=.28
						paint.roughness=.67
						mesh.set_surface_override_material(slot,paint)
			var body:=StaticBody3D.new()
			body.name="ParkedCarBody"
			body.collision_layer=1
			body.collision_mask=0
			car.add_child(body)
			var cb:=BoxShape3D.new()
			cb.size=Vector3(1.90,.85,4.35) if van else Vector3(1.68,.75,3.62)
			var hit:=CollisionShape3D.new()
			hit.position.y=.46
			hit.shape=cb
			body.add_child(hit)
			var roof_hit:=CollisionShape3D.new()
			var roof_box:=BoxShape3D.new()
			roof_box.size=Vector3(1.83,.92,2.60) if van else Vector3(1.42,.76,1.70)
			roof_hit.position=Vector3(0,1.30,-.32) if van else Vector3(0,1.22,-.29)
			roof_hit.shape=roof_box
			body.add_child(roof_hit)
			return

# Original badge-free compact car for the redistributable map preview.
func _unbranded_staff_car(id: String) -> Node3D:
	var car := Node3D.new()
	var paint := Color("526a82") if id == "D08" else Color("7d4d44")
	_car_box(car, Vector3(1.67,.52,3.62), Vector3(0,.51,0), paint, "Body")
	_car_box(car, Vector3(1.36,.48,1.83), Vector3(0,.97,-.16), Color("293f49"), "Glazing")
	_car_box(car, Vector3(1.45,.11,1.87), Vector3(0,1.21,-.19), paint, "Roof")
	for side: float in [-1.0, 1.0]:
		_car_box(car, Vector3(.055,.45,.09), Vector3(side*.69,.98,.13), paint, "Door pillar")
		_car_box(car, Vector3(.38,.16,.045), Vector3(side*.58,.53,1.822), Color("cad1c3"), "Headlamp")
		_car_box(car, Vector3(.34,.13,.046), Vector3(side*.60,.55,-1.823), Color("b94233"), "Tail lamp")
		for axle: float in [-1.12, 1.12]:
			var wheel := MeshInstance3D.new()
			var tire := CylinderMesh.new()
			tire.top_radius = .32
			tire.bottom_radius = .32
			tire.height = .22
			tire.radial_segments = 12
			wheel.mesh = tire
			wheel.rotation.z = PI * .5
			wheel.position = Vector3(side*.76,.32,axle)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color("20242a")
			wheel.material_override = rubber
			car.add_child(wheel)
	return car

func _car_box(parent: Node3D, size: Vector3, position_: Vector3, colour: Color, part: String) -> void:
	var model := MeshInstance3D.new()
	model.name = part
	var shape := BoxMesh.new()
	shape.size = size
	model.mesh = shape
	var finish := StandardMaterial3D.new()
	finish.albedo_color = colour
	finish.roughness = .62
	model.material_override = finish
	model.position = position_
	parent.add_child(model)
