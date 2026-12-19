extends Node3D
## Parked handling equipment on the existing LU02 pad. No floor, route,
## gate changes, or duplicate geometry outside this controlled interior.
const Forklift := preload("res://art/bd04/sketchfab/forklift.glb")
const Pallet := preload("res://art/bd04/freight/despatch/wooden-pallet.glb")
const SpareRack := preload("res://art/bd04/freight/spare_lashing/container-lashing-bar-rack-lod2.glb")
const PAD := Rect2(-6.4,-4.4,12.8,8.8)
const PROPS := [
	[&"ParkedForklift", Vector2(.05,-2.41), 0., Vector3(1.18,2.13,3.72), Forklift, 1],
	[&"StagePalletStackA", Vector2(5.22,-3.47), .11, Vector3(1.204,.4545,.803), Pallet, 3],
	[&"StagePalletStackB", Vector2(5.20,-2.00), -.10, Vector3(1.204,.303,.803), Pallet, 2],
	[&"SpareLashingRack", Vector2(-1.50,-3.76), 0., Vector3(1.282,3.661,.883), SpareRack, 1],
]
const PALLET_PITCH := .15147
var installed := false

func _ready() -> void:
	# Terrain generation and locked pad assembly are sibling dependencies.
	install.call_deferred()

func install() -> void:
	if installed:
		return
	var terrain := get_node_or_null("../R74Terrain")
	var pad := get_node_or_null("../LU02DispatchDressing") as Node3D
	if terrain == null or pad == null or not terrain.get("lu02_installed") or not pad.get("installed"):
		return
	for row: Array in PROPS:
		var p: Vector2 = row[1]
		var size: Vector3 = row[3]
		for i: float in [-1.,1.]:
			for j: float in [-1.,1.]:
				if not PAD.has_point(p+Vector2(i*size.x,j*size.z).rotated(-row[2])*.5):
					push_error("LU02 freight prop outside restricted zone")
					return
	for row: Array in PROPS:
		var prop := StaticBody3D.new()
		prop.name = row[0]
		prop.collision_mask = 0
		var p := pad.to_global(Vector3(row[1].x,0,row[1].y))
		add_child(prop)
		prop.global_position = Vector3(p.x,float(terrain.lu02_height_at(Vector2(p.x,p.z))),p.z)
		prop.global_rotation.y = pad.global_rotation.y+float(row[2])
		var h: float = float(terrain.lu02_height_at(Vector2(p.x+.05,p.z)))-float(terrain.lu02_height_at(Vector2(p.x-.05,p.z)))
		var z: float = float(terrain.lu02_height_at(Vector2(p.x,p.z+.05)))-float(terrain.lu02_height_at(Vector2(p.x,p.z-.05)))
		prop.global_basis = Basis(Quaternion(Vector3.UP,Vector3(-10.*h,1.,-10.*z).normalized()))*prop.global_basis
		var size: Vector3 = row[3]
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		collider.position.y = size.y*.5
		prop.add_child(collider)
		var asset: PackedScene = row[4]
		for i: int in range(row[5]):
			var model := asset.instantiate() as Node3D
			model.position.y = .0025+i*PALLET_PITCH if asset==Pallet else 0.
			prop.add_child(model)
	installed = true
