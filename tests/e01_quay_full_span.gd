extends "res://tests/e01_quay_join_gate.gd"
## Separate full-length floor trace to keep focused cap/comparison fixture fast.

func run()->void:
	var scene:Node3D=load(TRIAL).instantiate()
	root.add_child(scene)
	for i in 36:await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.quay_bridge_ready,"native bridge and both previous roads available")
	var max_delta:=0.
	if t.quay_bridge_ready:
		for i in 365:
			var at:=lerpf(96.76,169.95,float(i)/364.)
			for u:float in [-3.51,-1.71,-.22,0.,.22,1.64,3.53,3.97,4.41,5.37]:
				var p:=point(t,at,u)
				var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
				var delta:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
				var who:=String(hit.collider.get_parent().name) if not hit.is_empty() else ""
				check((who.begins_with(ID) or who.begins_with("E01East")) and delta<=.008,
					["full road and positive footway",at,u,delta,who])
				if is_finite(delta):max_delta=maxf(max_delta,delta)
	print("E01_QUAY_FULL ",JSON.stringify({"checks":checks,"failures":errors.slice(0,20),"failure_count":errors.size(),
		"configured_s_m":[96.5,170.25],"sampled_s_m":[96.76,169.95],"max_floor_delta_mm":max_delta*1000.}))
	quit(int(not errors.is_empty()))
