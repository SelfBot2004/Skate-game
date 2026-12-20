extends SceneTree
const Road = preload("res://examples/breakwater_r74/e05_west_reach/e05_west_reach_terrain.gd")
func _initialize() -> void:
	var road:=Road.new()
	road.grid=road.load_json(road.TERRAIN).get("grid",{})
	if not road._e05_west_prepare():
		road.free()
		quit(2)
		return
	var old:=road._e05_west_build(Vector2(10.,31.))
	if old.is_empty():
		road.free()
		quit(2)
		return
	var archived := 0
	var fade := []
	var seam := {}
	for key in old.parts:
		var part: Dictionary=old.parts[key]
		for i in range(0,part.coords.size(),3):
			var rs: Array=[part.coords[i],part.coords[i+1],part.coords[i+2]]
			var fs: Array=[part.faces[i],part.faces[i+1],part.faces[i+2]]
			if rs.all(func(p: Vector2)->bool: return p.x<31.):
				archived+=1
			if not rs.any(func(p: Vector2)->bool: return p.x>31.):
				if rs.any(func(p: Vector2)->bool: return p.x==31.): archived+=1
			for j in range(3):
				if rs[j].x==31.:
					var p: Vector3=fs[j]
					seam[str(rs[j].y)]=[p.x,p.y,p.z]
			if rs.any(func(p: Vector2)->bool: return p.x>31.):
				if key!="TieInCaps" or rs.any(func(p:Vector2)->bool: return p.x<31.):
					road.free()
					quit(2)
					return
				fade.append(fs.map(func(p:Vector3)->Array: return [p.x,p.y,p.z]))
	var samples := []
	var worst := 0.
	for s in [31.,31.25,31.5,31.75,32.,32.25]:
		for u in [-5.46,-3.66,-3.5,0.,3.5,3.66,5.46]:
			var a:=road._e05_west_xyz(s,u,Vector2(10.,31.))
			var b:=road._e05_west_xyz(s,u,Vector2(10.,48.505))
			var mm:float=(b.y-a.y)*1000.
			samples.append([s,u,mm])
			worst=maxf(worst,absf(mm))
	var source:Dictionary={"scope":"actual old generator export without host/physics","old_fade_extent_s_m":[31.,32.25],"upstream_retained_source_triangle_count":archived,"old_upper_fade_faces":fade,"exact_s31_seam":seam,"sample_hard_minus_fade_mm":samples,"max_abs_sample_hard_minus_fade_mm":worst}
	road.free()
	print("E05_TERMINAL_SOURCE "+JSON.stringify(source))
	quit(0)
