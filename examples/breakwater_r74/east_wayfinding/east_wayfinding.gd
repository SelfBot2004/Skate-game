extends Node3D
## Route rehearsal signboards: simply mounted visual children, never colliders.
const ROWS:=[["QuayRehearsal",142.0,"EAST QUAY","CLOSED ROUTE PREVIEW",Color("#46a9ac")],
	["FarHold",166.0,"BARRIER AHEAD","NO THROUGH EXIT",Color("#ebaa44")]]
const OFFSET:=8.50
var signs:Array[Dictionary]=[]
var rejects:Array[String]=[]

func _ready()->void:
	_mount.call_deferred()

func _mount()->void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):return
	var road:=get_parent().get_node_or_null("R74Terrain")
	if road==null or road.get("quay_bridge_ready")!=true:return
	for _i:int in 4:await get_tree().physics_frame
	for r:Array in ROWS:
		var s:float=r[1]
		var c:Vector3=road.e01_east_center_at(s)
		var a:Vector3=road.e01_east_center_at(s-.12)
		var b:Vector3=road.e01_east_center_at(s+.12)
		var along:=Vector2(b.x-a.x,b.z-a.z).normalized()
		var side:=Vector2(-along.y,along.x)
		var p:=Vector2(c.x,c.z)+side*OFFSET
		var world:=get_world_3d().direct_space_state
		var bases:Array[Vector3]=[]
		# Check both sign feet against inherited physical support.
		for u:float in [-.68,.68]:
			var q:=p+side*u
			var floor:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x,c.y+2.,q.y),Vector3(q.x,c.y-2.,q.y),1))
			if floor.is_empty() or floor.collider.name!="MacroFormationCollision" or float(floor.normal.y)<.98:
				rejects.append(str(r[0])+" has no untouched vergeside substrate")
				break
			bases.append(floor.position)
		if bases.size()!=2:continue
		var y:=maxf(bases[0].y,bases[1].y)+1.45
		var display:=Node3D.new()
		display.name=r[0]
		add_child(display)
		display.position=Vector3(p.x,y,p.y)
		# Basis +Z faces traffic from Customs (lower chainage).
		display.rotation.y=atan2(-along.x,-along.y)
		var panel:=_box(display,"PowderCoatedCabinet",Vector3(1.93,.53,.076),Vector3.ZERO,Color("#202c32"))
		_box(display,"ReflectiveHeader",Vector3(1.93,.038,.004),Vector3(0.,.23,.040),r[4])
		_box(display,"DuskBackboard",Vector3(1.82,.44,.006),Vector3(0.,-.002,.041),Color("#253841"))
		_glyph(display,"Headline",r[2],Color("#f0f5f2"),.076,.0031,58)
		_glyph(display,"Subhead",r[3],r[4],-.114,.00265,34)
		for i:int in 2:
			var h:=y-bases[i].y
			var u:float=-.68 if i==0 else .68
			_box(display,"SteelPost"+str(i),Vector3(.068,h+.015,.068),Vector3(u,-h*.5,-.03),Color("#626e72"))
			_box(display,"AnchorShoe"+str(i),Vector3(.19,.045,.15),Vector3(u,-h+.023,-.03),Color("#3b474c"))
		signs.append({"node":display,"panel":panel,"station":s,"x":p.x,"z":p.y,"offset":OFFSET,
			"lettering":[r[2],r[3]],"ground_bases":bases,"marker_half_width":.965})

func _box(parent:Node3D,label:String,size:Vector3,at:Vector3,color:Color)->MeshInstance3D:
	var m:=MeshInstance3D.new()
	m.name=label
	m.position=at
	var shape:=BoxMesh.new()
	shape.size=size
	m.mesh=shape
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=.77
	m.material_override=material
	parent.add_child(m)
	return m

func _glyph(parent:Node3D,id:String,value:String,color:Color,y:float,pixel:float,size:int)->void:
	var text:=Label3D.new()
	text.name=id
	text.text=value
	text.font_size=size
	text.pixel_size=pixel
	text.position=Vector3(0.,y,.047)
	text.modulate=color
	text.outline_size=0
	text.double_sided=false
	text.shaded=false
	text.no_depth_test=false
	parent.add_child(text)
