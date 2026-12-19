extends SceneTree
const SAMPLES := [
	["E03WestClosedQA","e03_central","E03CentralHolds",69.5,69.75],
	["E03MidClosedQA","e03_central","E03CentralHolds",89.75,89.5],
	["E05WestRecoveredQA","e05_west","E05WestHolds",12.5,12.25],
]
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var results := {}
	for r:Array in SAMPLES:
		var scene:Node3D=load("res://examples/breakwater_r74/BreakwaterR74"+str(r[0])+".tscn").instantiate()
		root.add_child(scene)
		for i in 8: await physics_frame
		var t:Node = scene.get_node("R74Terrain")
		var holds:Node = scene.get_node(r[2])
		if not holds.closed_ready or holds.installed.size()!=2 or scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()!=1:
			quit(2)
			return
		var rows:= {}
		for s:float in [r[3],r[4]]:
			var c:Vector3=t.call(r[1]+"_center_at",s)
			var n:Vector2=t.call(r[1]+"_right_at",s)
			var samples:=[]
			for u:float in [-5.45,-4.56,-3.67,-3.45,-1.75,0.,1.75,3.45,3.67,4.56,5.45]:
				var p:=c+Vector3(n.x,0.,n.y)*u
				var h:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.35,p-Vector3.UP*.4,1))
				samples.append(null if h.is_empty() else [u,str(h.collider.get_parent().name),h.position.y])
			rows[str(s)]={"xz":[c.x,c.z],"right":[n.x,n.y],"samples":samples}
		var caps:=[]
		for v:Dictionary in holds.installed.values():caps.append(v.station)
		results[r[0]]={"native_caps":caps,"rows":rows}
		scene.free()
	print("J19_PORTALS ",JSON.stringify(results))
	quit()
