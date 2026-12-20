extends "res://examples/breakwater_r74/n06_reprofile/n06_reprofile_terrain.gd"

const LOCAL := Rect2(Vector2(-198., -40.), Vector2(6., 6.))

func cut_additional(polys:Array, cell:Rect2)->Array:
	if not LOCAL.intersects(cell,true):
		return []
	return super.cut_additional(polys,cell)
