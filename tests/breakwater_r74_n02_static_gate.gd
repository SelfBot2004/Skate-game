extends SceneTree
## Static native N02 surfaces, disjoint cut and old-world retention only.
const BASE := "res://examples/breakwater_r74/"
const ORIG := "BreakwaterR74WholeDistrictQA.tscn"
const CAND := "BreakwaterR74N02QA.tscn"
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

func controls()->PackedVector2Array:
	var pts:=PackedVector2Array()
	# Baseline route cut is knowingly between N02 stations 75 and 138, not its
	# terrain, signage or adjacent crossing network. These controls cannot
	# pass by silently treating a widened new work strip as its own baseline.
	for x:float in [-249.837,-241.084,-238.197,-235.529,-229.436,-221.953,-215.175,-208.997,-205.211,-195.749,-183.573,-174.218,-166.373,-163.511]:
		for z:float in [131.643,133.928,135.337,136.791,154.531,156.967,159.421,164.231]:
			pts.append(Vector2(x,z))
	pts.append_array(grid(Rect2(-225.885,166.097,63.701,55.747),39,35))
	pts.append_array(grid(Rect2(-480.831,150.191,33.672,85.612),17,23))
	pts.append_array(grid(Rect2(-162.781,-48.378,42.621,15.847),22,18))
	pts.append_array(grid(Rect2(-464.913,-13.933,13.907,9.891),19,19))
	pts.append_array(grid(Rect2(-134.013,210.974,54.170,42.041),21,19))
	for i in 79:
		for x:float in [-232.01,-230.479,-229.149,-228.406]:
			pts.append(Vector2(x,168.177+.6197*float(i)))
	# Derive the prior frozen admissible strip from the independent surveyed
	# N02 register, not from whatever shape candidate eventually generates.
	var f:=FileAccess.get_file_as_string("res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json")
	var refs:Dictionary=JSON.parse_string(f)
	var n02:Array = []
	for row:Dictionary in refs.road_profiles:
		if row.id!="N02":continue
		for k:Array in row.stations_m_x_z_y:
			if float(k[0])>=70. and float(k[0])<=140.:
				n02.append(Vector2(k[1],k[2]))
		break
	var result:=PackedVector2Array()
	for point in pts:
		var d:=INF
		for k in range(n02.size()-1):
			d=minf(d,point.distance_to(Geometry2D.get_closest_point_to_segment(point,n02[k],n02[k+1])))
		if d>6.64:result.append(point)
	return result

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

