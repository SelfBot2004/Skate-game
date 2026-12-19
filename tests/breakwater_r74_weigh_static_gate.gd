extends SceneTree
## Static native N02 surfaces, disjoint cut and old-world retention only.
const BASE := "res://examples/breakwater_r74/"
const ORIG := "BreakwaterR74N02QA.tscn"
const CAND := "BreakwaterR74WeighbridgeQA.tscn"
var state:PhysicsDirectSpaceState3D
var checks:=0
var fail:=0
var bad:Array=[]
var report:Dictionary={}
var sectors:Dictionary={}
var min_ny:=1.0
var max_plane_error:=0.0
var duplicate_cols:=0
var ray_columns:=0
var shared_hashes:=0
var plane_peels:Array[RID]=[]

func _initialize()->void:
	_run.call_deferred()

func ck(ok:bool,why:Variant)->void:
	checks+=1
	if not ok:
		fail+=1
		if bad.size()<24:bad.append(why)

func view(path:String)->Node3D:
	var p:=load(path if path.begins_with("res://") else BASE+path) as PackedScene
	if p==null:return null
	var c:=p.instantiate() as Node3D
	root.add_child(c)
	return c

func settle()->void:
	for i in 4:await physics_frame
	state=root.world_3d.direct_space_state

func label(obj:Node)->String:
	if obj==null:return ""
	return String(obj.name) if obj.name!="Collision" else String(obj.get_parent().name)+"/Collision"

func rays(at:Vector2,exclude:Array[RID]=[],top:float=12.0)->Array:
	var out:Array=[]
	var omit:=exclude.duplicate()
	var origin:=Vector3(at.x,top,at.y)
	for d in 3:
		var q:=PhysicsRayQueryParameters3D.create(origin,origin-Vector3.UP*25.,1,omit)
		var r:=state.intersect_ray(q)
		if r.is_empty():break
		out.append({"owner":label(r.collider),"y":r.position.y,"normal":r.normal,"rid":r.rid})
		omit.append(r.rid)
	return out

func grid(r:Rect2,nx:int,nz:int)->PackedVector2Array:
	var out:=PackedVector2Array()
	for i in nx:
		for j in nz:
			out.append(Vector2(lerpf(r.position.x,r.end.x,float(i)/(nx-1.)),lerpf(r.position.y,r.end.y,float(j)/(nz-1.))))
	return out

func canon(raw:Array)->Array:
	var r:=raw.duplicate()
	var start:=0
	while start<r.size():
		var end:=start+1
		while end<r.size() and r[end].y==r[start].y:end+=1
		if end>start+1:
			var eq:=r.slice(start,end)
			eq.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return String(a.owner)<String(b.owner))
			for k in eq.size():r[start+k]=eq[k]
		start=end
	return r

func snapshot(points:PackedVector2Array)->Array:
	var out:Array=[]
	for p in points:
		var q:=canon(rays(p))
		for r in q:r.erase("rid")
		out.append(q)
	return out

func compare(points:PackedVector2Array,prior:Array)->void:
	var max_delta:=0.0
	var max_n:=0.0
	for i in points.size():
		var at:=points[i]
		var b:=canon(rays(at))
		var a:Array=prior[i]
		ck(a.size()==b.size(),["outside works layer count",at,a,b])
		for j in mini(a.size(),b.size()):
			var dy:=absf(a[j].y-b[j].y)
			var dn:float=a[j].normal.distance_to(b[j].normal)
			max_delta=maxf(max_delta,dy)
			max_n=maxf(max_n,dn)
			ck(a[j].owner==b[j].owner and dy<.0001 and dn<.002,["outside works exact collision",at,a[j],b[j],dy,dn])
	report["outside_columns"]=points.size()
	report["outside_height_delta_mm"]=max_delta*1000.
	report["outside_normal_delta"]=max_n

func get_faces(body:StaticBody3D)->PackedVector3Array:
	var out:=PackedVector3Array()
	for leaf in body.get_children():
		var n:=leaf as CollisionShape3D
		if n==null or not n.shape is ConcavePolygonShape3D:continue
		for p in n.shape.get_faces(): out.append(n.to_global(p))
	return out

