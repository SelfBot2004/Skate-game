extends Node3D
## Protected interior only; no new terrain, outside props or gate interaction.
const Pallet := preload("res://art/bd04/freight/despatch/wooden-pallet.glb")
const Drain := preload("res://art/bd04/freight/despatch/covered-drain-channel-2-m.glb")
const PALLET_H := 0.15147
const STACKS := [
	[Vector2(-5.48, 2.65), 0.10, 4],
	[Vector2(-3.84, 3.08), -0.09, 3],
	[Vector2(-2.22, 3.49), 0.17, 2],
]

func _ready() -> void:
	for i in STACKS.size():
		var p: Array = STACKS[i]
		var stack := StaticBody3D.new()
		stack.name = "ReturnStack%d" % (i+1)
		stack.position = Vector3(p[0].x,0.0,p[0].y)
		stack.rotation.y = p[1]
		stack.collision_mask = 0
		add_child(stack)
		for level: int in range(p[2]):
			var board := Pallet.instantiate() as Node3D
			board.position.y = 0.0025+level*PALLET_H
			stack.add_child(board)
		var s := BoxShape3D.new()
		s.size = Vector3(1.2,float(p[2])*PALLET_H,0.801)
		var collider := CollisionShape3D.new()
		collider.position.y = s.size.y*0.5
		collider.shape = s
		stack.add_child(collider)
	# Pavement remains the ride surface. Just the 2 mm finished top is visible.
	var drain := Drain.instantiate() as Node3D
	drain.name = "FlushStaffThresholdChannel"
	drain.position = Vector3(5.96,0.0005,2.2)
	drain.rotation_degrees.y = 90
	add_child(drain)
	var sign := Label3D.new()
	sign.name = "ReturnPalletMark"
	sign.text = "EMPTY PALLET RETURNS"
	sign.position = Vector3(-3.9,0.012,2.03)
	sign.rotation_degrees.x = -90
	sign.font_size = 38
	sign.pixel_size = 0.005
	sign.outline_size = 0
	sign.modulate = Color(0.85,0.63,0.28)
	add_child(sign)
