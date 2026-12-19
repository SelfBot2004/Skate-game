extends "res://tests/n04_independent_native_gate.gd"
const SCENE := "BreakwaterR74N04Y05JoinTrialQA.tscn"
const OldTerrain:=preload("res://examples/breakwater_r74/terrain/n04_basin_terrain.gd")
const JoinTerrain:=preload("res://examples/breakwater_r74/n04_join/n04_y05_join.gd")

func configure(t:Node,spans:Array[Vector2])->bool:
	t.grid=t.load_json(t.TERRAIN).grid
	t.n04_spans=spans
	return t._basin_prepare(t._basin_road_configuration())

func _run()->void:
	var source:=OldTerrain.new()
	var join:=JoinTerrain.new()
	ck(configure(source,[Vector2(17.,26.),Vector2(35.,65.),Vector2(76.,110.),Vector2(139.,165.)]),"old source read")
	ck(configure(join,[Vector2(17.,65.),Vector2(76.,110.),Vector2(139.,165.)]),"trial source read")
	var baseline := [source._basin_build(Vector2(17.,26.)), source._basin_build(Vector2(35.,65.))]
	var fresh:=join._basin_build(Vector2(17.,65.))
	ck(not fresh.is_empty(),"new join accepted")
	for old_span:Vector2 in [Vector2(76.,110.),Vector2(139.,165.)]:
		var old:=source._basin_build(old_span)
		var now:=join._basin_build(old_span)
		ck(not old.is_empty() and not now.is_empty() and old.parts==now.parts and old.cuts==now.cuts,["unchanged other N04 route",old_span])
	if not fresh.is_empty():
		for s:float in [17.18,64.82]:
			ck(source.n04_center_at(s).is_equal_approx(join.n04_center_at(s)) and source.n04_right_at(s).is_equal_approx(join.n04_right_at(s)),["outer cap unchanged",s])
			for u:float in [-3.50,0.,3.50]:
				ck(is_equal_approx(source.n04_surface_y(s,u),join.n04_surface_y(s,u)),["outer profile unchanged",s,u])
	if fail>0:
		print("N04_Y05_JOIN "+JSON.stringify({"checks":checks,"failure_count":fail,"errors":bad,"mode":"generator"}))
		source.free();join.free();quit(1);return
	var d={"formation":[],"previous_formation":[],"carriageway":[]}
	for cut:Dictionary in fresh.cuts:
		d.formation.append(_outline(cut.verts))
	for prev:Dictionary in baseline:
		if prev.is_empty():continue
		for cut:Dictionary in prev.cuts:d.previous_formation.append(_outline(cut.verts))
	var asphalt:PackedVector3Array=fresh.parts["Carriageway"].faces
	for i in range(0,asphalt.size(),3):
		d.carriageway.append(_outline([asphalt[i],asphalt[i+1],asphalt[i+2]]))
	var fname:=OS.get_environment("N04_Y05_NATIVE_POLYGONS")
	if not fname.is_empty():
		var f:=FileAccess.open(fname,FileAccess.WRITE)
		if f!=null:f.store_string(JSON.stringify(d))
	source.free()
	if "--kernel" in OS.get_cmdline_user_args():
		var mesh:=ConcavePolygonShape3D.new()
		mesh.set_faces(asphalt)
		var surface:=StaticBody3D.new()
		var shape:=CollisionShape3D.new()
		shape.shape=mesh
		surface.add_child(shape)
		root.add_child(surface)
		await settle()
		_probe(join,surface,[] as Array[RID],false)
		join.free()
		print("N04_Y05_JOIN "+JSON.stringify({"checks":checks,"failure_count":fail,"errors":bad,"mode":"native collision kernel","columns":ray_columns,"max_error_mm":max_plane_error*1000.}))
		quit(0 if fail==0 else 1)
		return
	join.free()
	var s:=view(SCENE)
	await settle()
	var t:=s.get_node("R74Terrain")
	var holds:=s.get_node("N04BasinHolds")
	ck(t.n04_installed and s.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"installed with only one macro")
	ck(holds.closed_ready and holds.installed.size()==6,"only six outer caps remain")
	if fail==0:
		var guard_ids:Array[RID]=[]
		for cap:Dictionary in holds.installed.values():guard_ids.append(cap.body.get_rid())
		var road:=t.get_node("N04Y05JoinCarriageway/Collision") as StaticBody3D
		_probe(t,road,guard_ids,true)
		for s0:float in [25.82,35.18]:
			var n:Vector2=t.n04_right_at(s0)
			var dir:=Vector3(n.y,0.,-n.x)
			for u:float in [-3.,-1.,0.,1.,3.]:
				var p:Vector2=t._basin_xz(s0,u)
				var origin:=Vector3(p.x,t.n04_surface_y(s0,u)+.52,p.y)
				ck(state.intersect_ray(PhysicsRayQueryParameters3D.create(origin-dir*.55,origin+dir*.55,1)).is_empty(),["no old middle cap",s0,u])
		for cap:Dictionary in holds.installed.values():
			var n:Vector2=cap.axis
			var dir:=Vector3(n.y,0.,-n.x)
			for u:float in [-3.,0.,3.]:
				var p:Vector2=cap.xz+n*u
				var origin:=Vector3(p.x,cap.bottom+.61,p.y)
				for sign0:float in [-1.,1.]:
					var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(origin-sign0*dir*.60,origin+sign0*dir*.60,1))
					ck(not hit.is_empty() and hit.collider==cap.body,["exact outer cap body",cap.station,u,sign0])
	print("N04_Y05_JOIN "+JSON.stringify({"checks":checks,"failure_count":fail,"errors":bad,"mode":"native isolated scene",
		"columns":ray_columns,"max_error_mm":max_plane_error*1000.,"caps":holds.installed.size()}))
	quit(0 if fail==0 else 1)

func _outline(points:Array)->Array:
	var out:Array=[]
	for x:Vector3 in points:out.append([x.x,x.z])
	return out

func _probe(t:Node,body:StaticBody3D,caps:Array[RID],peel:bool)->void:
	for i in 244:
		var s:=lerpf(17.013,64.987,float(i)/243.)
		for u:float in [-3.46,-2.59,-1.21,-.29,0.,.29,1.21,2.59,3.46]:
			var x:Vector2=t._basin_xz(s,u)
			var y:float=t.n04_surface_y(s,u)
			var p:=Vector3(x.x,y+.034,x.y)
			var h:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*.115,1,caps))
			var ok:bool=not h.is_empty() and h.collider==body
			ray_columns+=1
			ck(ok,["exact continuous carriageway",s,u])
			if ok:
				var err:=absf(h.position.y-y)
				max_plane_error=maxf(max_plane_error,err)
				ck(err<.0034,["road grade",s,u,err])
				if peel:
					var omit:Array[RID]=caps.duplicate()
					omit.append(h.rid)
					ck(state.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*8.,1,omit)).is_empty(),["no second floor",s,u])