func normalized_shape(shape:Shape3D)->Variant:
	if shape is ConcavePolygonShape3D:return [shape.get_class(),shape.backface_collision,shape.get_faces()]
	if shape is BoxShape3D:return [shape.get_class(),shape.size]
	if shape is CylinderShape3D:return [shape.get_class(),shape.radius,shape.height]
	if shape is CapsuleShape3D:return [shape.get_class(),shape.radius,shape.height]
	if shape is SphereShape3D:return [shape.get_class(),shape.radius]
	if shape is ConvexPolygonShape3D:return [shape.get_class(),shape.points]
	return null

func fingerprints(view0:Node3D)->Dictionary:
	var p:Dictionary={}
	for b in view0.find_children("*","StaticBody3D",true,false):
		if b.name=="MacroFormationCollision":continue
		var data:Array=[]
		for c in b.get_children():
			if not c is CollisionShape3D:continue
			var a:Variant=normalized_shape(c.shape)
			ck(a!=null,["fingerprint known shape",label(b)])
			data.append([c.global_transform,c.disabled,a])
		var hash:=HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(var_to_bytes([label(b),b.global_transform,b.collision_layer,b.collision_mask,data]))
		var k:=hash.finish().hex_encode()
		var e:Dictionary=p.get(k,{"count":0,"name":label(b),"p":b.global_position})
		e.count+=1
		p[k]=e
	return p

func depth_twins(rr:Array)->int:
	var seen:=0
	for i in range(1,rr.size()):
		if absf(float(rr[i-1].y)-float(rr[i].y))<.0015:seen+=1
	return seen

func test_road(body:StaticBody3D,coords:PackedVector3Array)->Dictionary:
	var positions:Array=[]
	var y_min:=INF
	var y_max:=-INF
	var area_proj:=0.0
	var collapsed:=0
	var local_samples:=0
	for k in range(0,coords.size(),3):
		var a:=coords[k]
		var b:=coords[k+1]
		var c:=coords[k+2]
		positions.append([a.x,a.y,a.z])
		positions.append([b.x,b.y,b.z])
		positions.append([c.x,c.y,c.z])
		var double_area:=absf((b-a).cross(c-a).y)
		area_proj+=double_area*.5
		if double_area<1e-7:
			collapsed+=1
			continue # Vertical kerb fascia, separately adjacency-tested.
		for weights:Vector3 in [Vector3(.21,.32,.47),Vector3(.56,.23,.21),Vector3(.17,.64,.19)]:
			# Generate tiny/thin face probes with an anchored affine form. This
			# avoids multiplying three O(200 m) f32 world positions and then
			# adding the rounded parts to locate an interior x,z sample.
			var qx64:=float(a.x)+(float(b.x)-float(a.x))*float(weights.y)+(float(c.x)-float(a.x))*float(weights.z)
			var qz64:=float(a.z)+(float(b.z)-float(a.z))*float(weights.y)+(float(c.z)-float(a.z))*float(weights.z)
			var qy64:=float(a.y)+(float(b.y)-float(a.y))*float(weights.y)+(float(c.y)-float(a.y))*float(weights.z)
			var point:=Vector3(qx64,qy64,qz64)
			# Floor-only query. Normal-scope exterior comparison still includes
			# lamp heads and other overhead objects. In particular no projected
			# lamp canopy should be mistaken for a duplicate floor.
			var rr:=rays(Vector2(point.x,point.z),plane_peels,2.10)
			var there:bool=not rr.is_empty() and rr[0].rid==body.get_rid()
			var twin:=depth_twins(rr)
			# Independently solve the exact source triangle plane at the actual
			# f32 X/Z ray column, not the pre-quantization barycentric point.
			var ux:=float(b.x)-float(a.x)
			var uz:=float(b.z)-float(a.z)
			var vx:=float(c.x)-float(a.x)
			var vz:=float(c.z)-float(a.z)
			var wx:=float(point.x)-float(a.x)
			var wz:=float(point.z)-float(a.z)
			var det:=ux*vz-uz*vx
			var j:float=(wx*vz-wz*vx)/det
			var l:float=(ux*wz-uz*wx)/det
			var compare_y:=float(a.y)+(float(b.y)-float(a.y))*j+(float(c.y)-float(a.y))*l
			var delta:=absf(compare_y-float(rr[0].y)) if there else INF
			if there and delta>=.0002:
				print("WEIGH_PLANE_DIAGNOSTIC ",JSON.stringify({"p":[point.x,point.y,point.z],"hit":rr[0].y,
					"exact_y":compare_y,"a":[a.x,a.y,a.z],"b":[b.x,b.y,b.z],"c":[c.x,c.y,c.z],"uv":[j,l],"d":delta,"owner":label(body)}))
			var ny:float=rr[0].normal.y if there else 0.0
			if there:
				max_plane_error=maxf(max_plane_error,delta)
				min_ny=minf(min_ny,ny)
				y_min=minf(y_min,rr[0].y)
				y_max=maxf(y_max,rr[0].y)
			ray_columns+=1
			local_samples+=1
			duplicate_cols+=twin
			ck(there and twin==0 and rr.size()==1 and delta<.0002 and ny>0.0,["unique weighbridge face native floor",label(body),point,delta,rr])
	return {"faces":positions,"upward_probe_hits":local_samples,"area_proj_m2":area_proj,"vertical_faces":collapsed,"min_y":y_min if is_finite(y_min) else null,"max_y":y_max if is_finite(y_max) else null}


