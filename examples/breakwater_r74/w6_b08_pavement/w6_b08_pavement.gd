extends "res://examples/breakwater_r74/w6_b14_pavement/w6_b14_pavement.gd"
## Standalone B08 frontage trial, not connected to a protected entrance or road.
func limits()->Vector2:return Vector2(-140.0,-114.5)
func label()->String:return "W6-B08"
func pavement_name()->String:return "W6B08PavementSolid"
func station_for_point(p:Vector3)->float:return p.x
func axis(x:float)->Vector2:return Vector2(x,308.)
