extends Node3D
const SEAT := preload("res://art/bd04/premade_shared/modular-street-seat-lod.glb")
const BIN := preload("res://art/bd04/roadside/service_verges/metal-trash-can.glb")
# B02 visitor waiting sits on the east side edge rather than on the main
# door axis. B09 is separate staff decompression space west of the annex.
const ITEMS := [
	["B02VisitorWaitingSeat","B02","seat",Vector2(-203.25,-72.9),.06],
	["B02VisitorWaitingBin","B02","bin",Vector2(-200.92,-73.49),-.14],
	["B09StaffLookoutSeat","B09","seat",Vector2(34.65,112.95),-1.51],
	["B09StaffLookoutBin","B09","bin",Vector2(35.12,115.38),.22],
]
var installation: Array[Dictionary]=[]
var status := "waiting"

func _ready()->void:
	fit.call_deferred()

func floor_at(p:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,4.,p.z),Vector3(p.x,-2.,p.z),1)
	var h:=get_world_3d().direct_space_state.intersect_ray(q)
	return h if not h.is_empty() and h.collider.name=="MacroFormationCollision" and h.normal.y>.975 else {}

func fit()->void:
	if get_node_or_null("../R74Terrain")==null or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		status="wrong parent or nonidentity transform"
		return
	for n in 6: await get_tree().physics_frame
	var pending:Array[Dictionary]=[]
	for r:Array in ITEMS:
		var model:Node3D=(SEAT if r[2]=="seat" else BIN).instantiate()
		var b:=model_bounds(model)
		model.free()
		if not b.has_volume():
			status="empty asset " + str(r[0])
			return
		var basis:=Basis(Vector3.UP,r[4])
		var xy:Vector2=r[3]
		var origin:=Vector3(xy.x,0,xy.y)
		# Prefer shape-aware toe mounts. The bench feet span the model width;
		# 9 native support samples also screen hidden scenery or terrain seams.
		var lo:=INF
		var hi:=-INF
		for x:float in [b.position.x,b.get_center().x,b.end.x]:
			for z:float in [b.position.z,b.get_center().z,b.end.z]:
				var h:=floor_at(origin+basis*Vector3(x,0,z))
				if h.is_empty():
					status="native floor declined " + str(r[0])
					return
				lo=minf(lo,h.position.y)
				hi=maxf(hi,h.position.y)
		if hi-lo>.062:
			status="support grade exceeded " + str(r[0]) + " " + str(hi-lo)
			return
		pending.append({"name":r[0],"host":r[1],"type":r[2],"mount":Transform3D(basis,Vector3(origin.x,hi+.015-b.position.y,origin.z)),"bounds":b,"terrain_lo":lo,"terrain_hi":hi})
	for p:Dictionary in pending: place(p)
	status="installed"

func place(p:Dictionary)->void:
	var h:=StaticBody3D.new()
	h.name=p.name
	h.collision_mask=0
	add_child(h)
	h.global_transform=p.mount
	var m:Node3D=(SEAT if p.type=="seat" else BIN).instantiate()
	m.name="Pack07Model"
	h.add_child(m)
	var b:AABB=p.bounds
	var fixture:=Vector3(b.get_center().x,b.position.y,b.get_center().z)
	# One purpose-built foundation per prop keeps floor adjustment below
	# model feet and away from the visible seat/back or bin silhouette.
	var slab_size:=Vector3(b.size.x+.13,p.terrain_hi-p.terrain_lo+.035,b.size.z+.14)
	var slab_at:=fixture-Vector3(0,slab_size.y*.5,0)
	box(h,"RecessedAnchorPad",slab_at,slab_size,true)
	if p.type=="seat":
		box(h,"SeatAndBackAvoidance",b.get_center(),b.size,false)
	else:
		var c:=CollisionShape3D.new()
		c.name="BinShell"
		var s:=CylinderShape3D.new()
		s.radius=maxf(b.size.x,b.size.z)*.5
		s.height=b.size.y
		c.shape=s
		c.position=b.get_center()
		h.add_child(c)
	var reserve:=b.merge(AABB(slab_at-slab_size*.5,slab_size))
	p["body"]=h
	p["reserve"]=h.global_transform*reserve
	installation.append(p)

func box(h:StaticBody3D,part:String,center:Vector3,size:Vector3,display:bool)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	var c:=CollisionShape3D.new()
	c.name=part
	c.position=center
	c.shape=shape
	h.add_child(c)
	if display:
		var v:=MeshInstance3D.new()
		v.name="BrushedConcreteAnchor"
		var mesh:=BoxMesh.new()
		mesh.size=size
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("#6e7271")
		mat.roughness=.92
		mesh.material=mat
		v.mesh=mesh
		v.position=center
		h.add_child(v)

static func model_bounds(r:Node3D)->AABB:
	var result:=AABB()
	for m:MeshInstance3D in r.find_children("*","MeshInstance3D",true,false):
		var offset:=Transform3D.IDENTITY
		var n:Node3D=m
		while n!=r:
			offset=n.transform*offset
			n=n.get_parent()
		var b:=offset*m.get_aabb()
		result=result.merge(b) if result.has_volume() else b
	return result
