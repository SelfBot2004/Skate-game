extends Node3D
## Exact mount paths in the combined closed QA district. Refuse all mounts if
## any inherited physical closure, survey position or dimension has changed.
const HOSTS := [
	["H03ClosedPerimeter/HeldPanel_1_10", "H03  /  E10", "BOWL SURVEY", Vector2(-161.65,191.54), -1, .29],
	["LU02DispatchDressing/NorthFence", "LU02  /  N01", "FENCE REGISTER", Vector2(-458,-13.94), -1, .51],
	["WorkshopDressing/SouthBoundary/Screen04", "Y04  /  S04", "WORKSHOP ASSET", Vector2(-122.67,252.78), 1, .38],
]
const BORDER := Color("#4f5855")
const ENAMEL := Color("#293e42")
const PIGMENT := Color("#a98d57")
const STEEL := Color("#929793")
const LETTER := Color("#ede3c7")
var installed := false
var palette: Dictionary
func _ready() -> void:
	_bind.call_deferred()

func _bind() -> void:
	var site:=get_parent()
	if not site or not site.get_node_or_null("R74Terrain"): return
	var bowl_guard:=site.get_node_or_null("H03ClosedPerimeter")
	var warehouse:=site.get_node_or_null("LU02DispatchDressing")
	var yard:=site.get_node_or_null("WorkshopDressing")
	if bowl_guard==null or warehouse==null or yard==null or not bowl_guard.installed or not warehouse.installed or not yard.installed:
		return
	if site.get_node_or_null("LU02DispatchDressing/StaffGateLocked")==null or site.get_node_or_null("WorkshopDressing/LockedServiceGate")==null:
		return
	var shapes: Array[CollisionShape3D] = []
	for spec in HOSTS:
		var body := site.get_node_or_null(spec[0]) as StaticBody3D
		if body==null or body.collision_layer!=1: return
		var found: CollisionShape3D
		for node in body.get_children():
			if node is CollisionShape3D and not node.disabled and node.shape is BoxShape3D:
				found=node
				break
		if found==null: return
		var box := found.shape as BoxShape3D
		var world := found.global_position
		if Vector2(world.x,world.z).distance_to(spec[3])>.30 or box.size.y<1.30 or box.size.x<1.3 or box.size.z<.11:
			return
		shapes.append(found)
	for i in shapes.size():
		_plate(i,shapes[i])
	installed = true

func _plate(i: int, mount: CollisionShape3D) -> void:
	var line: Array=HOSTS[i]
	var shape:=mount.shape as BoxShape3D
	var leaf:=Node3D.new()
	leaf.name = ["H03EastRegistration","LU02NorthRegister","Y04SouthRegister"][i]
	add_child(leaf)
	var face := float(line[4])
	leaf.global_transform = mount.global_transform.rotated_local(Vector3.UP, PI if face<0 else 0.0)
	leaf.set_meta("blocker",get_path_to(mount))
	var z := shape.size.z*.50
	var y := float(line[5])
	var width := .775 if i==0 else .88
	_panel(leaf,"RearEnamelCarrier",Vector3(0,y,z-.021),Vector3(width,.350,.020),BORDER,.25)
	_panel(leaf,"InsetEnamelSurface",Vector3(0,y,z-.009),Vector3(width-.033,.309,.011),ENAMEL,.17)
	_panel(leaf,"CastOchreTrim",Vector3(0,y+.092,z-.005),Vector3(width-.047,.022,.006),PIGMENT,.22)
	for x:float in [-1.,1.]:
		for v:float in [-1.,1.]:
			var cap:=CylinderMesh.new()
			cap.top_radius=.011; cap.bottom_radius=.011
			cap.height=.006; cap.radial_segments=12
			_part(leaf,"DomeRivet",Vector3(x*(width*.5-.034),y+v*.120,z-.005),cap,STEEL,.54,Vector3(PI*.5,0,0))
	_readable(leaf,"AssetCode",line[1],Vector3(0,y+.036,z-.0008),42,.00178)
	_readable(leaf,"AssetType",line[2],Vector3(0,y-.064,z-.0008),32,.00145)

func _readable(parent: Node3D,id:String,message:String,point:Vector3,font:int,pixel:float) -> void:
	var label := Label3D.new()
	label.name=id
	label.text=message
	label.position=point
	label.font_size=font
	label.pixel_size=pixel
	label.modulate=LETTER
	label.outline_size=0
	label.double_sided=false
	parent.add_child(label)

func _panel(parent:Node3D,id:String,p:Vector3,size:Vector3,tint:Color,metal:float) -> void:
	var shape:=BoxMesh.new()
	shape.size=size
	_part(parent,id,p,shape,tint,metal,Vector3.ZERO)

func _part(parent: Node3D,id:String,p:Vector3,asset:PrimitiveMesh,tint:Color,metal:float,rotation:Vector3) -> void:
	if not palette.has(tint):
		var m:=StandardMaterial3D.new()
		m.albedo_color=tint; m.metallic=metal; m.roughness=.64
		palette[tint]=m
	asset.material=palette[tint]
	var part:=MeshInstance3D.new()
	part.name=id
	part.mesh=asset
	part.position=p
	part.rotation=rotation
	parent.add_child(part,true)
