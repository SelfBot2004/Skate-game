extends SceneTree
## A/B compares verified private CP12 and CP13 physics, not release.
const QA := "res://examples/breakwater_r74/"
const FREIGHT := "BreakwaterR74FreightDistrictQA.tscn"
const SHELL := "BreakwaterR74H03BowlQA.tscn"
const BOTH := "BreakwaterR74WholeDistrictQA.tscn"
const BOWL_CUT := Rect2(-226,166,64,56)
const DRY_CUT := Rect2(-481,150,34,86)
var volume: PhysicsDirectSpaceState3D
var checks := 0
var failures := 0
var bad: Array = []
var max_height_delta := 0.0
var max_normal_delta := 0.0
var max_location_delta := 0.0
var probe_columns := 0
var preserved_voids := 0
var native_support_hits := 0
var baseline_coincident := 0
var candidate_coincident := 0
var tie_order_only_changes := 0
var summary := {}

func _initialize() -> void:
	_run.call_deferred()

func ck(ok:bool,why:Variant)->void:
	checks+=1
	if not ok:
		failures+=1
		if bad.size()<28: bad.append(why)

func scene(p:String)->Node3D:
	var ps:=load(p if p.begins_with("res://") else QA+p) as PackedScene
	if ps==null: return null
	var o:=ps.instantiate() as Node3D
	root.add_child(o)
	return o

func settle()->void:
	for i in 3: await physics_frame
	volume=root.world_3d.direct_space_state

func dismiss(view:Node3D)->void:
	root.remove_child(view)
	view.free()
	await settle()

func name_key(node:Node)->String:
	var nm:=String(node.name)
	return nm if nm!="Collision" else String(node.get_parent().name)+"/Collision"

func vertical(at:Vector2,omit:Array[RID]=[])->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(at.x,13.0,at.y),Vector3(at.x,-12.,at.y),1,omit)
	return volume.intersect_ray(q)

func row_at(at:Vector2)->Array:
	var omit:Array[RID]=[]
	var hits:Array=[]
	for i in 4:
		var found:=vertical(at,omit)
		if found.is_empty(): break
		hits.append({"name":name_key(found.collider),"p":found.position,"n":found.normal})
		omit.append(found.rid)
	return hits

func ray_rows(spots:PackedVector2Array)->Array:
	var out: Array=[]
	for at in spots: out.append(row_at(at))
	return out

func rect_grid(box:Rect2,nx:int,nz:int)->PackedVector2Array:
	var q:=PackedVector2Array()
	for i in nx:
		for j in nz:
			q.append(Vector2(lerpf(box.position.x,box.end.x,float(i)/(nx-1.)),lerpf(box.position.y,box.end.y,float(j)/(nz-1.))))
	return q

func freight_points()->PackedVector2Array:
	var points:=PackedVector2Array()
	# W6 at-grade replaced footway; Paved concave ties and kerb face as built.
	points.append_array(rect_grid(Rect2(-163.871,-44.981,45.621,15.476),78,43))
	points.append_array(rect_grid(Rect2(-465.047,-14.069,14.107,10.138),38,39))
	points.append_array(rect_grid(Rect2(-134.014,210.977,54.128,42.041),58,48))
	# Active known test lanes, one combined baseline. H03 halo belongs to CP13 below.
	for i in 93:
		for x:float in [-233.673,-232.164,-231.704,-230.143,-230.,-229.741,-228.306,-227.325]:
			points.append(Vector2(x,165.347+float(i)*.5823))
	points.append_array(rect_grid(Rect2(-270.037,-10.098,54.874,75.234),29,34))
	points.append_array(rect_grid(Rect2(-504.837,-98.913,590.338,445.764),25,24))
	var allowed:=PackedVector2Array()
	for p in points:
		if not BOWL_CUT.grow(.79).has_point(p): allowed.append(p)
	return allowed

