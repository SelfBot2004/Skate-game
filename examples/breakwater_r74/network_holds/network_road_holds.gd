extends "res://examples/breakwater_r74/p75_approach_holds/p75_approach_holds.gd"
## Additional network preview hardware. Private opt-in scene; uses the same
## closure design family without mutating any existing barrier or road node.
@export var route: String = "N03"
@export var native_prefix: String = "n03"
@export var approved_spans: Array[Vector2] = [Vector2(42.,107.),Vector2(118.,132.),Vector2(195.,247.),Vector2(348.,384.),Vector2(429.,496.)]
@export var approved_cut_half := 6.26
@export var cap_feather := 1.25

func _install() -> void:
	if approved_spans.is_empty() or closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var surface:=get_parent().get_node_or_null("R74Terrain")
	if surface==null or surface.get(native_prefix+"_installed")!=true:
		return
	for method:String in ["_center_at","_right_at","_surface_y"]:
		if not surface.has_method(native_prefix+method):
			return
	var actual:Variant=surface.get(native_prefix+"_spans")
	if actual is Vector2:
		actual=[actual]
	if not actual is Array:
		var item:Variant=surface.get(native_prefix+"_span")
		actual=[item] if item is Vector2 else null
	if not actual is Array or actual != approved_spans:
		push_error(route + " hold needs the exact approved road spans.")
		return
	var plan:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	var register:Variant=JSON.parse_string(FileAccess.get_file_as_string(REG))
	if not plan is Dictionary or not register is Dictionary:
		return
	var reserves:Dictionary={}
	for row:Dictionary in plan.get("items",[]):
		if row.layer in ["buildings","yards","parking","stunt_envelopes","waste"]:
			if row.has("bounds") and row.bounds.size()==4:
				var a:=Vector2(row.bounds[0],row.bounds[1])
				var b:=Vector2(row.bounds[2],row.bounds[3])
				reserves[row.id]=PackedVector2Array([a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)])
			elif row.get("geometry",{}).get("type")=="Polygon":
				reserves[row.id]=_polygon(row.geometry.coordinates[0])
	for cross:Dictionary in register.get("physical_crossing_candidates",[]):
		if cross.road==route:
			var station:=float(cross.chainage_m)
			for span:Vector2 in approved_spans:
				if station>=span.x-cap_feather and station<=span.y+cap_feather:
					push_error(route + " hold includes crossing candidate " + str(cross.id))
					return
	var specs: Array[Dictionary]=[]
	for i in approved_spans.size():
		var span:=approved_spans[i]
		for j in 2:
			# Two curved tips need another 20 mm to keep all panel edges
			# strictly on their own pavement, not just the center.
			var inset:=.18 if route=="N03" and ((i==0 and j==1) or (i==2 and j==0)) else INSET
			var s:=span.x+inset if j==0 else span.y-inset
			var c:Vector3=surface.call(native_prefix+"_center_at",s)
			var n:Vector2=surface.call(native_prefix+"_right_at",s)
			if not c.is_finite() or absf(n.length()-1.)>.005:
				return
			var xz:=Vector2(c.x,c.z)
			var front:=Vector2(-n.y,n.x)
			var half:=approved_cut_half+.05
			var quad:=PackedVector2Array([xz-n*half-front*DEPTH*.5,xz+n*half-front*DEPTH*.5,xz+n*half+front*DEPTH*.5,xz-n*half+front*DEPTH*.5])
			for key:String in reserves:
				if not Geometry2D.intersect_polygons(quad,reserves[key]).is_empty():
					push_error(route+" cap intersects "+key)
					return
			var bottom:=INF
			for ratio:float in [-1.,-.85,-.60,-.30,0.,.30,.60,.85,1.]:
				var y:float=surface.call(native_prefix+"_surface_y",s,approved_cut_half*ratio)
				bottom=minf(bottom,y)
			if not is_finite(bottom):
				return
			var id:=route+"Section%02d"%int(i+1)+("StartHold" if j==0 else "EndHold")
			specs.append({"id":id,"xz":xz,"axis":n,"station":s,"bottom":bottom-.195,"terminal":span.x if j==0 else span.y,"offset_sign":1. if j==0 else -1.,"inset_m":inset,"footprint":quad,"width":half*2.0})
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	for spec:Dictionary in specs:
		_network_panel(spec)
	closed_ready=installed.size()==2*approved_spans.size()

func _network_panel(spec:Dictionary) -> void:
	var n:Vector2=spec.axis
	var xz:Vector2=spec.xz
	var w:float=spec.width
	var body:=StaticBody3D.new()
	body.name=spec.id
	body.position=Vector3(xz.x,spec.bottom,xz.y)
	body.rotation.y=-atan2(n.y,n.x)
	body.collision_layer=1
	body.collision_mask=0
	body.add_to_group(native_prefix+"_terminal_guard")
	add_child(body)
	var hitbox:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,HEIGHT,DEPTH)
	hitbox.shape=shape
	hitbox.position.y=.5*HEIGHT
	body.add_child(hitbox)
	var batches:Dictionary={}
	var bays:=maxi(2,ceili(w/1.9))
	for i in bays+1:
		var x:=lerpf(-w*.5+.065,w*.5-.065,float(i)/bays)
		_part(batches,_metal,Vector3(x,.648,0),Vector3(.105,1.262,.115))
		_part(batches,_zinc,Vector3(x,1.282,0),Vector3(.13,.034,.142))
		_part(batches,_zinc,Vector3(x,.241,0),Vector3(.13,.070,.163))
		for off:float in [-.054,.054]:
			_part(batches,_dark,Vector3(x+off,.267,.072),Vector3(.019,.015,.013))
	for j in ceili(w/.166):
		var x:=lerpf(-w*.5+.035,w*.5-.035,float(j)/float(ceili(w/.166)-1))
		_part(batches,_metal,Vector3(x,.65,0),Vector3(.015,1.12,.031))
	for y:float in [.23,.68,1.18]:
		_part(batches,_zinc,Vector3(0,y,0),Vector3(w-.030,.041,.084))
	for i in 11:
		var x:=lerpf(-w*.46,w*.46,float(i)/10)
		_part(batches,_dark,Vector3(x,.61,0),Vector3(.52,.150,.150))
		_part(batches,_warning,Vector3(x,.61,0),Vector3(.332,.101,.168))
	_part(batches,_dark,Vector3(0,.925,0),Vector3(2.9,.23,.129))
	var visual:=MeshInstance3D.new()
	visual.name="BatchedClosedRoadScreen"
	var m:=ArrayMesh.new()
	for mat:Material in batches:
		(batches[mat] as SurfaceTool).commit(m)
	visual.mesh=m
	body.add_child(visual)
	for face:float in [-1.,1.]:
		var label:=Label3D.new()
		label.text=route+" • NO THROUGH ROAD"
		label.modulate=Color("#e8dfc8")
		label.position=Vector3(0,.925,.068*face)
		label.font_size=35
		label.pixel_size=.0039
		label.outline_size=0
		label.double_sided=false
		label.rotation.y=0. if face>0 else PI
		body.add_child(label)
	spec.body=body
	installed[spec.id]=spec
