extends SceneTree
## Exact source geometry in an isolated fixture. Default rider unchanged;
## the separate generated variant is for diagnostics only.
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

func one(t:Node,arm:String,direction:float,lateral:float,force:bool)->Dictionary:
	var q:Dictionary=t.j19_portals[arm]
	var c:=Vector2(q.xz[0],q.xz[1])
	var u:=Vector2(q.right_xz[0],q.right_xz[1])
	var axis:=Vector2(q.inward_xz[0],q.inward_xz[1])
	var line:=c+u*lateral
	var hit:=get_floor(line-axis*direction*START)
	if not is_floor(hit,arm):
		return {"arm":arm,"direction":direction,"lateral_m":lateral,"strict":false,"missing_start":true}
	var r:CharacterBody3D=Rider.new() if not force else load("res://tests/diagnostics/e03_normal_load_candidate.gd").new()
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
	var solver_events:Array[Dictionary]=[]
	var wheels:Array[MeshInstance3D]=[]
	for name:String in ["FL","FR","RL","RR"]:
		var w:=r.find_child("skateboard_wheel_"+name+"_mesh",true,false) as MeshInstance3D
		if w!=null:wheels.append(w)
	for tick in 210:
		var p:=r.global_position
		var aim:=plane(line+axis*direction*(TARGET+2.),p.y)-p
		r.throttle=.13 if r.velocity.length()<2.215 else 0.
		r.steer=clampf(r.heading.signed_angle_to(aim.normalized(),Vector3.UP)*2.25,-.8,.8) if aim.length()>.4 else 0.
		var incoming:=r.velocity
		var floor_before:=r.is_on_floor()
		var normal_before:=r.get_floor_normal() if floor_before else Vector3.ZERO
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
		var slides:Array=[]
		for j in r.get_slide_collision_count():
			var collision:=r.get_slide_collision(j)
			var norm:=collision.get_normal()
			var at:=collision.get_position()
			var owner:=collision.get_collider() as Node
			slides.append({"owner":label(owner) if owner!=null else "unknown",
				"normal":[norm.x,norm.y,norm.z],"position":[at.x,at.y,at.z],
				"angle_from_up_deg":rad_to_deg(acos(clampf(norm.y,-1.,1.)))})
			if norm.y<.70:wrong_side+=1
		var has_side:=slides.any(func(item):return item.normal[1]<.70)
		if not r.is_on_floor() or has_side:
			var now:=r.velocity
			var g:Vector3=floor_hit.get("normal",Vector3.ZERO)
			solver_events.append({"tick":tick,"since_seam_m":distance,"world":[p.x,p.y,p.z],
				"floor_before":floor_before,"floor_after":r.is_on_floor(),"prior_normal":[normal_before.x,normal_before.y,normal_before.z],
				"in_velocity":[incoming.x,incoming.y,incoming.z],"out_velocity":[now.x,now.y,now.z],
				"ray_normal":[g.x,g.y,g.z],"ray_face_index":floor_hit.get("face_index",-1),
				"slides":slides})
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
	return {"arm":arm,"direction":direction,"lateral_m":lateral,"force_trial":force,"solver_events":solver_events,"settled_start":settled,"crossed":crossing,
		"strict":strict,"floor_flags":off_ground,"wrong_side":wrong_side,"missing_native_support":missing,"wheel_misses":wheel_misses,
		"wheels_found":wheels.size(),"floor_owners":owners.keys(),"distance_post_seam_m":distance,"peak_speed_mps":speed_max}

const Source=preload("res://examples/breakwater_r74/j19_three_arm/j19_three_arm_terrain.gd")
func run()->void:
	var t:=Source.new()
	t.grid=t.load_json(t.TERRAIN).get("grid",{})
	t._north_source=t.SOURCE.new()
	t._south_source=t.MID_SOURCE.new()
	t.e03_join_accepted=t._north_source.prepare_source(t.grid)
	t.e03_mid_join_accepted=t._south_source.prepare_source(t.grid)
	t._j19_prepare()
	assert(not t._j19_parts.is_empty())
	assert(t._e05_west_prepare())
	var east:Dictionary=t._e05_west_build(t.e05_west_spans[0])
	assert(not east.is_empty())
	var fixture:=Node3D.new()
	root.add_child(fixture)
	for pack:Array in [[t._j19_parts,"J19Pad"],[east.parts,"E05West"]]:
		for key:String in pack[0]:
			var raw:PackedVector3Array=pack[0][key].faces
			if raw.is_empty(): continue
			var b:=StaticBody3D.new()
			b.name=pack[1]+key
			b.collision_mask=0
			var cs:=CollisionShape3D.new()
			var sh:=ConcavePolygonShape3D.new()
			sh.set_faces(raw)
			cs.shape=sh
			b.add_child(cs)
			fixture.add_child(b)
	for j in 5: await physics_frame
	var results:Array=[]
	for force:bool in [false,true]:
		for offset:float in [-.015,0.,.015]:
			results.append(await one(t,"east",-1.,offset,force))
	print("J19_EDGE_COMPACT "+JSON.stringify(results))
	t._north_source.free()
	t._south_source.free()
	t.free()
	quit()