const OWNERS := ["Y08WeighHardstand","Y08WeighDeck","B10EastLanding"]
func weigh_controls()->PackedVector2Array:
	var out:=PackedVector2Array()
	for ix in 180:
		for iz in 112:
			var q:=Vector2(-220.023+float(ix)*.41,136.049+float(iz)*.367)
			if not Rect2(-181,153,23,11).has_point(q) and not Rect2(-185,156.1,1.5,1.8).has_point(q) and not Rect2(-185.48,156.3,.48,1.4).has_point(q):
				out.append(q)
	return out

func emit_faces(p:Node3D,which:String)->Dictionary:
	var out:Dictionary={}
	for candidate in p.find_children("*","StaticBody3D",true,false):
		var b:=candidate as StaticBody3D
		var l:=label(b)
		var parent:=String(b.get_parent().name)
		if parent in OWNERS:
			out[l]=test_road(b,get_faces(b)).faces
		elif String(b.name)=="MacroFormationCollision" or l.begins_with("N02") or l.begins_with("H03Bowl"):
			var f:=get_faces(b)
			if f.is_empty():continue
			var flat:Array=[]
			for x in f:flat.append([x.x,x.y,x.z])
			out[l]=flat
	ck(p.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,[which,"single macro"])
	return out

func audited_holds(scene:Node3D)->void:
	var h:=scene.get_node_or_null("Y08ClosedYardHolds")
	if h==null:return
	var wanted:=["Y08WestStaffVehicleDivider","Y08NorthClosedBoundary","Y08EastTerminal","Y08SouthServiceBoundary"]
	var scoped:=0
	for b in h.find_children("*","StaticBody3D",true,false):
		var hit:=String(b.name) in wanted and b.get_parent()==h and b.get_child_count()>0
		var c:=b.get_child(0) as CollisionShape3D
		hit=hit and c!=null and c.shape is BoxShape3D and absf(c.shape.size.y-1.27)<.0001 and absf(c.shape.size.z-.10)<.0001
		ck(hit,["only audited four yard hold fence RIDs excluded from floor-only rays",label(b)])
		if hit:
			plane_peels.append(b.get_rid())
			scoped+=1
	ck(scoped==4,"exactly four closed hold boundary if present")
	var art:=scene.get_node_or_null("B10Y08Finish")
	if art!=null:
		var mast:=art.get_node_or_null("Y08IsolatedProcessMast") as StaticBody3D
		ck(mast!=null,"known isolated process mast exists")
		if mast!=null:
			var box: Rect2=mast.get_meta("yard_art_bounds",Rect2())
			var shapes:=mast.find_children("*","CollisionShape3D",false,false)
			var good:=Rect2(-161.35,161.12,2.30,2.2).encloses(box.grow(.02)) and box.has_area() \
				and not box.grow(.02).intersects(Rect2(-181.,156.93,23.,3.34)) \
				and shapes.size()==1 and shapes[0].shape is BoxShape3D
			ck(good,"only scoped art mast collider is peeled")
			if good:
				plane_peels.append(mast.get_rid())
				scoped+=1
	report["audited_yard_floor_only_exclusions"]=scoped

