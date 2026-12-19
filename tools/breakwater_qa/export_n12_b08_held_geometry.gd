extends SceneTree
## Lightweight calculations from native builders; does not mount any scene.
const ROAD=preload("res://examples/breakwater_r74/n12_west_approach/n12_west_approach.gd")
const HOLD=preload("res://examples/breakwater_r74/n12_west_approach/n12_west_caps.gd")

func verts(r: Variant)->Array:
	var a:Array=[]
	for v:Variant in r:
		if v is Vector3: a.append([v.x,v.y,v.z])
		else: a.append([v.x,v.y])
	return a

func _initialize()->void:
	var t:=ROAD.new()
	var h:=HOLD.new()
	var terrain:Dictionary=t.load_json(t.TERRAIN)
	t.grid=terrain.grid
	var profile:Array=[]
	for row:Dictionary in terrain.road_profiles:
		if row.id=="N12":profile=row.stations_m_x_z_y
	var mid:Dictionary={"id":"N12B08PlanProbe","road":"N12","profile":profile,"width_m":6.,
		"section":"maintenance","start_m":39.5,"end_m":46.25,
		"left_pave_m":3.34,"right_pave_m":3.34,"left_cut_m":3.83,"right_cut_m":3.83}
	var left:=mid.duplicate()
	left.merge({"id":"ConnectorN12S01675","section":"left","start_m":11.25,"end_m":39.5,"left_pave_m":4.96,"left_cut_m":5.61},true)
	var right:=mid.duplicate()
	right.merge({"id":"ConnectorN12S04625","section":"right","start_m":46.25,"end_m":63.,"right_pave_m":4.96,"right_cut_m":5.61},true)
	for row:Dictionary in [left,mid,right]:t._batch_by_id[row.id]=row
	var old_caps:Array=[]
	for row:Dictionary in [left,right]:
		for side:float in [-1.,1.]:
			var s:float=row.start_m if side<0. else row.end_m
			var id:String=row.id+("StartHold" if side<0. else "EndHold")
			var g:Dictionary=h._cap_spec(t,row,s,side,id)
			old_caps.append({"id":id,"station":g.station,"terminal":g.terminal,"width_m":g.width,"footprint":verts(g.footprint)})
	var cut:Dictionary=t._batch_build(mid,Vector2(39.5,46.25))
	var formation:Array=[]
	for r:Dictionary in cut.cuts:formation.append(verts(r.verts))
	var hard_surface:Array=verts(cut.parts["Carriageway"].faces)
	var grade:Array=[]
	for s:float in [39.5,40.,41.,42.,42.7,43.,44.,45.,46.25]:
		var c:Vector3=t._batch_center(mid,s)
		var d:Vector2=t._batch_right(mid,s)
		var y:Array=[]
		for u:float in [-3.17,-3.16,-3.029,-3.,0.,3.]:
			y.append(t._batch_y(mid,s,u,Vector2(39.5,46.25)))
		grade.append({"s":s,"axis_xyz":[c.x,c.y,c.z],"right_xz":[d.x,d.y],"at_u_m":[-3.17,-3.16,-3.029,-3.,0.,3.],"y":y})
	var walk:Array=[]
	for q:Vector2 in [Vector2(-114.5,308.),Vector2(-113.,308.),Vector2(-111.5,309.5),Vector2(-111.,310.),Vector2(-111.5,303.)]:
		walk.append({"xz":[q.x,q.y],"macro_y":t.macro_y(q),"w6_raised_deck_y_if_extended":t.macro_y(q)+.116})
	var data:Dictionary={"formed_rings_xyz":formation,"hard_asphalt_triangles_xyz":hard_surface,
		"existing_planned_physical_caps":old_caps,"grade":grade,"walk_grade_samples":walk,
		"scope":"Native source functions only; mounts no scene, verifies no live collision owner and earns no roadway length."}
	print("N12_B08_LEAN "+JSON.stringify(data))
	t.free()
	h.free()
	quit()
