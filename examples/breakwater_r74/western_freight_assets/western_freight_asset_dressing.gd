extends Node3D
## Survey-bound side parking; no floor fabrication and no operational approval.
const Layout := preload("res://examples/breakwater_r74/western_freight_assets/PLACEMENT.json")
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const ALLOWED := ["MacroFormationCollision"]
var installed := false
var reason := ""
var witness := {}

func _ready() -> void:
	install.call_deferred()

func rect(v:Array) -> Rect2:
	return Rect2(v[0],v[1],v[2]-v[0],v[3]-v[1])

func floor_at(at:Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*6.,at-Vector3.UP*4.,1))

func install() -> void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain := get_node_or_null("../R74Terrain")
	if terrain == null or terrain.get("generated")!=true:
		reason="missing native terrain owner"
		return
	# Let terrain register collision before testing candidate support.
	for i in range(3):
		await get_tree().physics_frame
	var cfg:Dictionary = Layout.data
	var data:Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not data is Dictionary:
		reason="missing plan"
		return
	var areas:Dictionary={}
	for item:Dictionary in data["items"]:
		if item.id in cfg.required_yards.keys() and item.bounds==cfg.required_yards[item.id]:
			areas[item.id]=rect(item.bounds)
	if areas.size()!=cfg.required_yards.size():
		reason="yard witness changed"
		return
	var placements:Array[Dictionary]=[]
	for row:Dictionary in cfg.placements:
		var origin:=Vector3(row.xz[0],0.,row.xz[1])
		var spec:Dictionary=cfg.types[row.type]
		var model := load(spec.asset) as PackedScene
		if model==null or int(row.count)<1 or int(row.count)>4:
			reason="invalid source/quantity "+row.id
			return
		var yaw:=deg_to_rad(float(row.yaw_deg))
		var size:=Vector3(spec.size_xyz[0],float(spec.size_xyz[1])*float(row.count),spec.size_xyz[2])
		var local:=Basis(Vector3.UP,yaw)
		var limits:=Rect2(Vector2(origin.x,origin.z),Vector2.ZERO)
		for a: float in [-1.,1.]:
			for b: float in [-1.,1.]:
				var v:=origin+local*Vector3(a*size.x*.5,0.,b*size.z*.5)
				limits=limits.expand(Vector2(v.x,v.z))
		if not (areas[row.host] as Rect2).grow(-.35).encloses(limits):
			reason="yard inset violated: "+row.id
			return
		for kept:Array in cfg.kept_unoccupied[row.host]:
			if limits.grow(.25).intersects(rect(kept)):
				reason="protected apron lane: "+row.id
				return
		for old:Dictionary in placements:
			if limits.grow(.30).intersects(old.bounds):
				reason="asset spacing: "+row.id
				return
		var g:=floor_at(origin)
		if g.is_empty() or str(g.collider.name) not in ALLOWED or g.normal.y<.99:
			reason="expected own macro floor support: "+row.id
			return
		var rest:=Transform3D(Basis(Quaternion(Vector3.UP,g.normal))*local,g.position)
		var support:=0.
		for a:float in [-1.,0.,1.]:
			for b:float in [-1.,0.,1.]:
				var point:=rest*Vector3(a*size.x*.5,0.,b*size.z*.5)
				var h:=floor_at(point)
				if h.is_empty() or h.collider!=g.collider:
					reason="new placement touches different collision owner: "+row.id
					return
				support=maxf(support,absf(h.position.y-point.y))
		if support>.025:
			reason="terrain does not support all dress-up corners: "+row.id
			return
		placements.append({"row":row,"size":size,"step":spec.size_xyz[1],
			"register":spec.register,"model":model,"transform":rest,"bounds":limits,"support_m":support})
	for p:Dictionary in placements:
		var body:=StaticBody3D.new()
		body.name=p.row.id
		body.collision_mask=0
		body.set_meta("yard",p.row.host)
		body.set_meta("asset_register",p.register)
		body.set_meta("operation",p.row.purpose)
		add_child(body)
		body.global_transform=p.transform
		var shape:=BoxShape3D.new()
		shape.size=p.size
		var collision:=CollisionShape3D.new()
		collision.shape=shape
		collision.position.y=shape.size.y*.5
		body.add_child(collision)
		for i in int(p.row.count):
			var asset:=p.model.instantiate() as Node3D
			asset.position.y=float(i)*float(p.step)
			body.add_child(asset)
		witness[p.row.id]={"floor_error_mm":p.support_m*1000.,"footprint":p.bounds,
			"source_model_instances":int(p.row.count)}
	installed=true
