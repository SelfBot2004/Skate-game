extends Node3D
## Existing B07/B08 jambs only. Visual labels and wall-mounted lights
## are not route, collision, alarm or access changes.
const FLOOD := preload("res://art/bd04/premade_shared/pack06-wall-flood-light.glb")
const LAMP_DEPTH_LIMIT := 0.45
const ROWS := [
	["B07WestWallFlood","B07","north","LeftJamb",-6.2,3.35,""],
	["B07EastWallFlood","B07","north","RightJamb",6.8,3.35,""],
	["B07MaintenancePlate","B07","north","LeftJamb",-3.15,2.02,"B07  MAINTENANCE\nSTAFF ACCESS ONLY"],
	["B08StoresPlate","B08","south","RightJamb",3.40,1.53,"B08  ENGINEERING STORES\nSTAFF ACCESS ONLY"],
]
var witnesses:Array[Dictionary]=[]
var status := "unfitted"

func _ready() -> void:
	_fit.call_deferred()

func _fit() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	for i in 4:
		await get_tree().physics_frame
	var facade:=get_node_or_null("../R71Architecture")
	if facade==null:
		return
	var proposals:Array[Dictionary]=[]
	for r:Array in ROWS:
		var wall:=facade.get_node_or_null(NodePath(r[1]+"/"+r[2])) as Node3D
		if wall==null:
			return
		var host:Dictionary=wall.get_parent().get_meta("source_record",{})
		if host.get("id")!=r[1] or host.get("face")!=r[2]:
			return
		var door:=wall.get_node_or_null("ClosedPreviewDoor") as StaticBody3D
		var access:=wall.get_node_or_null("ACC-"+r[1]) as Marker3D
		var owner:=wall.get_node_or_null(NodePath(r[3])) as StaticBody3D
		if door==null or access==null or owner==null:
			return
		var outward:=wall.global_basis.z.normalized()
		var center:=wall.to_global(Vector3(access.position.x,1.15,0.))
		if ray(center+outward,center-outward).get("collider")!=door:
			status="door witness changed"
			return
		var is_lamp:bool=r[6].is_empty()
		var model:AABB
		if is_lamp:
			var probe:=FLOOD.instantiate() as Node3D
			model=asset_bounds(probe)
			probe.free()
			if not model.has_volume() or model.size.z+.018>LAMP_DEPTH_LIMIT:
				status="unsafe model bounds"
				return
		var width:=model.size.x if is_lamp else 1.75
		var height:=model.size.y if is_lamp else .34
		if absf(r[4]-access.position.x)-width*.5<1.9 or r[5]+height>float(host.roof.eaves_height_m)-.10:
			status="clearance failed"
			return
		var max_error:=0.
		for dx:float in [-.47,0.,.47]:
			for dy:float in [.08,.5,.92]:
				var p:=wall.to_global(Vector3(r[4]+dx*width,r[5]+dy*height,0.))
				var h:=ray(p+outward*.38,p-outward*.05)
				if h.get("collider")!=owner or h.get("normal",Vector3.ZERO).dot(outward)<.99999:
					status="wrong wall owner"
					return
				max_error=maxf(max_error,h.position.distance_to(p))
		if max_error>.002:
			status="wall surface drift"
			return
		proposals.append({"row":r,"wall":wall,"bounds":model,"width":width,"height":height,
			"depth":model.size.z+.018 if is_lamp else .024,"error":max_error,"lamp":is_lamp})
	for p:Dictionary in proposals:
		_install(p)
	status="four visual fixtures fitted; original doors closed"

func _install(p:Dictionary) -> void:
	var r:Array=p.row
	var w:Node3D=p.wall
	var b:=Node3D.new()
	b.name=r[0]
	add_child(b)
	b.global_transform=w.global_transform*Transform3D(Basis.IDENTITY,Vector3(r[4],r[5],0.))
	if p.lamp:
		var m:=FLOOD.instantiate() as Node3D
		m.name="ApprovedPack06WallFlood"
		b.add_child(m)
		var bb:AABB=p.bounds
		m.position=Vector3(-bb.get_center().x,-bb.position.y,.018-bb.position.z)
	else:
		var plate:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=Vector3(p.width,p.height,.016)
		var finish:=StandardMaterial3D.new()
		finish.albedo_color=Color("#20373f")
		finish.roughness=.78
		box.material=finish
		plate.mesh=box
		plate.position=Vector3(0.,p.height*.5,.009)
		b.add_child(plate)
		var label:=Label3D.new()
		label.name="BuildingIDAndStaffOnly"
		label.text=r[6]
		label.font_size=48
		label.pixel_size=.00165
		label.outline_size=0
		label.modulate=Color("#f5edcf")
		label.position=Vector3(0.,p.height*.51,.024)
		b.add_child(label)
	witnesses.append({"id":r[0],"host":r[1],"face":r[2],"support_rays":9,"mount_error_mm":p.error*1000.,
		"max_presentation_depth_m":p.depth,"base_above_threshold_m":r[5],"door_retained":true,
		"label":r[6],"source_scene":FLOOD.resource_path if p.lamp else "native_id_plate"})

func ray(a:Vector3,b:Vector3)->Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

static func asset_bounds(root:Node3D)->AABB:
	var out:=AABB()
	for m:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var tr:=Transform3D.IDENTITY
		var n:Node3D=m
		while n!=root:
			tr=n.transform*tr
			n=n.get_parent()
		var current:=tr*m.get_aabb()
		out=out.merge(current) if out.has_volume() else current
	return out
