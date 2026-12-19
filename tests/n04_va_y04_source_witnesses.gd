extends SceneTree
const OLD:=preload("res://examples/breakwater_r74/n04_join/n04_y05_join.gd")
func _initialize()->void:
	var t:=OLD.new()
	t.grid=t.load_json(t.TERRAIN).grid
	t.n04_spans.assign([Vector2(17,65),Vector2(76,110),Vector2(139,165)])
	if not t._basin_prepare(t._basin_road_configuration()):
		t.free()
		quit(1)
		return
	var witness:Dictionary={}
	for s:Vector2 in [Vector2(17,65),Vector2(76,110)]:
		var portal:=65. if s.x==17. else 76.
		var data:=t._basin_build(s)
		if data.is_empty():
			t.free()
			quit(1)
			return
		var faces:Dictionary=data.parts.Carriageway
		var values:Dictionary={}
		for j:int in faces.coords.size():
			var uv:Vector2=faces.coords[j]
			if absf(uv.x-portal)>.0001:continue
			var p:Vector3=faces.faces[j]
			values["%.2f"%uv.y]=[p.x,p.y,p.z]
		if values.size()!=7:
			t.free()
			quit(1)
			return
		witness["%.0f"%portal]=values
	print("N04_OLD_NATIVE_PORTALS "+JSON.stringify(witness))
	t.free()
	quit()
