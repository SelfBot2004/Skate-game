extends "res://examples/breakwater_r74/terrain/n04_basin_terrain.gd"
const RECOVERED_P03 := 1
const RECOVERED_E01 := 2
const RECOVERED_E05 := 4

func _recovered_road_mask() -> int:
	return RECOVERED_P03

var p03_spans:Array[Vector2]=[Vector2(299.25,309.25)]
var p03_installed:bool:
	get:return n03_installed and has_node("N03P03Carriageway")

func p03_center_at(s:float)->Vector3:
	return n03_center_at(s)
func p03_right_at(s:float)->Vector2:
	return n03_right_at(s)
func p03_surface_y(s:float,u:float)->float:
	return n03_surface_y(s,u)
func _closed_road_configuration()->Dictionary:
	var cfg:=super._closed_road_configuration()
	if (_recovered_road_mask() & RECOVERED_P03) == 0:
		return cfg
	cfg.spans=n03_spans.duplicate()
	cfg.spans.append_array(p03_spans)
	cfg.spans.sort_custom(func(a:Vector2,b:Vector2):return a.x<b.x)
	cfg.prefixes.insert(3,"N03P03")
	return cfg
