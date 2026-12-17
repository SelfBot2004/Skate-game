extends Node3D
## Standalone asset example. No profile, updater or gameplay scripts.

func _ready() -> void:
	$Spillway.build()
	$Spillway.install_apron_preview()
	$Camera3D.look_at(Vector3(0.0, 2.0, 5.0))