func bowl_points()->PackedVector2Array:
	var points:=rect_grid(Rect2(-225.931,166.047,63.826,55.917),83,76)
	# Near/far paired floor probes at all four rim strips plus guard faces.
	for edge in 4:
		for i in 123:
			var f:=lerpf(.004,.996,float(i)/122.)
			var u:=lerpf(BOWL_CUT.position.x,BOWL_CUT.end.x,f)
			var v:=lerpf(BOWL_CUT.position.y,BOWL_CUT.end.y,f)
			var q:=Vector2([BOWL_CUT.position.x,BOWL_CUT.end.x,u,u][edge],[v,v,BOWL_CUT.position.y,BOWL_CUT.end.y][edge])
			var n:Vector2=[Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP][edge]
			for d:float in [-.409,-.031,-.004,.004,.031,.399]: points.append(q+n*d)
	return points

func layer_twins(rows:Array)->int:
	var twins:=0
	for j in range(1,rows.size()):
		var a: Vector3=rows[j-1].p
		var b: Vector3=rows[j].p
		twins+=int(absf(a.y-b.y)<.0015)
	return twins

func ordered_ties(rows:Array)->Array:
	var normalized:=rows.duplicate()
	# PhysicsServer tie order is unspecified for multiple identical same-height
	# hits. Only sort subgroups that share the exact float y. Never mask a real
	# rise, missing body, normal change, or different coincident multiplicity.
	var start:=0
	while start<normalized.size():
		var end:=start+1
		while end<normalized.size() and normalized[end].p.y==normalized[start].p.y:
			end+=1
		if end-start>1:
			var r:=normalized.slice(start,end)
			r.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return String(a.name)<String(b.name))
			for k in r.size(): normalized[start+k]=r[k]
		start=end
	return normalized

func compare(points:PackedVector2Array,old:Array,tag:String)->void:
	for i in points.size():
		var p:=points[i]
		var a:Array=old[i]
		var b:=row_at(p)
		probe_columns+=1
		native_support_hits+=b.size()
		preserved_voids+=int(a.is_empty() and b.is_empty())
		var old_twins:=layer_twins(a)
		var new_twins:=layer_twins(b)
		baseline_coincident+=old_twins
		candidate_coincident+=new_twins
		ck(a.size()==b.size() and new_twins==old_twins,["ray depth/overlap retained",tag,p,a,b])
		var raw_order_agrees:=a==b
		a=ordered_ties(a)
		b=ordered_ties(b)
		tie_order_only_changes+=int(not raw_order_agrees and a==b)
		for j in mini(a.size(),b.size()):
			var delta_y:=absf(float(a[j].p.y)-float(b[j].p.y))
			var p_delta:float=a[j].p.distance_to(b[j].p)
			var n_delta:float=a[j].n.distance_to(b[j].n)
			max_height_delta=maxf(max_height_delta,delta_y)
			max_location_delta=maxf(max_location_delta,p_delta)
			max_normal_delta=maxf(max_normal_delta,n_delta)
			ck(a[j].name==b[j].name and delta_y<.0001 and p_delta<.0002 and n_delta<.003,
				["native hit identity/height/normal retained",tag,p,j,a[j],b[j],delta_y,n_delta])

func shape_payload(s:Shape3D)->Variant:
	if s is BoxShape3D: return ["box",s.size]
	if s is ConcavePolygonShape3D: return ["concave",s.backface_collision,s.get_faces()]
	if s is ConvexPolygonShape3D: return ["convex",s.points]
	if s is SphereShape3D: return ["sphere",s.radius]
	if s is CylinderShape3D: return ["cylinder",s.radius,s.height]
	if s is CapsuleShape3D: return ["capsule",s.radius,s.height]
	if s is SeparationRayShape3D: return ["ray",s.length,s.slide_on_slope]
	if s is WorldBoundaryShape3D: return ["world boundary",s.plane]
	if s is HeightMapShape3D: return ["height map",s.map_width,s.map_depth,s.map_data]
	return null

func classify(body:StaticBody3D)->String:
	var n:Node=body
	while n!=null:
		if String(n.name) in ["H03Bowl","H03ClosedPerimeter","H03SumpDetail"]:return "bowl"
		n=n.get_parent()
	return "other"

