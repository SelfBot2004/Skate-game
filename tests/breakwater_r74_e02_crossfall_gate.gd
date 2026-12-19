extends SceneTree
const SCENE := "res://examples/breakwater_r74/BreakwaterR74E02QA.tscn"
## Measure the actual running surface and top of kerb. No sampled grade
## certifies a drainage network, junction, ramp or public accessibility.

func _initialize()->void:
	run.call_deferred()

func ground(space:PhysicsDirectSpaceState3D,p:Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.4,p-Vector3.UP*1.1,1))

func run()->void:
	var pack:=load(SCENE) as PackedScene
	if pack==null:quit(2);return
	var scene:=pack.instantiate() as Node3D
	root.add_child(scene)
	for i in 9:
		await physics_frame
		await process_frame
	var t:=scene.get_node("R74Terrain")
	if not bool(t.get("e02_installed")):quit(2);return
	var min_cross:=INF
	var max_cross:=0.
	var min_up:=INF
	var max_up:=0.
	var errors:Array=[]
	var rows:=0
	var world:=scene.get_world_3d().direct_space_state
	for span:Vector2 in t.get("e02_spans"):
		var s:=span.x+1.6
		while s<span.y-1.3:
			var c:Vector3=t.e02_center_at(s)
			var n:Vector2=t.e02_right_at(s)
			var axis:=Vector3(n.x,0.,n.y)
			var actual:=ground(world,c)
			for sign_side: float in [-1.,1.]:
				var edge:=ground(world,c+axis*sign_side*3.54)
				var walk:=ground(world,c+axis*sign_side*3.99)
				var ext:=ground(world,c+axis*sign_side*5.40)
				if actual.is_empty() or edge.is_empty() or walk.is_empty() or ext.is_empty():
					if errors.size()<10:errors.append(["missing surface",s,sign_side])
					continue
				var cross: float=(actual.position.y-edge.position.y)/3.54
				var up: float=walk.position.y-edge.position.y
				min_cross=minf(cross,min_cross)
				max_cross=maxf(cross,max_cross)
				min_up=minf(up,min_up)
				max_up=maxf(up,max_up)
				if not str(edge.collider.get_parent().name).contains("Carriageway") or not str(walk.collider.get_parent().name).contains("Footway") or not str(ext.collider.get_parent().name).contains("Footway") or cross<.014 or cross>.025 or up<.101 or up>.145:
					if errors.size()<10:errors.append([s,sign_side,cross,up,str(edge.collider.get_parent().name),str(walk.collider.get_parent().name)])
				rows+=1
			s+=1.67
	print("E02_CROSSFALL ",JSON.stringify({"passed":errors.is_empty() and rows>60,"sides_measured":rows,
		"crossfall_pct":[100.*min_cross,100.*max_cross],"observed_height_mm":[1000.*min_up,1000.*max_up],"errors":errors}))
	quit(0 if errors.is_empty() and rows>60 else 1)
