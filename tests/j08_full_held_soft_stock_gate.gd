extends "res://tests/j08_full_held_soft_gate.gd"
## Strict held-stock test only. The intentionally capped 4m pocket cannot
## satisfy the 6m stock coast fixture, so give it its own endpoint trial.
## No rider inputs, grounding, meshes, road caps or tolerances are patched.

const Rider:=preload("res://scripts/rider.gd")
const START:=394.25
const END:=398.25
const THRESHOLD_TREAD_MM:=5.
var baseline_controls:Array=[]
var old_paving:StaticBody3D

func step()->void:
	await physics_frame
	await process_frame

func point(t:Node3D,s:float,u:float)->Vector3:
	var center:Vector3=t.batch_center_at(ROAD,s)
	var side:Vector2=t.batch_right_at(ROAD,s)
	return center+Vector3(side.x*u,0.,side.y*u)

func tangent(t:Node3D,s:float,dir:float)->Vector3:
	var d:=point(t,s+.18,0.)-point(t,s-.18,0.)
	d.y=0.
	return d.normalized()*dir

func floor_hit(p:Vector3,above:float,below:float,excludes:Array[RID]=[])->Dictionary:
	return ray(p+Vector3.UP*above,p+Vector3.DOWN*below,excludes)

func stamp(r:SkateRider)->Array:
	return [xyz(r.global_position),xyz(r.velocity),r.is_on_floor(),r.is_on_wall()]

func start_rider(at:Vector3,t:Node3D,s:float,dir:float,speed:float,paving:StaticBody3D)->SkateRider:
	var h:=floor_hit(at,4.,4.)
	if h.is_empty() or h.collider!=paving:
		return null
	var r:=Rider.new()
	root.add_child(r)
	r.reset_at(h.position+Vector3.UP*.302)
	r.velocity=Vector3.ZERO
	for i in 24:await step()
	if not r.is_on_floor():
		r.free()
		return null
	r.heading=tangent(t,s,dir)
	r.velocity=r.heading.slide(h.normal).normalized()*speed
	return r

func control(t:Node3D,paving:StaticBody3D,s:float,dir:float,do_ollie:bool)->Dictionary:
	var r:=await start_rider(point(t,s,0.),t,s,dir,2.17,paving)
	if r==null:return {"pass":false,"s":s,"dir":dir,"ollie":do_ollie,"error":"unstable exact pavement spawn"}
	var y0:=r.global_position.y
	var trace:Array=[]
	var air:=0
	var unexpected_loss:=0
	var wall:=false
	var landed:=false
	var apex:=0.
	r.jump_requested=do_ollie
	for tick in (96 if do_ollie else 24):
		await step()
		trace.append(stamp(r))
		var h:=floor_hit(r.global_position,1.,1.6,[r.get_rid()])
		if r.is_on_floor():
			if h.is_empty() or h.collider!=paving:unexpected_loss+=1
			if air>10:
				landed=true
				break
		else:
			air+=1
		wall=wall or r.is_on_wall()
		apex=maxf(apex,r.global_position.y-y0)
	r.free()
	await step()
	var good:bool=unexpected_loss==0 and not wall and (air>35 and apex>.7 and landed if do_ollie else air==0)
	return {"pass":good,"s":s,"dir":dir,"ollie":do_ollie,"air":air,"apex":apex,"landed":landed,"wall":wall,"unexpected_support":unexpected_loss,"trace":trace}

func baseline_stock(t:Node3D,_holds:Node)->void:
	old_paving=t.get_node(ROAD+"Carriageway/Collision")
	for dir:float in [-1.,1.]:
		for jump:bool in [false,true]:
			baseline_controls.append(await control(t,old_paving,390.5-dir*1.25,dir,jump))

func wheel_meshes(r:SkateRider)->Array[MeshInstance3D]:
	var result:Array[MeshInstance3D]=[]
	for tag:String in ["FL","FR","RL","RR"]:
		var w:=r.find_child("skateboard_wheel_"+tag+"_mesh",true,false) as MeshInstance3D
		if w==null or w.mesh==null:continue
		result.append(w)
	return result

func projected(t:Node3D,p:Vector3,s:float)->Vector2:
	var nearest:=Vector2(INF,INF)
	var best:=INF
	var pxz:=Vector2(p.x,p.z)
	for i in 1+ceili((END-START)*16.):
		var next:=lerpf(START,END,float(i)/64.)
		if absf(next-s)>2.75:continue
		var a:=point(t,next,0.)
		var axis:Vector2=t.batch_right_at(ROAD,next)
		var p_on:=Vector2(a.x,a.z)
		var off:=pxz-p_on
		if off.length_squared()>=best:continue
		best=off.length_squared()
		var heading:=tangent(t,next,1.)
		nearest=Vector2(next+off.dot(Vector2(heading.x,heading.z)),off.dot(axis))
	return nearest

