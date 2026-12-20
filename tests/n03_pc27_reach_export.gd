extends SceneTree
const OLD := "res://examples/breakwater_r74/n03_arm_reaches/N03ArmReachesQA.tscn"
const NEW := "res://examples/breakwater_r74/n03_pc27_reach/N03PC27ReachQA.tscn"

func _initialize()->void:
	var prior:=read_mesh(OLD)
	var candidate:=read_mesh(NEW)
	var exact:bool=not prior.is_empty() and not candidate.is_empty() and prior.retained==candidate.retained
	print("N03_PC27_EXPORT "+JSON.stringify({"unchanged_hard_triangles":exact,"prior":prior.get("cuts",[]),"candidate":candidate.get("cuts",[]),"new_cap":candidate.get("cap",[])}))
	quit(int(not exact))

func read_mesh(path:String)->Dictionary:
	var scene:Node=(load(path) as PackedScene).instantiate()
	var t:Node=scene.get_node("R74Terrain")
	t.grid=t.load_json(t.TERRAIN).grid
	if not t._closed_prepare(t._closed_road_configuration()):
		scene.free()
		return {}
	var mesh:Dictionary=t._closed_build(t.n03_spans[4])
	if mesh.is_empty():
		scene.free()
		return {}
	var held:Dictionary={}
	for key:String in mesh.parts:
		var part:Dictionary=mesh.parts[key]
		var faces:=PackedVector3Array()
		for i in range(0,part.faces.size(),3):
			if maxf(part.coords[i].x,maxf(part.coords[i+1].x,part.coords[i+2].x))>496.:
				continue
			for k in range(3):faces.append(part.faces[i+k])
		held[key]=faces
	var cut_polys: Array=[]
	for cut:Dictionary in mesh.cuts:
		var ring: Array=[]
		for v:Vector3 in cut.verts:ring.append([v.x,v.z])
		cut_polys.append(ring)
	var cap: Array=[]
	if path==NEW:
		var station:=500.75-.16
		var c:Vector3=t.n03_center_at(station)
		var n:Vector2=t.n03_right_at(station)
		var f:=Vector2(-n.y,n.x)*.09
		var xz:=Vector2(c.x,c.z)
		for v in [xz-n*4.53-f,xz+n*4.53-f,xz+n*4.53+f,xz-n*4.53+f]:
			cap.append([v.x,v.y])
	scene.free()
	return {"retained":held,"cuts":cut_polys,"cap":cap}
