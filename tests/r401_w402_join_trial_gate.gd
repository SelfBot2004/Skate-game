extends "res://tests/r401_central_recovered_gate.gd"
const FIXTURE := "res://examples/breakwater_r74/BreakwaterR74R401W402JoinTrialQA.tscn"
const FIRST := 255.75
const LAST := 318.75
const PREFIX := "R401W402Join"

func run()->void:
	var old:Node3D=load(OLD).instantiate()
	root.add_child(old)
	for i in 10:await physics_frame
	var preserved:=shape_locks(old)
	var points:Array[Array]=[]
	for i in 36:
		for j in 48:
			var p:=Vector2(-411.84+i*.67,145.73+j*1.31)
			var h:=ray(Vector3(p.x,4.,p.y),Vector3(p.x,-3.,p.y))
			if not h.is_empty():points.append([p,str(h.collider.name),h.position.y])
	old.free()
	var w:Node3D=load(FIXTURE).instantiate()
	root.add_child(w)
	for i in 12:await physics_frame
	var t:=w.get_node("R74Terrain")
	var caps:=w.get_node("R401CentralHolds")
	ck(t.r401_central_installed,"joined road installed")
	ck(caps.closed_ready,"native outer caps")
	ck(w.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro owner")
	if not errs.is_empty():
		print("R401_W402_JOIN "+JSON.stringify({"errors":errs,"checks":checks}))
		quit(1)
		return
	var actual:=shape_locks(w)
	for key:String in preserved:
		var before:Array=preserved[key]
		var after:Array=actual.get(key,[])
		ck(after.size()==3 and after[0].is_equal_approx(before[0]) and after[1]==before[1] and after[2]==before[2],
			["preserve collision hash",key])
	var keep:=0
	for entry:Array in points:
		var p:Vector2=entry[0]
		var bypass:=false
		for cut:Dictionary in t._r401_central_cuts:
			if (cut.bounds as Rect2).grow(.06).has_point(p):
				bypass=true
				break
		if bypass:continue
		keep+=1
		var h:=ray(Vector3(p.x,4.,p.y),Vector3(p.x,-3.,p.y))
		ck(not h.is_empty() and str(h.collider.name)==entry[1] and absf(h.position.y-entry[2])<.00010,
			["protected native ground",p])
	var cap_rids:Array[RID]=[]
	for d:Dictionary in caps.installed.values():
		cap_rids.append(d.body.get_rid())
	var max_delta:=0.
	var ground_columns:=0
	for j in 440:
		var s:=lerpf(FIRST+.011,LAST-.011,float(j)/439.)
		for u:float in [-3.599,-2.75,-1.45,-.21,0.,.21,1.45,2.75,3.599]:
			var p:Vector2=t._r401_central_xz(s,u)
			var y:float=t.r401_central_surface_y(s,u)
			var b:=Vector3(p.x,y+.023,p.y)
			var h:=ray(b,b-Vector3.UP*.10,cap_rids)
			ground_columns+=1
			var correct:bool=not h.is_empty() and h.collider.get_parent().name==PREFIX+"Carriageway"
			ck(correct,["native carriageway ownership",s,u])
			if correct:
				var drift:=absf(h.position.y-y)
				max_delta=maxf(max_delta,drift)
				ck(drift<=.0041,["analytic road grade",s,u,drift])
				var skip:Array[RID]=cap_rids.duplicate()
				skip.append(h.rid)
				ck(ray(b,Vector3(p.x,-3.,p.y),skip).is_empty(),["no second floor",s,u])
	for s:float in [268.09,268.25,269.75,271.25,271.41]:
		var normal:Vector2=t.r401_central_right_at(s)
		var dir:=Vector3(normal.y,0.,-normal.x)
		for u:float in [-3.50,-1.75,0.,1.75,3.50]:
			var p:Vector2=t._r401_central_xz(s,u)
			var y:float=t.r401_central_surface_y(s,u)
			var a:=Vector3(p.x,y+.49,p.y)
			ck(ray(a-dir*.55,a+dir*.55).is_empty(),["former cap gone only in trial",s,u])
	var cap_hits:=0
	for item:Dictionary in caps.installed.values():
		var s:float=item.station
		var normal:Vector2=t.r401_central_right_at(s)
		var dir:=Vector3(normal.y,0.,-normal.x)
		for u:float in [-3.50,-1.75,0.,1.75,3.50]:
			var p:Vector2=t._r401_central_xz(s,u)
			var b:=Vector3(p.x,t.r401_central_surface_y(s,u)+.51,p.y)
			for sign:float in [-1.,1.]:
				var h:=ray(b+sign*dir*.58,b-sign*dir*.58)
				var ok:bool=not h.is_empty() and h.collider==item.body
				ck(ok,["outer cap ray exact body",s,u,sign])
				if ok:cap_hits+=1
	var payload={"checks":checks,"errors":errs,"protected_shape_count":preserved.size(),
		"protected_floor_columns":keep,"native_carriageway_columns":ground_columns,"max_floor_error_mm":max_delta*1000.,
		"closed_caps":caps.installed.size(),"cap_rays":cap_hits,"measured_new_hard_m":3.,
		"full_test_fixture_hard_m":[FIRST,LAST],
		"release_status":"GEOMETRY_ONLY_ISOLATED_PREVIEW_NO_THROUGH_ROUTE_OR_FOOTWAY"}
	var footprint:Dictionary={"formation":[],"caps":[]}
	for cut:Dictionary in t._r401_central_cuts:
		var poly:Array=[]
		for p:Vector3 in cut.verts:poly.append([p.x,p.z])
		footprint.formation.append(poly)
	for item:Dictionary in caps.installed.values():
		var poly:Array=[]
		for p:Vector2 in item.footprint:poly.append([p.x,p.y])
		footprint.caps.append(poly)
	var path:=OS.get_environment("R401_W402_JOIN_NATIVE")
	if not path.is_empty():
		var f:=FileAccess.open(path,FileAccess.WRITE)
		if f!=null:f.store_string(JSON.stringify(footprint))
	print("R401_W402_JOIN "+JSON.stringify(payload))
	quit(0 if errs.is_empty() else 1)
