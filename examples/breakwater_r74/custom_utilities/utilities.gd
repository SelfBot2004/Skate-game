extends Node3D
## Extra B27 maintenance stock, out of the existing protected staff and skate corridors.
## Static and isolated, with no circuit or drainage simulation.
const SPOOLS := preload("res://art/bd04/plant_b27/industrial-pipe-spools-view.glb")
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const NORTH_WALL := 109.
const EGRESS := 2.4
const SITES := [
	["ContainedSpareRack",Vector2(-41.5,117.5),Vector2(1.25,.59),.97732,2,"LongSpool"],
	["FlangeInspectionStand",Vector2(-40.3,113.6),Vector2(.72,.48),.429531,2,"ShortSpool"],
]
var installed: Array[Dictionary]=[]
var ready_for_review := false

func _ready() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY) or not _validate_plan(): return
	var terrain:=get_node_or_null("../R74Terrain")
	var caps:=get_node_or_null("../N04BasinHolds")
	if terrain==null or caps==null:return
	for tick in 3:await get_tree().physics_frame
	if not terrain.get("n04_installed") or not caps.get("closed_ready"):return
	var proposals:Array[Dictionary]=[]
	for site in SITES:
		var xy:Vector2=site[1]
		var size:Vector2=site[2]
		var quad: Array[Vector2]=[xy+Vector2(-size.x,-size.y),xy+Vector2(size.x,-size.y),xy+size,xy+Vector2(-size.x,size.y)]
		if quad[0].y<NORTH_WALL+EGRESS or quad[0].x < -52.0 or quad[2].x > -37.0 or quad[2].y > 118.25:return
		var lo:=INF
		var hi:=-INF
		var checks: Array[Vector2]=quad.duplicate()
		for i in 4:checks.append((quad[i]+quad[(i+1)%4])*.5)
		checks.append(xy)
		var ys: Array[float]=[]
		for p in checks:
			var h:=_ray(p)
			if h.is_empty() or str(h.collider.name)!="MacroFormationCollision":return
			var y:float=h.position.y
			ys.append(y)
			lo=minf(lo,y)
			hi=maxf(hi,y)
		if hi-lo>.045:return
		proposals.append({"site":site,"quad":quad,"checks":checks,"ys":ys,"lo":lo,"hi":hi})
	for q in proposals:_install(q)
	ready_for_review=installed.size()==SITES.size()

func _validate_plan() -> bool:
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not doc is Dictionary:return false
	for data:Dictionary in doc.get("items",[]):
		if data.id=="B27":
			var b:Array=data.bounds
			return b.size()==4 and Vector4(float(b[0]),float(b[1]),float(b[2]),float(b[3]))==Vector4(-52.,97.,-36.,109.)
	return false

func _ray(xy:Vector2) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(xy.x,5.,xy.y),Vector3(xy.x,-5.,xy.y),1))

func _mat(color:Color,metal:float,rough:float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=rough
	return m

func _box(body:StaticBody3D,label:String,center:Vector3,size:Vector3,material:Material,collide:bool) -> void:
	var draw:=MeshInstance3D.new()
	draw.name=label
	var cube:=BoxMesh.new()
	cube.size=size
	draw.mesh=cube
	draw.material_override=material
	draw.position=center
	body.add_child(draw)
	if collide:
		var coll:=CollisionShape3D.new()
		var solid:=BoxShape3D.new()
		solid.size=size
		coll.shape=solid
		coll.position=center
		body.add_child(coll)

func _install(q:Dictionary) -> void:
	var s:Array=q.site
	var xy:Vector2=s[1]
	var world_top:float=float(q.hi)+.105
	var half:float=s[3]
	var count:int=s[4]
	var pad:=StaticBody3D.new()
	pad.name=s[0]
	pad.position=Vector3(xy.x,world_top,xy.y)
	pad.collision_mask=0
	pad.set_meta("closed_b27_service_stock",true)
	add_child(pad)
	var concrete:=_mat(Color("#86857e"),.0,.87)
	var frames:=_mat(Color("#414d4a"),.43,.75)
	var bund:=_mat(Color("#715638"),.30,.83)
	var endcaps:=_mat(Color("#79765f"),.22,.70)
	var feet: PackedVector3Array=[]
	for i in 4:
		var n:Vector2=q.quad[i]-xy
		feet.append(Vector3(n.x,0.,n.y))
	for i in 4:
		var n:Vector2=q.quad[i]-xy
		feet.append(Vector3(n.x,float(q.ys[i])-world_top-.015,n.y))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,2,0,2,3,4,6,5,4,7,6,0,4,5,0,5,1,1,5,6,1,6,2,2,6,7,2,7,3,3,7,4,3,4,0]:
		st.add_vertex(feet[i])
	st.generate_normals()
	var surface:=MeshInstance3D.new()
	surface.name="LevelPlinthWithGroundCutToes"
	surface.mesh=st.commit()
	surface.material_override=concrete
	pad.add_child(surface)
	var footing:=CollisionShape3D.new()
	var hull:=ConvexPolygonShape3D.new()
	hull.points=feet
	footing.shape=hull
	pad.add_child(footing)
	var group:=Node3D.new()
	group.name="FlangedPremadeSpools"
	pad.add_child(group)
	var source:Node3D=SPOOLS.instantiate()
	var chosen:=source.get_node(NodePath(s[5])) as MeshInstance3D
	for i in count:
		var z:float=(float(i)-.5*float(count-1))*.265
		var part:=chosen.duplicate() as MeshInstance3D
		part.name="Spool_%02d" % (i+1)
		part.rotation.z=-PI*.5
		part.position=Vector3(0.,.46,z)
		group.add_child(part)
		var collider:=CollisionShape3D.new()
		var shaft:=CylinderShape3D.new()
		shaft.height=2.*half
		shaft.radius=.102
		collider.rotation.z=-PI*.5
		collider.position=part.position
		collider.shape=shaft
		pad.add_child(collider)
	source.free()
	# Low tray lips keep the reclaimed flanges visibly inside the stock footprint.
	var tray_half: Vector2=s[2]
	for side:float in [-1.,1.]:
		_box(pad,"BundLip",Vector3(0.,.111,side*(tray_half.y-.051)),Vector3(tray_half.x*2.-.08,.22,.055),bund,true)
	for dir:float in [-1.,1.]:
		_box(pad,"BundEnd",Vector3(dir*(tray_half.x-.051),.111,0.),Vector3(.055,.22,tray_half.y*2.-.079),bund,true)
		_box(pad,"StockCradle",Vector3(dir*(half*.55),.175,0.),Vector3(.106,.35,.53),frames,true)
		for i in count:
			var z:float=(float(i)-.5*float(count-1))*.265
			var cap:=MeshInstance3D.new()
			var disc:=CylinderMesh.new()
			disc.top_radius=.085
			disc.bottom_radius=.085
			disc.height=.028
			disc.radial_segments=16
			cap.name="BlindEndDisc"
			cap.mesh=disc
			cap.rotation.z=PI*.5
			cap.position=Vector3(dir*(half+.011),.46,z)
			cap.material_override=endcaps
			pad.add_child(cap)
	installed.append({"name":pad.name,"native_support_points":q.checks,"mesh_top_y":world_top,"low":q.lo,"high":q.hi,"pipe_count":count})
