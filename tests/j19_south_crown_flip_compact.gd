extends "res://tests/j19_three_arm_stock_crossing.gd"
## Keep all source vertices and every original approach shape; flip one pad edge only.
const Source=preload("res://examples/breakwater_r74/j19_three_arm/j19_three_arm_terrain.gd")
const LEFT:=2512
const RIGHT:=2515
func set_face(out:PackedVector3Array,i:int,a:Vector3,b:Vector3,c:Vector3)->PackedVector3Array:
	if (c-a).cross(b-a).y<0.:
		var temp:=b
		b=c
		c=temp
	out[i*3]=a
	out[i*3+1]=b
	out[i*3+2]=c
	return out
func emit(group:Node3D,parts:Dictionary,prefix:String,flip:bool)->void:
	for key:String in parts:
		var raw:PackedVector3Array=parts[key].faces
		if raw.is_empty(): continue
		if key=="Carriageway" and prefix=="J19Pad" and flip:
			var orig_a:=raw.slice(LEFT*3,LEFT*3+3)
			var orig_b:=raw.slice(RIGHT*3,RIGHT*3+3)
			var common:=PackedVector3Array()
			var p:=Vector3.INF
			var q:=Vector3.INF
			for vv in orig_a:
				if vv in orig_b:common.append(vv)
				else:p=vv
			for vv in orig_b:
				if vv not in orig_a:q=vv
			assert(common.size()==2 and p.is_finite() and q.is_finite())
			assert(p==Vector3(-102.59729766845703,.6783000230789185,70.3880615234375))
			assert(q==Vector3(-102.4000015258789,.6748777031898499,70.72000122070312))
			raw=set_face(raw,LEFT,p,q,common[0])
			raw=set_face(raw,RIGHT,p,q,common[1])
		var b:=StaticBody3D.new()
		b.name=prefix+key
		var cs:=CollisionShape3D.new()
		var sh:=ConcavePolygonShape3D.new()
		sh.set_faces(raw)
		cs.shape=sh
		b.add_child(cs)
		group.add_child(b)

func run()->void:
	var geometry:=Source.new()
	geometry.grid=geometry.load_json(geometry.TERRAIN).get("grid",{})
	geometry._north_source=geometry.SOURCE.new()
	geometry._south_source=geometry.MID_SOURCE.new()
	geometry.e03_join_accepted=geometry._north_source.prepare_source(geometry.grid)
	geometry.e03_mid_join_accepted=geometry._south_source.prepare_source(geometry.grid)
	geometry._j19_prepare()
	if geometry._j19_parts.is_empty():
		printerr(geometry.j19_reason)
		quit(2)
		return
	var result:Array=[]
	for changed:bool in [false,true]:
		var fixture:=Node3D.new()
		root.add_child(fixture)
		emit(fixture,geometry._j19_parts,"J19Pad",changed)
		emit(fixture,geometry._south_source._e03_central_parts[0],"E03MidJoin",false)
		for i in 5:await physics_frame
		for lateral:float in [-.015,0.,.015]:
			var r:=await one(geometry,"south",-1.,lateral)
			r["flipped"]=changed
			result.append(r)
		fixture.queue_free()
		for i in 3:await physics_frame
	geometry._north_source.free()
	geometry._south_source.free()
	geometry.free()
	print("J19_CROWN_FLIP "+JSON.stringify({"scope":"exact compact original south source and pad only; no macro or guards mounted; no credits",
		"flipped_source_faces":[LEFT,RIGHT],"cases":result}))
	quit(0)
