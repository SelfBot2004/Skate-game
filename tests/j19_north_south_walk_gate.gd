extends "res://tests/j19_joined_footway_gate.gd"
## Exactly emitted approach and pad triangles, with optional full-host guard replay.
const THREE="res://examples/breakwater_r74/j19_three_arm/BreakwaterJ19ThreeArmQA.tscn"
const TERR=preload("res://examples/breakwater_r74/j19_three_arm/j19_three_arm_terrain.gd")
var physical_faces:Dictionary={}
var caps_report:Dictionary={}

func emit_parts(container:Node3D,parts:Dictionary,prefix:String)->void:
	for part:String in parts:
		var faces:PackedVector3Array=parts[part].faces
		if faces.is_empty():continue
		var body:=StaticBody3D.new()
		body.name=prefix+part
		var c:=CollisionShape3D.new()
		var shape:=ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		c.shape=shape
		body.add_child(c)
		container.add_child(body)
		physical_faces[body.name]=faces.size()/3

func native_caps(tree:Node3D,world:PhysicsDirectSpaceState3D)->void:
	var groups:Dictionary={"E03WestJoinHolds":["E03Section01StartHold",28.16],
		"E03MidJoinHolds":["E03Section01EndHold",123.09],"E05WestHolds":["E05Section01EndHold",27.59]}
	for name:String in groups:
		var caps:Dictionary=tree.get_node(name).installed
		var want:Array=groups[name]
		var cap:Dictionary=caps.get(want[0],{})
		need(caps.size()==1 and not cap.is_empty(),"expected only original outside cap "+name)
		if cap.is_empty():continue
		need(absf(float(cap.station)-float(want[1]))<.0001,"original cap station "+name)
		var n:=0
		var axis:Vector2=cap.axis
		var longitudinal:=Vector2(-axis.y,axis.x)
		for u:float in [-5.9,-3.5,0.,3.5,5.9]:
			var p:Vector2=cap.xz+axis*u
			for signum:float in [-1.,1.]:
				var a:=p+longitudinal*(.55*signum)
				var b:=p-longitudinal*(.55*signum)
				var y:float=cap.bottom+.63
				var hit:=mask_cast(world,Vector3(a.x,y,a.y),Vector3(b.x,y,b.y))
				var good:bool=not hit.is_empty() and hit.collider==cap.body
				need(good,"original guard collision "+str([name,u,signum]))
				n+=int(good)
		caps_report[name]={"station_m":cap.station,"stop_rays":n}

