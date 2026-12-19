extends SceneTree
var space:PhysicsDirectSpaceState3D
var checks:=0
var bad:Array[String]=[]
var worst_seam:=0.0
var worst_grade:=0.0
func _initialize() -> void:
	call_deferred("_run")
func _check(ok:bool,msg:String) -> void:
	checks+=1
	if not ok: bad.append(msg)
func _hit(p:Vector2,mask:int) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,5.,p.y),Vector3(p.x,-3.,p.y),mask))
func _setlayer(n:Node,layer:int) -> void:
	if n is StaticBody3D:
		n.collision_layer=1
		if n.has_meta("probe_layer"):
			n.collision_layer=int(n.get_meta("probe_layer"))
		else:
			n.collision_layer=layer
	for c:Node in n.get_children():_setlayer(c,layer)
func _sig(n:Node,out:Array) -> void:
	if n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
		out.append(hash(n.shape.get_faces()))
	for c:Node in n.get_children():_sig(c,out)
func _find_named(n: Node,out: Array) -> void:
	if n.name == "MacroFormationCollision": out.append(n)
	for child in n.get_children(): _find_named(child,out)

func _sig_exact(n: Node,out: Array) -> void:
	if n is CollisionShape3D and n.shape is ConcavePolygonShape3D:
		out.append([n.global_transform,n.shape.backface_collision,n.shape.get_faces()])
	elif n is CollisionShape3D and n.shape is BoxShape3D:
		out.append([n.global_transform,n.shape.size])
	for child in n.get_children(): _sig_exact(child,out)

func _equal_collision(variant: Node,control: Node,ids: Array[String]) -> void:
	for id in ids:
		var a := variant.get_node_or_null(id)
		var b := control.get_node_or_null(id)
		if a == null or b == null:
			_check(false,"comparison body missing " + id)
			continue
		var sa: Array = []
		var sb: Array = []
		_sig_exact(a,sa)
		_sig_exact(b,sb)
		_check(not sa.is_empty() and sa == sb, "changed exact native triangles or transform for " + id)

