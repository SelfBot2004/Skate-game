extends SceneTree
## Static native N02 surfaces, disjoint cut and old-world retention only.
const BASE := "res://examples/breakwater_r74/"
const ORIG := "BreakwaterR74N03QA.tscn"
const CAND := "BreakwaterR74N04QA.tscn"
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
var exclusion_boxes:Dictionary={}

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
	for i in 7:await physics_frame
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




const OWNERS: Array[String] = ["N04Arm1Carriageway", "N04Arm1LeftKerb", "N04Arm1RightKerb", "N04Arm1LeftFootway", "N04Arm1RightFootway", "N04Arm1LeftFeather", "N04Arm1RightFeather", "N04Arm1TieInCaps", "N04Arm2Carriageway", "N04Arm2LeftKerb", "N04Arm2RightKerb", "N04Arm2LeftFootway", "N04Arm2RightFootway", "N04Arm2LeftFeather", "N04Arm2RightFeather", "N04Arm2TieInCaps", "N04Arm3Carriageway", "N04Arm3LeftKerb", "N04Arm3RightKerb", "N04Arm3LeftFootway", "N04Arm3RightFootway", "N04Arm3LeftFeather", "N04Arm3RightFeather", "N04Arm3TieInCaps", "N04Arm4Carriageway", "N04Arm4LeftKerb", "N04Arm4RightKerb", "N04Arm4LeftFootway", "N04Arm4RightFootway", "N04Arm4LeftFeather", "N04Arm4RightFeather", "N04Arm4TieInCaps"]
const SPANS:Array[Vector2]=[Vector2(17,26),Vector2(35,65),Vector2(76,110),Vector2(139,165)]
func in_replacement_band(s:float)->bool:
	for segment in SPANS:
		if s>segment.x-1.45 and s<segment.y+1.45:return true
	return false

func controls()->PackedVector2Array:
	var points:=PackedVector2Array()
	var docs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"))
	var segments:Array=[]
	for r:Dictionary in docs.road_profiles:
		if r.id!="N04":continue
		for s:Array in r.stations_m_x_z_y:
			if float(s[0])>=0. and float(s[0])<=179.866:
				segments.append(s)
	for j in 94:
		for k in 248:
			var p:=Vector2(-109.119+j*.731,131.197+k*.813)
			var blocked:=false
			for z in segments.size()-1:
				var row:Array=segments[z]
				var end:Array=segments[z+1]
				var a:=Vector2(row[1],row[2])
				var b:=Vector2(end[1],end[2])
				var q:=Geometry2D.get_closest_point_to_segment(p,a,b)
				var s:=lerpf(row[0],end[0],(q-a).length()/a.distance_to(b))
				if p.distance_to(q)<6.50 and in_replacement_band(s):
					blocked=true
					break
			if not blocked:points.append(p)
	points.append_array(grid(Rect2(-226.12,166.18,63.73,57.623),23,20))
	points.append_array(grid(Rect2(-202.173,150.981,44.253,13.925),29,16))
	points.append_array(grid(Rect2(-484.693,150.14,36.089,55.037),15,18))
	points.append_array(grid(Rect2(-65.1,125.93,17.7,14.2),39,27))
	points.append_array(grid(Rect2(-91.1,139.41,59.95,13.63),101,23))
	points.append_array(grid(Rect2(-20.19,135.7,58.3,13.4),89,25))
	points.append_array(grid(Rect2(-340.39,195.49,241.04,142.92),43,29))
	points.append_array(grid(Rect2(24.9,16.6,57.1,92.4),45,56))
	points.append_array(grid(Rect2(-133.975,211.091,46.56,42.37),67,62))
	return points

func record_box(b:StaticBody3D)->void:
	var c:=b.get_child(0) as CollisionShape3D
	if c==null or not c.shape is BoxShape3D:
		ck(false,["scoped panel shape is an exact box",b.name])
		return
	var h:Vector3=c.shape.size*.5
	var o:Array=[]
	for v:Vector3 in [Vector3(-h.x,0,-h.z),Vector3(h.x,0,-h.z),Vector3(h.x,0,h.z),Vector3(-h.x,0,h.z)]:
		var q:=c.to_global(v)
		o.append([q.x,q.z])
	exclusion_boxes[b.name]=o
	plane_peels.append(b.get_rid())


func classify_peels(scene:Node3D,guard_root:String,guard_group:String)->void:
	# Only the newly-authorized terminal box group may be peeled from floor-only
	# rays. Prior layers and all physical closure checks remain fully scoped.
	var guard_count:=0
	for n:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		if not n.is_in_group(guard_group):continue
		var c:=n.get_child(0) as CollisionShape3D
		var box:=c.shape as BoxShape3D if c!=null else null
		var ok:=(n.get_parent().name==guard_root or n.get_parent().get_parent().name==guard_root) and box!=null and box.size.x>8.5 and box.size.x<12.36 and box.size.y>.9 and box.size.y<1.7 and box.size.z<.25 and box.size.z>.05
		ck(ok,["explicit N02 East terminal only",n.name])
		if ok:
			record_box(n)
			guard_count+=1
	ck(guard_count==SPANS.size()*2,"all scoped native terminal plates")
	report["new_terminal_bodies_peeled_floor_only"]=guard_count