func yard_points()->PackedVector2Array:
	var out:=PackedVector2Array()
	for ix in 62:
		for iz in 31:
			out.append(Vector2(-180.91+float(ix)*.367,153.12+float(iz)*.357))
	return out

func yard_grade(pts:PackedVector2Array,old:Array)->void:
	var y_max:=0.0
	var n_max:=0.0
	for j in pts.size():
		var ray:=rays(pts[j],plane_peels,1.08)
		if ray.size()!=1 or old[j].size()!=1:
			ck(false,["yard not a single floor column",pts[j],old[j],ray])
			continue
		var dy:=absf(ray[0].y-old[j][0].y)
		var dn:float=ray[0].normal.distance_to(old[j][0].normal)
		y_max=maxf(y_max,dy)
		n_max=maxf(n_max,dn)
		ck(dy<.0002 and dn<.001 and String(ray[0].owner).begins_with("Y08Weigh"),["Y08 preserved CP15 source grade",pts[j],dy,dn])
	report["yard_grade_columns"]=pts.size()
	report["yard_preserved_height_mm"]=y_max*1000.0
	report["yard_preserved_normal_delta"]=n_max

func negative_controls(scene:Node3D)->void:
	var p:=Vector2(-171.182,158.186)
	var rr:=rays(p,[],1.08)
	ck(rr.size()==1 and rr[0].owner=="Y08WeighDeck/Collision","known original unique deck")
	if rr.size()!=1:return
	var omit:Array[RID]=[rr[0].rid]
	ck(rays(p,omit,1.08).is_empty(),"removing deck RID exposes no old or ghost floor")
	var fixture:=StaticBody3D.new()
	fixture.position=Vector3(p.x,float(rr[0].y)-.0195,p.y)
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(.15,.04,.15)
	shape.shape=box
	fixture.add_child(shape)
	scene.add_child(fixture)
	await settle()
	var twins:=rays(p,[],1.08)
	ck(twins.size()==2 and depth_twins(twins)==1,"deliberate duplicate floor shifted 0.5mm is detected")
	fixture.free()

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var pts:=weigh_controls()
	var prev:=view(ORIG)
	ck(prev!=null,"baseline instantiates")
	await settle()
	var prior:=snapshot(pts)
	var yp:=yard_points()
	var prior_yard:Array=[]
	for pt in yp:prior_yard.append(rays(pt,[],1.08))
	var a:=fingerprints(prev)
	var source:=emit_faces(prev,"base")
	prev.free()
	var end:=view(args[0] if args.size() else CAND)
	ck(end!=null,"candidate instantiates")
	if end==null:quit(1);return
	await settle()
	var b:=fingerprints(end)
	for k in a:
		ck(b.has(k) and b[k].count==a[k].count,["prior named collider fingerprint retained",a[k]])
	compare(pts,prior)
	audited_holds(end)
	var newer:=emit_faces(end,"candidate")
	if newer.has("Y08WeighDeck/Collision"):
		yard_grade(yp,prior_yard)
		await negative_controls(end)
	for n in OWNERS:ck(newer.has(n+"/Collision"),["new native owner present",n])
	for g in source:
		if g!="MacroFormationCollision":ck(newer.get(g)==source[g],["exact inherited native shape faces",g])
	report.merge({"source_inherited":a.size(),"candidate_nonmacro":b.size(),"native_floor_probes":ray_columns,
		"maximum_plane_delta_mm":max_plane_error*1000.0,"checks":checks,"failed":fail,"examples":bad})
	print("WEIGH_STATIC ",JSON.stringify(report))
	if args.size()>1:
		var fp:=FileAccess.open(args[1],FileAccess.WRITE)
		if fp==null:quit(2);return
		fp.store_string(JSON.stringify({"base":source,"candidate":newer}, "", true, true))
	quit(int(fail!=0))
