extends Node3D
## Non-live elevated service fittings on the B11 Power and Pump House east gable.
const PARTS := preload("res://art/bd04/plant_b26/pump-service-pole-parts.glb")
var installed := false

func _ready() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var wall := get_node_or_null("../R71Architecture/B11/east") as Node3D
	if wall == null or not wall.global_position.is_equal_approx(Vector3(8.,.144,302.)):
		return
	if not wall.global_basis.z.is_equal_approx(Vector3.RIGHT) or not wall.has_node("Wall"):
		return
	var green := _material(Color("#556459"), .32, .74)
	var zinc := _material(Color("#929891"), .62, .76)
	var dark := _material(Color("#333733"), .35, .86)
	var ochre := _material(Color("#bc8e3f"), .24, .72)
	var cabinet := _station("WeatherproofFeederEnclosure", 2.864, 299.6, wall)
	_box(cabinet, "SteelBackPlate", Vector3(0.,0.,.009), Vector3(.96,.91,.028), zinc)
	_box(cabinet, "FoldedEnclosure", Vector3(0.,0.,.10), Vector3(.84,.78,.193), green)
	_box(cabinet, "RecessedDoorPanel", Vector3(0.,-.012,.201), Vector3(.728,.67,.022), green)
	_box(cabinet, "RainDrip", Vector3(0.,.41,.115), Vector3(.91,.034,.221), zinc)
	for y:float in [-.21,.21]:
		_box(cabinet, "Hinge", Vector3(-.356,y,.22), Vector3(.035,.107,.036), zinc)
	_box(cabinet, "QuarterTurnLatch", Vector3(.296,-.01,.225), Vector3(.07,.125,.025), dark)
	_box(cabinet, "OchreInspectionPlate", Vector3(-.07,.145,.221), Vector3(.41,.113,.012), ochre)
	var text := Label3D.new()
	text.text = "PUMP SERVICE  •  PS-11"
	text.font_size = 36
	text.pixel_size = .00104
	text.outline_size = 0
	text.modulate = Color("#282b24")
	text.position = Vector3(-.07,.143,.229)
	cabinet.add_child(text)
	var tray := _station("CoveredServiceTray", 3.58, 301.72, wall)
	_box(tray, "FoldedChannel", Vector3(0.,0.,.045), Vector3(5.44,.116,.092), zinc)
	_box(tray, "SealedCover", Vector3(0.,.026,.094), Vector3(5.44,.055,.013), green)
	for x:float in [-2.47,-1.24,0.,1.24,2.47]:
		_box(tray, "SupportSaddle", Vector3(x,-.016,.038), Vector3(.079,.204,.084), dark)
	var heads := _station("TwoWeatherproofTerminationHeads", 3.10, 304.17, wall)
	_box(heads, "HeadBoard", Vector3(0.,0.,.009), Vector3(.88,.77,.03), green)
	_box(heads, "HeadRainHood", Vector3(0.,.348,.116), Vector3(.94,.042,.226), zinc)
	_box(heads, "HeadSupport", Vector3(0.,-.112,.091), Vector3(.79,.079,.167), dark)
	var kit := PARTS.instantiate()
	var socket := kit.get_node("PorcelainSocket") as MeshInstance3D
	for x:float in [-.215,.215]:
		var piece := socket.duplicate() as MeshInstance3D
		piece.name = "Pack06BlankedSocket"
		piece.position = Vector3(x,0.,.101)
		heads.add_child(piece)
		_box(heads, "RearMountingPad", Vector3(x,0.,.047), Vector3(.22,.24,.081), zinc)
	kit.free()
	installed = true

func _station(label:String,y:float,z:float,wall:Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = label
	add_child(node)
	node.global_transform = Transform3D(wall.global_basis, Vector3(wall.global_position.x,y,z))
	return node

func _material(color:Color, metallic:float, roughness:float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat

func _box(parent:Node3D,label:String,p:Vector3,size:Vector3,m:Material) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = m
	part.name = label
	part.mesh = mesh
	part.position = p
	parent.add_child(part)
