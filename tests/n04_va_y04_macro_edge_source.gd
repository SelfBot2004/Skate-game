extends SceneTree
## Export original N04 triangles detached from the real production mesh generator.
const NATIVE := preload("res://examples/breakwater_r74/n04_join/n04_y05_join.gd")
static func v(vv: Vector3) -> Array: return [vv.x,vv.y,vv.z]
func read() -> Array:
	var native := NATIVE.new()
	native.grid = native.load_json(native.TERRAIN).grid
	native.n04_spans.assign([Vector2(17.,65.),Vector2(76.,110.),Vector2(139.,165.)])
	if not native._basin_prepare(native._basin_road_configuration()):
		native.free()
		return []
	var result := []
	for pair: Dictionary in [{"span":Vector2(17.,65.),"clip":Vector2(58.,66.25)},{"span":Vector2(76.,110.),"clip":Vector2(74.75,85.)}]:
		var span: Vector2 = pair.span
		var clip: Vector2 = pair.clip
		var got := native._basin_build(span)
		if got.is_empty():
			native.free()
			return []
		for key: String in got.parts:
			var part:Dictionary = got.parts[key]
			for i:int in range(0,part.faces.size(),3):
				var lo := INF
				var hi := -INF
				for j:int in 3:
					lo=minf(lo,part.coords[i+j].x)
					hi=maxf(hi,part.coords[i+j].x)
				if lo<clip.x-.00001 or hi>clip.y+.00001: continue
				result.append([key,[v(part.faces[i]),v(part.faces[i+1]),v(part.faces[i+2])]])
	native.free()
	return result

func _initialize() -> void:
	var result := read()
	print("SOURCE "+JSON.stringify(result))
	quit(int(result.is_empty()))
