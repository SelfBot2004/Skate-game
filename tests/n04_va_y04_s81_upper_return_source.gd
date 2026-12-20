extends "res://tests/n04_va_y04_mounted_cut_witness.gd"
## Export whole, unmodified intersecting triangles for the upper return audit beyond the last captured steep faces.
func extract(body: StaticBody3D, _region: Rect2) -> Array:
	var output: Array = []
	var region := Rect2(-81.10,222.40,1.95,2.00)
	for child: Node in body.get_children():
		var cs := child as CollisionShape3D
		if cs == null or cs.disabled or not cs.shape is ConcavePolygonShape3D:
			continue
		var faces: PackedVector3Array = cs.shape.get_faces()
		for i: int in range(0,faces.size(),3):
			var a := cs.to_global(faces[i])
			var b := cs.to_global(faces[i+1])
			var c := cs.to_global(faces[i+2])
			var bound := Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z))
			if bound.intersects(region,true):
				output.append([pos(a),pos(b),pos(c)])
	return output