func road_sector(body:StaticBody3D)->String:
	var nm:=label(body).to_lower()
	if "asphalt" in nm or "carriage" in nm or "roadskin" in nm or "crown" in nm:return "road"
	if "kerb" in nm or "curb" in nm:return "kerb"
	if "footway" in nm or "pavement" in nm or "edge" in nm or "rim" in nm:return "rim"
	if "shoulder" in nm or "feather" in nm or "verge" in nm or "tie" in nm:return "shoulder"
	return "other"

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
				print("N02_THIN_FACE_DIAGNOSTIC ",JSON.stringify({"p":[point.x,point.y,point.z],"hit":rr[0].y,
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
			ck(there and twin==0 and delta<.0002 and ny>0.0,["unique road face native floor",label(body),point,delta,rr])
	return {"faces":positions,"upward_probe_hits":local_samples,"area_proj_m2":area_proj,"vertical_faces":collapsed,"min_y":y_min if is_finite(y_min) else null,"max_y":y_max if is_finite(y_max) else null}

func section_check(t:Node3D)->void:
	if not t.has_method("n02_center_at") or not t.has_method("n02_right_at"):
		ck(false,"independently sample native chainage and edges")
		return
	var lo:float=t.n02_start_s
	var hi:float=t.n02_end_s
	var max_plan_o:=0.0
	var min_cross:=INF
	var max_cross:=0.0
	var min_kerb:=INF
	var max_kerb:=0.0
	for s in [lo+.51,78.,85.5,91.2,101.,108.7,115.3,120.8,126.352,130.6,hi-.62]:
		var mid:Vector3=t.n02_center_at(s)
		var n:Vector2=t.n02_right_at(s)
		var p:=Vector2(mid.x,mid.z)
		var a:=rays(p,plane_peels)
		if a.is_empty():
			ck(false,["native road centre",s,p])
			continue
		max_plan_o=maxf(max_plan_o,absf(mid.y-float(a[0].y)))
		ck("Carriageway" in a[0].owner and absf(mid.y-float(a[0].y))<.005,["road centre physical grade",s,p,a])
		for hand:float in [-1.,1.]:
			var outer:=rays(p+n*hand*2.52,plane_peels)
			var toe:=rays(p+n*hand*3.63,plane_peels)
			var upper:=rays(p+n*hand*3.766,plane_peels)
			if outer.is_empty() or toe.is_empty() or upper.is_empty():
				ck(false,["carriageway shoulder/kerb mesh",s,hand])
				continue
			var cross_pct:float=100.*(a[0].y-outer[0].y)/2.52
			var step:float=upper[0].y-toe[0].y
			min_cross=minf(min_cross,cross_pct)
			max_cross=maxf(max_cross,cross_pct)
			min_kerb=minf(min_kerb,step)
			max_kerb=maxf(max_kerb,step)
			ck(cross_pct>=1.6 and cross_pct<=2.4,["local native road crown",s,hand,cross_pct])
			ck(step>=.1 and step<=.139 and "Kerb" in upper[0].owner,["continuously upstanding kerb, no new dropped crossing",s,hand,step,upper])
	report["centre_profile_diff_mm"]=max_plan_o*1000.
	report["measured_road_crossfall_pct"]=[min_cross,max_cross]
	report["measured_kerb_upstand_mm"]=[min_kerb*1000.,max_kerb*1000.]

func closure_test(view0:Node3D)->void:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(-212.321,1.35,154.859),Vector3(-210.348,1.35,152.848))
	var r:=state.intersect_ray(q)
	ck(not r.is_empty() and label(r.collider).begins_with("N02EndStop"),["original PC12 approach physically holds",r.get("collider")])

func _run()->void:
	var orig:=view(ORIG)
	if orig==null:quit(2);return
	await settle()
	var points:=controls()
	var prior:=snapshot(points)
	var baseline:=fingerprints(orig)
	root.remove_child(orig)
	orig.free()
	await settle()
	var args:=OS.get_cmdline_user_args()
	var active:=args[0] if not args.is_empty() else CAND
	var lead:=view(active)
	if lead==null:quit(2);return
	await settle()
	compare(points,prior)
	var next:=fingerprints(lead)
	for k:String in baseline:
		var f:Dictionary=baseline[k]
		ck(next.has(k) and next[k].count==f.count,["old collider unchanged (full digest)",f])
		if next.has(k) and next[k].count==f.count:shared_hashes+=int(f.count)
	var scopes:Array=[]
	var macros:=0
	for item in lead.find_children("*","StaticBody3D",true,false):
		var body:=item as StaticBody3D
		macros+=int(body.name=="MacroFormationCollision")
		var p0:=String(body.get_path()).to_lower().trim_prefix(String(lead.get_path()).to_lower())
		if not "n02" in p0:continue
		var geom:=get_faces(body)
		if not geom.is_empty():
			scopes.append([body,geom])
		elif "n02closedprotections" in p0:
			plane_peels.append(body.get_rid())
	ck(macros==1,["one shared terrain owner",macros])
	ck(String(ProjectSettings.get_setting("application/run/main_scene",""))=="res://main.tscn","ordinary launch still unaffected")
	closure_test(lead)
	section_check(lead.get_node("R74Terrain"))
	for row:Array in scopes:
		var body:StaticBody3D=row[0]
		var t:=road_sector(body)
		var measured:=test_road(body,row[1])
		measured["body"]=label(body)
		measured["sector"]=t
		if not sectors.has(t):sectors[t]=[]
		sectors[t].append(measured)
	for s in ["road","kerb","rim","shoulder"]:
		ck(sectors.has(s),["distinct native floor sector",s])
	ck(ray_columns>=600,"sampled geometrically complete road patch")
	if args.size()>=2:
		var f:=FileAccess.open(args[1],FileAccess.WRITE)
		if f==null:ck(false,"failed write native shape evidence")
		else:f.store_string(JSON.stringify(sectors))
	for group:String in sectors:
		for row:Dictionary in sectors[group]:
			row["triangles"]=row.faces.size()/3
			row.erase("faces")
	report.merge({"checks":checks,"fail":fail,"first_errors":bad,"scene":active,"native_triangle_rays":ray_columns,
		"existing_colliders_retained":shared_hashes,"dup_physical_layer_hits":duplicate_cols,"lowest_upward_normal_y":min_ny,
		"max_native_plane_error_mm":max_plane_error*1000.,"one_macro_owner":macros==1,"surfaces":sectors})
	print("N02_STATIC_GATE ",JSON.stringify(report))
	quit(0 if fail==0 else 1)