func _control(path: String) -> Node:
	var hold := SubViewport.new()
	hold.own_world_3d = true
	hold.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(hold)
	var p := load(path) as PackedScene
	var c := p.instantiate()
	hold.add_child(c)
	return c

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var combined := "--combined" in args
	var scene_path := "res://examples/breakwater_r74/BreakwaterR74BendW6QA.tscn" if combined else "res://examples/breakwater_r74/w6_native/W6NativeClosed.tscn"
	if combined:
		for item in args:
			if item.begins_with("res://"):
				scene_path = item
	var packed := load(scene_path) as PackedScene
	var current := packed.instantiate()
	root.add_child(current)
	var s := current.get_node("Street")
	var t := current.get_node("R74Terrain" if combined else "Terrain")
	if combined:
		var owners := []
		_find_named(current,owners)
		_check(owners.size()==1 and owners[0].get_parent() == t, "one actual macro formation owner")
		_check(t.stats.get("w6_closed_shared_terrain",false) and t.bend_generated and t.survey_ok and t.k316_generated and t.t34_generated, "all held sectors generated using W6 union")
		_check(current.get_node("BendClosure").generated,"actual H03/N02 holds present")
	_check(t.tie_generated,"Missing coordinated terrain cut")
	if not t.tie_generated:
		print(JSON.stringify({"checks":checks,"errors":bad}))
		quit(1)
		return
	_setlayer(s,2)
	_setlayer(t,1)
	_setlayer(t.get_node("StreetUnionFeatherCollision"),16)
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://examples/breakwater_r74/w6_native/e01-w6-candidate.json"))
	for i in range(4): await physics_frame
	space=root.world_3d.direct_space_state
	for item:Array in [[d.w6_tris,4],[d.band_tris,8]]:
		for k in range(0,item[0].size(),3):
			var a:Array=item[0][k]
			var b:Array=item[0][k+1]
			var c:Array=item[0][k+2]
			var p:=Vector2((a[0]+b[0]+c[0])/3.,(a[2]+b[2]+c[2])/3.)
			var mask:int=item[1]
			var h:=_hit(p,mask)
			_check(not h.is_empty() and _hit(p,31^mask).is_empty(),"Candidate centre unsupported/overlap "+str(p)+" expected "+str(mask)+" details "+str([_hit(p,1),_hit(p,2),_hit(p,4),_hit(p,8),_hit(p,16)].map(func(hit):return hit.get("position"))))
	var count:=0
	for ix in range(141):
		for iz in range(89):
			var p:=Vector2(lerpf(-135.00,-118.5,(ix+.57)/141.),lerpf(-45.5,-35.4,(iz+.21)/89.))
			var n:=0
			for mask:int in [1,2,4,8,16]:
				n+=int(not _hit(p,mask).is_empty())
			_check(n==1,"District missing/stacked "+str(p)+" exact "+str([p.x,p.y])+" count "+str(n))
			count+=1
	var seams:=0
	for edge in range(t.inner.size()):
		var a:Vector2=t.inner[edge]
		var b:Vector2=t.inner[(edge+1)%t.inner.size()]
		if maxf(a.y,b.y)>-38 or maxf(a.x,b.x)<-135 or minf(a.x,b.x)>-121: continue
		var n:=Vector2(-(b-a).y,(b-a).x).normalized()*.0015
		for j in range(150):
			var p:=a.lerp(b,(j+.5)/150.)
			var hi:=_hit(p+n,14)
			var ho:=_hit(p-n,16)
			_check(not hi.is_empty() and not ho.is_empty(),"W6 inner seam missing "+str(p))
			if not hi.is_empty() and not ho.is_empty():
				worst_seam=maxf(worst_seam,absf(hi.position.y-ho.position.y))
				seams+=1
	var b03:=_hit(Vector2(-155,-38),1)
	_check(not b03.is_empty() and absf(float(b03.position.y)-.8596001)<.0005,"B03 continuation changed")
	# The whole review explicitly contains the verified H03 shell. Old
	# W6-only and freight scenes must still leave the same H03 cut empty.
	var h03 := _hit(Vector2(-195,190),31)
	if scene_path == "res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn":
		var shell := current.get_node_or_null("R74Terrain/H03Bowl/Collision")
		_check(shell!=null and not h03.is_empty() and h03.collider==shell and absf(h03.position.y+1.291)<.0005,
			"whole review lost its separate closed H03 shelf")
	else:
		_check(h03.is_empty(),"legacy H03 cut filled in an older fixture")
	for p:Vector2 in [Vector2(-465,200),Vector2(0,220)]:
		_check(_hit(p,31).is_empty(),"Legacy cut/basin filled at "+str(p))
	var control := preload("res://examples/breakwater_r74/streets/E01_PC02_Expanded.tscn").instantiate()
	root.add_child(control)
	for name:String in ["E01 | crowned freight carriageway","HB2 top and face | lowered at PC02"]:
		var before: Array=[]
		var after: Array=[]
		_sig(control.get_node(name),before)
		_sig(s.get_node(name),after)
		_check(before==after and before.size()>0,"Changed stock section "+name)

	if combined:
		var bend_ref := _control("res://examples/breakwater_r74/BreakwaterR74BendQA.tscn")
		_equal_collision(current,bend_ref,["StageK316","T34Site","BendClosure","WorkshopDressing","R74Terrain/WorkshopApronSurface","R74Terrain/VA_Y04HeldApproachSurface"])
		var w6_ref := _control("res://examples/breakwater_r74/w6_native/W6NativeClosed.tscn")
		_equal_collision(current,w6_ref,["Street/Held W6","Street/Held E01 north outer band","Street/E01 | crowned freight carriageway","Street/HB2 top and face | lowered at PC02"])
		_equal_collision(t,w6_ref.get_node("Terrain"),["StreetUnionFeatherCollision"])
	var micro_places := {}
	var at:=Vector2(-131.656707763672,-41.8447074890137)
	for i in range(-64,65):
		var p := at+Vector2(i*.000005,0.)
		micro_places[p]=true
		var count_hits := 0
		for mask:int in [1,2,4,8,16]:
			count_hits += int(not _hit(p,mask).is_empty())
		_check(count_hits==1,"Old-defect precision transect support "+str([p.x,p.y])+" count "+str(count_hits))
	print(JSON.stringify({"held":true,"combined":combined,"checks":checks,"district_rays":count,"former_defect_micro_commands":129,"former_defect_micro_unique":micro_places.size(),"north_seam_rays":seams,"max_north_seam_difference_mm":worst_seam*1000.,"errors_count":bad.size(),"first_errors":bad.slice(0,24),"stats":t.stats}))
	quit(0 if bad.is_empty() and seams>500 and worst_seam<.004 else 1)