func held(t:Node3D,holds:Node,paving:StaticBody3D,dir:float,speed:float,u:float)->Dictionary:
	var now:=394.90 if dir>0. else 397.56
	var r:=await start_rider(point(t,now,u),t,now,dir,speed,paving)
	if r==null:return {"pass":false,"dir":dir,"speed":speed,"u":u,"errors":["missing stable exact held spawn"]}
	var local:Array[String]=[]
	var w:=wheel_meshes(r)
	var tread:Array[PackedVector3Array]=[]
	for mesh:MeshInstance3D in w:
		var all:=PackedVector3Array()
		for j in mesh.mesh.get_surface_count():
			all.append_array(mesh.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
		tread.append(all)
	if w.size()!=4:local.append("missing four actual wheels")
	var expected:=ROAD+"EndHold" if dir<0. else "J08TestNewOutside"
	var guard:StaticBody3D=holds.installed[expected].body
	var contact:=false
	var stop:=false
	var off_body:=0
	var losses:=0
	var missing:=0
	var gaps:=0
	var samples:=0
	var worst:=0.
	var max_speed:=0.
	var bad_wall:Array[String]=[]
	var loss_trace:Array[Dictionary]=[]
	for i in 620:
		var guide:=point(t,clampf(now+dir*(1.14+.31*r.velocity.length()),START,END),u)-r.global_position
		guide.y=0.
		if (END-now if dir>0. else now-START)<1.3:guide=tangent(t,now,dir)
		if guide.length_squared()>.01:r.steer=clampf(r.heading.signed_angle_to(guide.normalized(),Vector3.UP)*2.25,-.8,.8)
		r.throttle=-1.0 if contact else (.13 if r.velocity.length()<speed-.025 else 0.)
		await step()
		max_speed=maxf(max_speed,r.velocity.length())
		var proj:=projected(t,r.global_position,now)
		now=proj.x
		if not r.global_position.is_finite() or not proj.is_finite() or absf(proj.y)>3.415 or now<START-.18 or now>END+.18:
			local.append("outside bounded held pocket")
			break
		var h:=floor_hit(r.global_position,1.,1.6,[r.get_rid()])
		if h.is_empty() or h.collider!=paving:off_body+=1
		losses+=int(not r.is_on_floor())
		if not r.is_on_floor() and loss_trace.size()<60:
			loss_trace.append({"tick":i,"s":now,"xz_side":proj.y,"position":xyz(r.global_position),"velocity":xyz(r.velocity),
				"support":str(h.collider.name) if not h.is_empty() else "missing",
				"floor_y":h.position.y if not h.is_empty() else null,"named_cap_contact":contact})
		if i%4==0 and w.size()==4:
			var hits:=0
			var nearest:=INF
			for j in 4:
				var wh:=floor_hit(w[j].global_position,.26,.46,[r.get_rid()])
				if wh.is_empty():
					missing+=1
					continue
				hits+=1
				var local_plane:Vector3=w[j].global_basis.transposed()*wh.normal
				var pivot:=w[j].to_local(wh.position)
				for x:Vector3 in tread[j]:nearest=minf(nearest,1000.*local_plane.dot(x-pivot))
			if hits==4:
				samples+=1
				gaps+=int(nearest>THRESHOLD_TREAD_MM)
				worst=maxf(worst,nearest)
		for j in r.get_slide_collision_count():
			var hit:=r.get_slide_collision(j)
			if hit.get_normal().y>=.70:continue
			var body:=hit.get_collider() as StaticBody3D
			if body==guard:contact=true
			elif body!=null and not str(body.name) in bad_wall:bad_wall.append(str(body.name))
		if contact and r.velocity.length()<.1 and r.is_on_floor():
			stop=true
			break
	var margin:=END-now if dir>0. else now-START
	if not stop or not contact or margin<.20:local.append("failed grounded exact endpoint stop")
	if not bad_wall.is_empty():local.append("wrong lateral or endpoint collider")
	if off_body:local.append("support left exact carriageway")
	if losses:local.append("unexpected independently measured native floor losses")
	if missing or gaps or samples<8:local.append("actual four-wheel stock support gate failed")
	if max_speed>11.5:local.append("closed test overspeed")
	r.free()
	await step()
	return {"pass":local.is_empty(),"dir":dir,"speed":speed,"u":u,"errors":local,
		"expected_hold":expected,"stopped":stop,"contact":contact,"stop_margin_m":margin,"different_support_ticks":off_body,
		"wheel_samples":samples,"wheel_misses":missing,"wheel_gaps":gaps,"worst_nearest_tire_mm":worst,"floor_losses":losses,"loss_trace":loss_trace,"wrong_wall_ids":bad_wall}

func combined_stock(t:Node3D,holds:Node,paving:StaticBody3D)->void:
	var held_trials:Array=[]
	var controlled:Array=[]
	var affected_ollies:Array=[]
	for pre:Dictionary in baseline_controls:
		var post:=await control(t,old_paving,pre.s,pre.dir,pre.ollie)
		var identical:bool=pre.get("trace",[])==post.get("trace",[])
		post.erase("trace")
		post.identical=identical
		post.pass=post.pass and pre.pass and identical
		if not post.pass:errors.append("Unaffected real stock control changed: "+str(post))
		controlled.append(post)
	for dir:float in [-1.,1.]:
		for speed:float in [2.24,4.15]:
			for u:float in [-1.4965,0.,1.4965]:
				var h:=await held(t,holds,paving,dir,speed,u)
				held_trials.append(h)
				if not h.pass:errors.append("Strict held stock trial failed: "+str(h))
		var airborne:=await control(t,paving,395.17 if dir>0. else 397.41,dir,true)
		airborne.erase("trace")
		affected_ollies.append(airborne)
		if not airborne.pass:errors.append("Actual affected-pocket ollie gate failed: "+str(airborne))
	print("J08_FULL_HELD_STOCK ",JSON.stringify({"baseline_unchanged":controlled,"affected_ollies":affected_ollies,
		"held_trials":held_trials,"all_strict":errors.is_empty(),"controller":"stock fixed timestep, original caps retained",
		"scope":"4m held pocket, not the independent 6m coast protocol"},"",true,true))
