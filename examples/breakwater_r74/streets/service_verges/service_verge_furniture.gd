extends Node3D
## Isolated prop group. Installs only after each member can sit on native verge ground.
const LAMP := preload("res://art/bd04/roadside/service_verges/street-lamp-01.glb")
const BIN := preload("res://art/bd04/roadside/service_verges/metal-trash-can.glb")
const COVER := preload("res://art/bd04/sketchfab/drain.glb")
const CHANNEL := preload("res://art/bd04/roadside/covered-drain-channel-lod2.glb")
const E06 := [
	["E06_ApproachLamp",14.,6.80,"lamp","A285"],
	["E06_WestLitterBin",17.5,6.82,"bin","A141"],
	["E06_InspectionCover",21.5,-6.84,"cover","A015"],
	["E06_ServiceLitterBin",27.5,6.85,"bin","A141"],
	["E06_RetreatLamp",31.,6.83,"lamp","A285"],
	["E06_VergeChannel",32.5,-7.25,"channel","A013"],
]
const E03 := [
	["E03_LowerVergeLamp",148.,7.70,"lamp","A285"],
	["E03_WestVergeBin",151.5,7.72,"bin","A141"],
	["E03_VergeChannel",156.,7.68,"channel","A013"],
	["E03_EastVergeBin",164.5,7.74,"bin","A141"],
	["E03_UpperVergeLamp",168.,7.70,"lamp","A285"],
	["E03_InspectionCover",172.,7.72,"cover","A015"],
]
@export_enum("E03","E06") var route:String="E06"
var installation: Array[Dictionary] = []
var status := "waiting"

func _ready()->void:
	fit.call_deferred()

func fit()->void:
	var road:=get_parent().get_node_or_null("R74Terrain")
	var prefix:="e03_central" if route=="E03" else "r401_central"
	var carriageway:="E03CentralCarriageway" if route=="E03" else "E06WorkshopCarriageway"
	if road==null or not road.has_node(carriageway) or not bool(road.get(prefix+"_installed")):
		status="wrong native fixture";return
	for i in 4:await get_tree().physics_frame
	var pending:Array[Dictionary]=[]
	for row:Array in (E03 if route=="E03" else E06):
		var s:=float(row[1])
		var u:=float(row[2])
		var n:Vector2=road.call(prefix+"_right_at",s)
		var middle:Vector3=road.call(prefix+"_center_at",s)
		var outboard:=Vector3(n.x,0,n.y)
		var along:=Vector3(n.y,0,-n.x)
		var mid:=middle+outboard*u
		var part:=_site(mid,along,str(row[3]),s,u)
		if part.is_empty():
			status="mount rejected: "+str(row[0]);return
		part.id=row[0]
		part.key=row[4]
		pending.append(part)
	for spec:Dictionary in pending:
		_install(spec)
	status="installed"

func _ground(point:Vector3)->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(Vector3(point.x,5.,point.z),Vector3(point.x,-3.,point.z),1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	return hit if not hit.is_empty() and hit.collider.name=="MacroFormationCollision" and hit.normal.y>.96 else {}

func _site(mid:Vector3,along:Vector3,kind:String,s:float,u:float)->Dictionary:
	var ground:=_ground(mid)
	if ground.is_empty():return {}
	var hard:=kind in ["lamp","bin"]
	var up:Vector3=Vector3.UP if hard else ground.normal
	var x:=along.slide(up).normalized()
	var z:=x.cross(up).normalized()
	var basis:=Basis(x,up,z)
	var span:=Vector2(1.,.22) if kind=="channel" else Vector2(.29,.22) if kind=="cover" else Vector2(.31,.29) if kind=="bin" else Vector2(.18,.18)
	var at:Vector3=ground.position
	var minimum:=at.y
	for a:float in [-span.x,0.,span.x]:
		for b:float in [-span.y,0.,span.y]:
			var p:=at+x*a+z*b
			var test:=_ground(p)
			if test.is_empty() or absf(test.position.y-p.y)>(.020 if hard else .008):return {}
			minimum=minf(minimum,test.position.y)
	if hard:at.y=minimum-.003
	else:at+=up*(.001 if kind=="channel" else .003)
	return {"kind":kind,"station":s,"offset":u,"mount":at,"basis":basis,"solid":hard}

func _install(spec:Dictionary)->void:
	var source:PackedScene={"lamp":LAMP,"bin":BIN,"cover":COVER,"channel":CHANNEL}[spec.kind]
	var holder:=StaticBody3D.new() if spec.solid else Node3D.new()
	holder.name=spec.id
	holder.transform=Transform3D(spec.basis,to_local(spec.mount))
	add_child(holder)
	var model:=source.instantiate() as Node3D
	model.name="LicensedModel"
	holder.add_child(model)
	if holder is StaticBody3D:
		holder.collision_mask=0
		var h:=3.87 if spec.kind=="lamp" else .92
		var radius:=.13 if spec.kind=="lamp" else .28
		var collision:=CollisionShape3D.new()
		collision.name="SimpleBody"
		var shape:=CylinderShape3D.new()
		shape.radius=radius
		shape.height=h
		collision.position.y=h*.5
		collision.shape=shape
		holder.add_child(collision)
	installation.append(spec)