func fingerprint(view:Node3D)->Dictionary:
	var physical:Dictionary={}
	var macros:=0
	var shape_count:=0
	var body_count:=0
	for value in view.find_children("*","StaticBody3D",true,false):
		var body:=value as StaticBody3D
		if body.name=="MacroFormationCollision":
			macros += 1
			continue
		body_count+=1
		var parts:Array=[]
		for n in body.get_children():
			if n is CollisionShape3D:
				shape_count+=1
				var shape:=n as CollisionShape3D
				var data:Variant=shape_payload(shape.shape)
				ck(data!=null,["known physical shape",body.get_path(),shape.shape.get_class()])
				parts.append([shape.global_transform,shape.disabled,data])
			elif n is CollisionPolygon3D:
				shape_count+=1
				parts.append([n.global_transform,n.disabled,n.polygon,n.depth])
		var hash:=HashingContext.new()
		hash.start(HashingContext.HASH_SHA256)
		hash.update(var_to_bytes([name_key(body),body.collision_layer,body.collision_mask,parts]))
		var k:=hash.finish().hex_encode()
		var entry:Dictionary=physical.get(k,{"count":0,"name":name_key(body),"sector":classify(body),"at":body.global_position})
		entry.count+=1
		physical[k]=entry
	ck(macros==1,["one macro formation in scene",view.name,macros])
	return {"static_nonmacro_body_count":body_count,"shapes":shape_count,"inventory":physical}

func retain_members(control:Dictionary, actual:Dictionary,tag:String, only_bowl:bool=false)->int:
	var n:=0
	for k:String in control:
		var r:Dictionary=control[k]
		if only_bowl and r.sector!="bowl": continue
		n += r.count
		ck(actual.has(k) and actual[k].count==r.count,["retained full physical shape fingerprint",tag,r])
	return n

func negatives(view:Node3D)->void:
	for row in [[Vector2(-458.19,-9.33),"LU02FreightPadSurface"],[Vector2(-183,194),"H03Bowl/Collision"]]:
		var at:Vector2=row[0]
		var first:=vertical(at)
		ck(not first.is_empty() and name_key(first.collider)==row[1],["expected cleared-floor body for removal control",row])
		if first.is_empty():continue
		var body:=first.collider as StaticBody3D
		var prior:=body.collision_layer
		body.collision_layer=0
		await settle()
		ck(vertical(at).is_empty(),["masking sole floor leaves no buried duplicate body",row])
		body.collision_layer=prior
		await settle()
		ck(vertical(at).rid==first.rid,["restored intended floor",row])
	var pt:=Vector2(-458.19,-9.33)
	var top:=vertical(pt)
	if top.is_empty():return
	var extra:=StaticBody3D.new()
	extra.name="QA_TwinFloorMustBeDetected"
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.15,.03,.15)
	var c:=CollisionShape3D.new()
	c.shape=shape
	extra.add_child(c)
	view.add_child(extra)
	extra.global_position=Vector3(pt.x,top.position.y-.0155,pt.y)
	await settle()
	ck(layer_twins(row_at(pt))==1,"positive duplicate-floor control detected")
	extra.queue_free()
	await settle()
	ck(layer_twins(row_at(pt))==0,"after removal only original floor remains")

func baseline_from_scene_tree()->Dictionary:
	var freight:=scene(FREIGHT)
	if freight==null: return {}
	await settle()
	var fs:=freight_points()
	var f_hits:=ray_rows(fs)
	var f_objects:=fingerprint(freight)
	await dismiss(freight)
	var shell:=scene(SHELL)
	if shell==null: return {}
	await settle()
	var bs:=bowl_points()
	var b_hits:=ray_rows(bs)
	var dry:=rect_grid(Rect2(-480.89,150.11,33.71,85.76),26,38)
	var dry_hits:=ray_rows(dry)
	var b_objects:=fingerprint(shell)
	await dismiss(shell)
	return {"schema":1,"freight_columns":fs,"freight_hits":f_hits,"freight_inventory":f_objects,
		"bowl_columns":bs,"bowl_hits":b_hits,"bowl_inventory":b_objects,"dry_columns":dry,"dry_hits":dry_hits}

