extends "res://examples/breakwater_r74/frontage_walk_batch/frontage_walk.gd"
## Authored standalone walk used only by explicitly capped optional scenes.
@export var clear_width_m:float=2.
func walk_half_width()->float: return clear_width_m*.5
func pavement_name()->String: return String(name)+"Solid"
func _add_cap(title:String, station:float)->void:
	super._add_cap(title,station)
	var cap:StaticBody3D=caps[-1]
	var span:=Vector3(.12,1.14,clear_width_m+.32)
	((cap.get_child(0) as CollisionShape3D).shape as BoxShape3D).size=span
	((cap.get_child(1) as MeshInstance3D).mesh as BoxMesh).size=span
