extends SceneTree
## Stock rider across the actual three-arm preview. No unlocking or controller patches.
const PREVIEW:="res://examples/breakwater_r74/j19_three_arm/BreakwaterJ19ThreeArmQA.tscn"
const Rider:=preload("res://scripts/rider.gd")
const ARMS:={"east":"E05West","north":"E03WestJoin","south":"E03MidJoin"}
const CAPS:={"E03WestJoinHolds":["E03Section01StartHold",28.16],
	"E03MidJoinHolds":["E03Section01EndHold",123.09],"E05WestHolds":["E05Section01EndHold",27.59]}
const START:=2.40
const TARGET:=2.0

func _initialize()->void: run.call_deferred()

func plane(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,y,p.y)

func cast(a:Vector3,b:Vector3,skip:Array[RID]=[])->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1,skip)
	return root.world_3d.direct_space_state.intersect_ray(q)

func get_floor(at:Vector2)->Dictionary:
	return cast(plane(at,6.),plane(at,-2.))

func rider_floor(p:Vector3,rid:RID,up:=.25,down:=-.8)->Dictionary:
	return cast(p+Vector3.UP*up,p+Vector3.UP*down,[rid])

func label(o:Node)->String:
	return String(o.get_parent().name) if o.name=="Collision" and o.get_parent()!=null else String(o.name)

func is_floor(h:Dictionary,arm:String)->bool:
	if h.is_empty() or h.normal.y<.70:return false
	var n:=label(h.collider)
	return n.begins_with(ARMS[arm]) or n.begins_with("J19Pad")

func one(t:Node,arm:String,direction:float,lateral:float)->Dictionary:
	var q:Dictionary=t.j19_portals[arm]
	var c:=Vector2(q.xz[0],q.xz[1])
	var u:=Vector2(q.right_xz[0],q.right_xz[1])
	var axis:=Vector2(q.inward_xz[0],q.inward_xz[1])
	var line:=c+u*lateral
	var hit:=get_floor(line-axis*direction*START)
	if not is_floor(hit,arm):
		return {"arm":arm,"direction":direction,"lateral_m":lateral,"strict":false,"missing_start":true}
	var r:=Rider.new()
	root.add_child(r)
	r.reset_at(hit.position+Vector3.UP*.302)
	r.velocity=Vector3.ZERO
	for i in 24:
		await physics_frame
		await process_frame
	var settled:=r.is_on_floor()
	var forward:=plane(axis*direction,0.)
	r.heading=forward
	r.velocity=forward.slide(hit.normal).normalized()*2.24
	var off_ground:Array[Dictionary]=[]
	var missing:=0
	var wrong_side:=0
	var wheel_misses:=0
	var speed_max:=0.
	var crossing:=false
	var distance:=-START
	var owners:={}
	var wheels:Array[MeshInstance3D]=[]
	for name:String in ["FL","FR","RL","RR"]:
		var w:=r.find_child("skateboard_wheel_"+name+"_mesh",true,false) as MeshInstance3D
		if w!=null:wheels.append(w)
	for tick in 210:
		var p:=r.global_position
		var aim:=plane(line+axis*direction*(TARGET+2.),p.y)-p
		r.throttle=.13 if r.velocity.length()<2.215 else 0.
		r.steer=clampf(r.heading.signed_angle_to(aim.normalized(),Vector3.UP)*2.25,-.8,.8) if aim.length()>.4 else 0.
		await physics_frame
		await process_frame
		p=r.global_position
		distance=(Vector2(p.x,p.z)-line).dot(axis)*direction
		speed_max=maxf(speed_max,r.velocity.length())
		var floor_hit:=rider_floor(p,r.get_rid())
		if not is_floor(floor_hit,arm):missing+=1
		else:owners[label(floor_hit.collider)]=true
		if not r.is_on_floor():
			off_ground.append({"tick":tick,"world":[p.x,p.y,p.z],"native_floor":label(floor_hit.collider) if not floor_hit.is_empty() else "", "since_seam_m":distance})
		for j in r.get_slide_collision_count():
			var collision:=r.get_slide_collision(j)
			if collision.get_normal().y<.70:wrong_side+=1
		if tick%3==0:
			for w:MeshInstance3D in wheels:
				wheel_misses+=int(not is_floor(rider_floor(w.global_position,r.get_rid(),.24,-.34),arm))
		if distance>=TARGET:
			crossing=true
			break
	r.queue_free()
	await process_frame
	var changed_owners:=owners.size()>=2
	var strict:=settled and crossing and changed_owners and off_ground.is_empty() and missing==0 and wrong_side==0 and wheels.size()==4 and wheel_misses==0
	return {"arm":arm,"direction":direction,"lateral_m":lateral,"settled_start":settled,"crossed":crossing,
		"strict":strict,"floor_flags":off_ground,"wrong_side":wrong_side,"missing_native_support":missing,"wheel_misses":wheel_misses,
		"wheels_found":wheels.size(),"floor_owners":owners.keys(),"distance_post_seam_m":distance,"peak_speed_mps":speed_max}

func run()->void:
	print("J19_STOCK_PHASE load")
	var ps:=load(PREVIEW) as PackedScene
	if ps==null:
		quit(2)
		return
	var scene:=ps.instantiate()
	print("J19_STOCK_PHASE mount")
	root.add_child(scene)
	for i in 16:
		await physics_frame
	var terrain:=scene.get_node("R74Terrain")
	if not (terrain.get("j19_ready")==true and terrain.get("e03_mid_join_installed")==true and terrain.get("e03_join_installed")==true and terrain.get("e05_west_installed")==true):
		printerr("Original held three-arm host could not be mounted")
		quit(2)
		return
	print("J19_STOCK_PHASE ready")
	var stops:=0
	for id:String in CAPS:
		var gate:Node=scene.get_node(id)
		var key:String=CAPS[id][0]
		if not gate.closed_ready or gate.installed.size()!=1 or not gate.installed.has(key):
			continue
		var d:Dictionary=gate.installed[key]
		if absf(d.station-float(CAPS[id][1]))>.0001:continue
		var axis:Vector2=d.axis
		var outward:=Vector2(-axis.y,axis.x)
		for offset:float in [-5.9,-3.5,0.,3.5,5.9]:
			var p:Vector2=d.xz+axis*offset
			for signum:float in [-1.,1.]:
				var h:=cast(plane(p+outward*.55*signum,d.bottom+.63),plane(p-outward*.55*signum,d.bottom+.63))
				stops+=int(not h.is_empty() and h.collider==d.body)
	var results:Array[Dictionary]=[]
	var reached:=0
	var strict:=0
	for arm:String in ARMS:
		for signum:float in [-1.,1.]:
			for offset:float in [-.9,0.,.9]:
				var a:=await one(terrain,arm,signum,offset)
				results.append(a)
				reached+=int(a.get("crossed",false))
				strict+=int(a.strict)
		print("J19_STOCK_PHASE completed "+arm)
	print("J19_THREE_ARM_STOCK "+JSON.stringify({"scope":"NATIVE_HELD_PORTAL_CONTROLLER_ONLY_NO_ROUTE_OPENING",
		"crossed":reached,"strict_pass":strict,"trials":results.size(),"original_cap_rays_passed":stops,"cases":results}))
	quit(int(strict!=18 or stops!=30))