func _run()->void:
	var opts:=OS.get_cmdline_user_args()
	var capture:=opts.size()==2 and opts[0]=="--snapshot"
	var external:=opts.size()>=2 and opts[0]=="--compare-snapshot"
	var proof:Dictionary
	if external:
		var data:=FileAccess.open(opts[1],FileAccess.READ)
		if data==null: quit(2); return
		var value:Variant=data.get_var(false)
		if not value is Dictionary or value.get("schema")!=1: quit(2); return
		proof=value
	else:
		proof=await baseline_from_scene_tree()
		if proof.is_empty(): quit(2); return
	if capture:
		var dest:=FileAccess.open(opts[1],FileAccess.WRITE)
		if dest==null: quit(2); return
		dest.store_var(proof,false)
		dest.close()
		print("WHOLE_DISTRICT_AB_BASELINE ",JSON.stringify({"strict_shape_schema":proof.schema,"checks":checks,"failures":failures,
			"cp12_columns":proof.freight_columns.size(),"cp13_columns":proof.bowl_columns.size(),"dry_columns":proof.dry_columns.size(),
			"cp12_bodies":proof.freight_inventory.static_nonmacro_body_count,"cp13_bodies":proof.bowl_inventory.static_nonmacro_body_count}))
		quit(0 if failures==0 else 1); return
	var fs:PackedVector2Array=proof.freight_columns
	var bs:PackedVector2Array=proof.bowl_columns
	var dry:PackedVector2Array=proof.dry_columns
	var f_hits:Array=proof.freight_hits
	var b_hits:Array=proof.bowl_hits
	var dry_hits:Array=proof.dry_hits
	var f_objects:Dictionary=proof.freight_inventory
	var b_objects:Dictionary=proof.bowl_inventory
	var target:=BOTH
	if external and opts.size()==3: target=opts[2]
	elif not external and opts.size()==1: target=opts[0]
	var united:=scene(target)
	if united==null: quit(2); return
	await settle()
	var actual:=fingerprint(united)
	var f_match:=retain_members(f_objects.inventory,actual.inventory,"CP12 freight and shared world")
	var b_match:=retain_members(b_objects.inventory,actual.inventory,"CP13 bowl and perimeter",true)
	# Expect the union only; a copied-district body or a surprise physical art
	# object isn't accepted as anonymous decoration.
	var expected:Dictionary=f_objects.inventory.duplicate()
	for k:String in b_objects.inventory:
		var b:Dictionary=b_objects.inventory[k]
		if b.sector=="bowl":
			ck(not expected.has(k),["independent addition with no overlapped old physics",b.name])
			expected[k]=b
	for k:String in actual.inventory:
		var q:Dictionary=actual.inventory[k]
		ck(expected.has(k) and q.count==expected[k].count,["only intended static shapes in assembled scene",q])
	compare(fs,f_hits,"CP12")
	compare(bs,b_hits,"CP13")
	compare(dry,dry_hits,"H03D untouched")
	ck(preserved_voids>=dry.size(),"held H03D void remains")
	var old_entry:=String(ProjectSettings.get_setting("application/run/main_scene",""))
	ck(old_entry=="res://main.tscn",["default is not this preview",old_entry])
	await negatives(united)
	print("WHOLE_DISTRICT_A_B ",JSON.stringify({"checks":checks,"failures":failures,"first_errors":bad,
		"cp12_shape_fingerprints_retained":f_match,"cp13_bowl_shape_fingerprints_retained":b_match,
		"combined_nonmacro_bodies":actual.static_nonmacro_body_count,"combined_shapes":actual.shapes,
		"cp12_columns":fs.size(),"cp13_columns":bs.size(),"dry_cut_columns":dry.size(),
		"probe_columns":probe_columns,"preserved_voids":preserved_voids,"candidate_support_hits":native_support_hits,
		"max_height_delta_mm":max_height_delta*1000.,"max_point_delta_mm":max_location_delta*1000.,"max_normal_delta":max_normal_delta,
		"coincident_layers_before":baseline_coincident,"coincident_layers_after":candidate_coincident,
		"tie_order_only_changes":tie_order_only_changes,"separate_pristine_snapshot":external,"published":false}))
	quit(0 if failures==0 else 1)
