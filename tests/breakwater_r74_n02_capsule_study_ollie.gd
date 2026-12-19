extends "res://tests/breakwater_r74_n02_native_ride.gd"
## Negative control for one explicitly named road collider.
## Read-only preview experiment; no scene-level setting or release.
func run() -> void:
	var scene_uri := DEFAULT_SCENE
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("res://"): scene_uri=arg
	var packed := load(scene_uri) as PackedScene
	if packed==null:
		quit(2)
		return
	scene=packed.instantiate() as Node3D
	root.add_child(scene)
	for i in 3: await step()
	terrain=scene.get_node("R74Terrain")
	paving=terrain.get_node_or_null("N02Carriageway/Collision") as StaticBody3D
	if paving==null:
		quit(2)
		return
	west_s=float(terrain.get("n02_start_s"))
	east_s=float(terrain.get("n02_end_s"))
	var tests: Array[Dictionary] = []
	var err: Array[Dictionary] = []
	for s: float in [100.5,116.5]:
		for u: float in [-1.25,1.25]:
			for dir: float in [-1.,1.]:
				var ar: Dictionary = await ollie(s,u,dir,false)
				var br: Dictionary = await ollie(s,u,dir,true)
				var same: bool = ar.trace==br.trace and ar.landed and br.landed and br.air>35 and br.apex>.7
				var metadata := {"s":s,"u":u,"dir":dir,"frames":br.air,"apex":br.apex,"landed":br.landed,"identical":ar.trace==br.trace,"pass":same}
				if not same: err.append(metadata)
				tests.append(metadata)
	print("N02_OLLIE_AB ",JSON.stringify({"trials":tests,"errors":err,"scene":scene_uri}))
	quit(0 if err.is_empty() else 1)

func ollie(s:float,u:float,dir:float,contact:bool) -> Dictionary:
	var point := at(s,u)
	var hit := ground(point,4.,-4.)
	if hit.is_empty() or hit.collider!=paving:
		return {"trace":[],"air":0,"apex":0.,"landed":false}
	var r := Rider.new()
	root.add_child(r)
	r.reset_at(hit.position+Vector3.UP*.302)
	r.velocity=Vector3.ZERO
	for i in 24: await step()
	if contact: r.rolling_contact_surface=paving
	r.heading=line_heading(s,dir)
	r.velocity=r.heading.slide(hit.normal).normalized()*2.5
	r.jump_requested=true
	var y0 := r.position.y
	var trace: Array = []
	var peak := 0.0
	var air := 0
	var landed := false
	for n in 96:
		await step()
		trace.append([r.global_position,r.velocity,r.is_on_floor()])
		peak=maxf(peak,r.position.y-y0)
		if not r.is_on_floor(): air+=1
		if r.is_on_floor() and air>10:
			landed=true
			break
	r.queue_free()
	await step()
	return {"trace":trace,"air":air,"apex":peak,"landed":landed}