func seam(p:Dictionary,owner:String,world:PhysicsDirectSpaceState3D)->Dictionary:
	var c:=Vector2(p.xz[0],p.xz[1])
	var side:=Vector2(p.right_xz[0],p.right_xz[1])
	var into:=Vector2(p.inward_xz[0],p.inward_xz[1])
	var shape:=CapsuleShape3D.new()
	shape.radius=CLEAR_RADIUS
	shape.height=1.78
	var result:Dictionary={}
	for direction:float in [-1.,1.]:
		var floor_count:=0
		var sole_count:=0
		var heads:=0
		var travels:=0
		var minimum:=INF
		var maximum:=0.
		var jump:=0.
		var long_grade:=0.
		var cross_grade:=0.
		var prior:Array[float]=[]
		for d:float in DEPTHS:
			var row:Array[float]=[]
			var base:=c+into*d
			for u:float in OFFSETS:
				var x:=base+side*direction*u
				var h:=ray(world,x)
				need(not h.is_empty(),"unsupported "+str([owner,direction,d,u]))
				if h.is_empty():
					row.append(NAN)
					continue
				var body:=h.collider as StaticBody3D
				var label:=str(body.name if body.name!="Collision" else body.get_parent().name)
				var pref:=owner if d<0. else "J19Pad"
				need(label.begins_with(pref) and label.ends_with("Footway"),"wrong footway owner "+str([owner,direction,d,u,label]))
				floor_count+=1
				var sole:=ray(world,x,[body.get_rid()]).is_empty()
				need(sole,"duplicate support "+str([owner,direction,d,u]))
				sole_count+=int(sole)
				row.append(h.position.y)
			for u:float in [3.98,4.25,4.56,4.87,5.13]:
				var h:=ray(world,base+side*direction*u)
				if h.is_empty():continue
				var clear:=capsule_clear(world,h.position,shape)
				need(clear,"blocked standing envelope "+str([owner,direction,d,u]))
				heads+=int(clear)
			var a:=ray(world,base+side*direction*3.43)
			var b:=ray(world,base+side*direction*3.595)
			need(not a.is_empty() and not b.is_empty(),"existing kerb and road support")
			if not a.is_empty() and not b.is_empty():
				var rise:float=b.position.y-a.position.y
				need(rise>.085 and rise<.141,"ordinary kerb must not become a crossing "+str([owner,direction,d,rise]))
				minimum=minf(minimum,rise)
				maximum=maxf(maximum,rise)
			for i in range(1,row.size()):
				if is_finite(row[i]) and is_finite(row[i-1]):
					cross_grade=maxf(cross_grade,100.*absf(row[i]-row[i-1])/float(OFFSETS[i]-OFFSETS[i-1]))
			var k:=DEPTHS.find(d)
			if not prior.is_empty():
				for i in row.size():
					if not is_finite(prior[i]) or not is_finite(row[i]):continue
					var dy:=absf(row[i]-prior[i])
					long_grade=maxf(long_grade,100.*dy/(d-float(DEPTHS[k-1])))
					if d>0. and DEPTHS[k-1]<0.:jump=maxf(jump,dy)
			prior=row
		for u:float in [4.,4.56,5.08]:
			var a:=c+side*direction*u-into*1.40
			var b:=c+side*direction*u+into*1.70
			var h0:=ray(world,a)
			var h1:=ray(world,b)
			if h0.is_empty() or h1.is_empty():continue
			var p0:Vector3=h0.position+Vector3.UP*1.2
			var p1:Vector3=h1.position+Vector3.UP*1.2
			for forward:bool in [true,false]:
				var h:=mask_cast(world,p0 if forward else p1,p1 if forward else p0)
				need(h.is_empty(),"obstruction at chest above local grade "+str([owner,direction,u]))
				travels+=int(h.is_empty())
		need(jump<.0015 and long_grade<6. and cross_grade<6.,"east gate thresholds retained "+str([owner,direction,jump,long_grade,cross_grade]))
		result["negative" if direction<0. else "positive"]={
			"supports":floor_count,"single_support":sole_count,"standing_capsules":heads,"chest_rays":travels,
			"sampled_kerb_height_mm":[minimum*1000.,maximum*1000.],"seam_rise_16mm_bracket_mm":jump*1000.,
			"sampled_long_grade_pct":long_grade,"sampled_cross_grade_pct":cross_grade}
	return result

func run()->void:
	var full:bool="--full" in OS.get_cmdline_user_args()
	var view:Node3D
	var data:Dictionary
	if full:
		print("J19_NS_FULL_LOAD")
		view=load(THREE).instantiate() as Node3D
		root.add_child(view)
		for i in 15:await physics_frame
		var t:=view.get_node("R74Terrain")
		if not t.j19_ready or not t.e03_join_installed or not t.e03_mid_join_installed:
			printerr("unavailable complete held source: ",t.j19_reason)
			quit(1)
			return
		data=t.j19_portals
		need(view.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one full-host macro owner")
		native_caps(view,view.get_world_3d().direct_space_state)
	else:
		var t:=TERR.new()
		t.grid=t.load_json(t.TERRAIN).get("grid",{})
		t._north_source=t.SOURCE.new()
		t._south_source=t.MID_SOURCE.new()
		t.e03_join_accepted=t._north_source.prepare_source(t.grid)
		t.e03_mid_join_accepted=t._south_source.prepare_source(t.grid)
		t._j19_prepare()
		if not t.e03_join_accepted or not t.e03_mid_join_accepted or t._j19_parts.is_empty():
			printerr("unavailable original bounded source: ",t.j19_reason)
			t._north_source.free()
			t._south_source.free()
			t.free()
			quit(1)
			return
		data=t.j19_portals.duplicate(true)
		view=Node3D.new()
		root.add_child(view)
		emit_parts(view,t._south_source._e03_central_parts[0],"E03MidJoin")
		emit_parts(view,t._north_source._e03_central_parts[0],"E03WestJoin")
		emit_parts(view,t._j19_parts,"J19Pad")
		t._north_source.free()
		t._south_source.free()
		t.free()
		for i in 3:await physics_frame
	var world:=view.get_world_3d().direct_space_state
	var reports:Dictionary={}
	for k:String in ["north","south"]:
		reports[k]=seam(data[k],"E03WestJoin" if k=="north" else "E03MidJoin",world)
	print("J19_NS_WALK "+JSON.stringify({"scope":"full held host" if full else "compact original emitted source parts, no macro or physical caps mounted",
		"failure_count":failed,"errors":errors,"assertions":assertions,"portals":reports,"caps":caps_report,
		"source_face_counts":physical_faces,"native_data_sha256":FileAccess.get_sha256(TERR.THREE_ARM_DATA),"opened_routes":0,"credited_m":0.}))
	quit(int(failed>0))
