extends Node3D

var ready_ok := false
var docks: Node3D

func _ready() -> void:
	docks = preload("res://scripts/bd04_preview.gd").new()
	add_child(docks)
	ready_ok = docks.build()