func emit(scene:Node3D,expected:bool)->Dictionary:
	var rows:Dictionary={}
	for b:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		var lab:=label(b)
		var name:=String(b.get_parent().name)
		if name in OWNERS:
			rows[lab]=test_road(b,get_faces(b)).faces
		elif b.name=="MacroFormationCollision" or lab.begins_with("N02") or lab.begins_with("H03Bowl") or lab.begins_with("Y08Weigh") or lab.begins_with("B10EastLanding") or lab.begins_with("P75") or lab.begins_with("E02") or lab.begins_with("N03") or lab.begins_with("VA_Y04"):
			var f:=get_faces(b)
			if f.is_empty():continue
			var o:Array=[]
			for x in f:o.append([x.x,x.y,x.z])
			rows[lab]=o
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro terrain")
	if expected:
		for name in OWNERS:ck(rows.has(name+"/Collision"),["expected native body",name])
	return rows

func section_review(terrain:Node3D)->void:
	var methods:=terrain!=null and terrain.has_method("n04_center_at") and terrain.has_method("n04_right_at")
	ck(methods,"authored N04 center and section orientation available")
	if not methods:return
	var rows:Array=[]
	var crown_min:=INF
	var crown_max:=0.
	var kerb_min:=INF
	var kerb_max:=0.
	var sections:Array[float]=[]
	for span in SPANS:
		for fraction in [.13,.34,.55,.76,.90]:
			sections.append(lerpf(span.x,span.y,fraction))
	for sta in sections:
		var q:Vector3=terrain.call("n04_center_at",sta)
		var n:Vector2=terrain.call("n04_right_at",sta)
		var cross:Dictionary={}
		for u in [-3.72,-3.33,-2.,0.,2.,3.33,3.72]:
			var out:=rays(Vector2(q.x,q.z)+float(u)*n,plane_peels,1.80)
			ck(out.size()==1 and String(out[0].owner).begins_with("N04"),["single measured N04 cross-section ground",sta,u,out])
			if out.size()==1:cross[u]=out[0].y
		if cross.size()!=7:continue
		var left:=absf(cross[0.]-cross[-2.])*.5
		var right:=absf(cross[0.]-cross[2.])*.5
		var curb_l:=float(cross[-3.72])-float(cross[-3.33])
		var curb_r:=float(cross[3.72])-float(cross[3.33])
		ck(left>.014 and left<.026 and right>.014 and right<.026,["real crown either side",sta,left,right])
		ck(curb_l>.09 and curb_l<.145 and curb_r>.09 and curb_r<.145,["true held kerb edges both sides",sta,curb_l,curb_r])
		crown_min=minf(crown_min,minf(left,right))
		crown_max=maxf(crown_max,maxf(left,right))
		kerb_min=minf(kerb_min,minf(curb_l,curb_r))
		kerb_max=maxf(kerb_max,maxf(curb_l,curb_r))
		rows.append(sta)
	report["sampled_cross_sections"]=rows
	report["crossfall_pct_range"]=[crown_min*100.,crown_max*100.]
	report["native_kerb_difference_mm_range"]=[kerb_min*1000.,kerb_max*1000.]

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var pts:=controls()
	var prev:=view(ORIG)
	if prev==null:quit(2);return
	await settle()
	var prior:=snapshot(pts)
	var a:=fingerprints(prev)
	var m0:=emit(prev,false)
	prev.free()
	var current:=view(args[0] if args.size() else CAND)
	if current==null:quit(2);return
	await settle()
	var b:=fingerprints(current)
	for k in a:ck(b.has(k) and b[k].count==a[k].count,["exact inherited nonmacro collision body unchanged",a[k]])
	compare(pts,prior)
	classify_peels(current,args[4] if args.size()>4 else "N04BasinHolds",args[5] if args.size()>5 else "n04_terminal_guard")
	var m1:=emit(current,true)
	section_review(current.get_node_or_null("R74Terrain"))
	for g in m0:
		if g!="MacroFormationCollision":ck(m1.get(g)==m0[g],["exact inherited native surface faces",g])
	report.merge({"original_collider_digests":a.size(),"candidate_nonmacro_digests":b.size(),
		"new_native_rays":ray_columns,"plane_difference_max_mm":max_plane_error*1000.,"checks":checks,"fails":fail,"failures":bad})
	print("N04_INDEPENDENT ",JSON.stringify(report))
	if args.size()>1:
		var f:=FileAccess.open(args[1],FileAccess.WRITE)
		if f==null:quit(3);return
		f.store_string(JSON.stringify({"base":m0,"candidate":m1,"audited_blocker_footprints":exclusion_boxes},"",true,true))
		f.close()
	quit(int(fail!=0))
