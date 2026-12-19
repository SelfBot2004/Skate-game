extends "res://examples/breakwater_r74/streets/e01_pc02_corridor.gd"
## Closed native terrain experiment. No main scene, live maps, or traffic import.
const DATA := "res://examples/breakwater_r74/w6_native/e01-w6-candidate.json"
func _ready() -> void:
	super._ready()
	var old := get_node_or_null("Two clear footways | no furniture")
	assert(old!=null,"Source footway not loaded")
	remove_child(old)
	old.queue_free()
	var old_stations := stations
	var unchanged := _surface()
	_strip(unchanged,-outside+1.55,-half_width-kerb_width,true)
	_strip(unchanged,half_width+kerb_width,outside,true)
	var after := PackedFloat32Array([37.0])
	for s in old_stations:
		if s>37.00001:
			after.append(s)
	stations=after
	_strip(unchanged,-outside,-outside+1.55,true)
	stations=old_stations
	_attach(unchanged,"Preserved original footways",_concrete_finish(0),true)
	var d:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_add_test_surface(d.w6_tris,"Held W6",Color("#7C827D"),4)
	_add_test_surface(d.band_tris,"Held E01 north outer band",Color("#9A9A8E"),8)

func _add_test_surface(source:Array,title:String,tone:Color,layer:int) -> void:
	var st:=_surface()
	var exact := PackedVector3Array()
	var origin := Vector3(-130.0,0.0,-42.0)
	for j in range(0,source.size(),3):
		var p:Array[Vector3]=[]
		for k in range(3):
			var q:Array=source[j+k]
			p.append(Vector3(float(q[0])+130.0,q[1],float(q[2])+42.0))
		var n:Vector3=(p[2]-p[0]).cross(p[1]-p[0])
		if n.y<0.0:
			p.reverse()
		if absf(n.y)>1e-9:
			for v:Vector3 in p:
				st.set_uv(Vector2(v.x+origin.x,v.z+origin.z))
				st.set_normal((n if n.y>0 else -n).normalized())
				st.add_vertex(v)
				exact.append(v)
	_attach(st,title,_mat(tone,.85),true)
	var view:=get_node(title) as Node3D
	view.position=origin
	for c in view.get_children():
		if c is StaticBody3D:
			c.set_meta("probe_layer",layer)
			var slot := c.get_child(0) as CollisionShape3D
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(exact)
			slot.shape=shape
