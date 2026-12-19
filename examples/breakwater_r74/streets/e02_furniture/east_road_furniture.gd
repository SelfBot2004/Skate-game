extends "res://examples/breakwater_r74/n02_art/n02_held_furniture.gd"
## Unpowered roadside hardware; no through access, drainage simulation or edits to the tested road.
const COVER := preload("res://art/bd04/sketchfab/drain.glb")
const CHANNEL := preload("res://art/bd04/roadside/covered-drain-channel-lod2.glb")
const LAYOUT := [
	["E02_VergeLamp01",68.,-8.50,"lamp"],
	["E02_InspectionCover01",74.,-8.25,"cover"],
	["E02_VergeLamp02",97.,-8.50,"lamp"],
	["E02_ServiceChannel01",101.,-8.35,"channel"],
	["E02_InspectionCover02",116.,-8.25,"cover"],
	["E02_VergeLamp03",127.,-8.50,"lamp"],
	["E02_ServiceChannel02",134.,-8.35,"channel"],
]
var castings: Array[Dictionary] = []
var mount_status := "waiting"

func _fit_survey() -> void:
	var road := get_node_or_null(road_path)
	if road==null or not bool(road.get("e02_installed")) or not road.has_node("E02WstJoinCarriageway"):
		mount_status="wrong road variant"
		return
	for i in 4: await get_tree().physics_frame
	var pending:Array[Dictionary]=[]
	for row:Array in LAYOUT:
		var spec:=_spec(road,row)
		if spec.is_empty():
			mount_status="ground or setback rejected "+str(row[0])
			return
		pending.append(spec)
	for spec:Dictionary in pending:
		if spec.kind=="lamp":
			_install(spec)
		else:
			var model:Node3D=(COVER if spec.kind=="cover" else CHANNEL).instantiate()
			model.name=spec.id
			model.transform=Transform3D(spec.basis,to_local(spec.mount))
			add_child(model)
			castings.append(spec)
	installed=true
	mount_status="installed"

func _macro(at:Vector3) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(at.x,5.,at.z),Vector3(at.x,-3.,at.z),1)
	var h:=get_world_3d().direct_space_state.intersect_ray(q)
	return h if not h.is_empty() and h.collider.name=="MacroFormationCollision" and h.normal.y>.96 else {}

func _spec(road:Node3D,row:Array) -> Dictionary:
	var s:=float(row[1])
	var u:=float(row[2])
	var kind:=str(row[3])
	var middle: Vector3=road.e02_center_at(s)
	var n:Vector2=road.e02_right_at(s)
	var side:=Vector3(n.x,0,n.y)
	var along:=Vector3(n.y,0,-n.x)
	var point:=middle+side*u
	var basis:=Basis(along,Vector3.UP,along.cross(Vector3.UP))
	var reserve:=absf(u)-float(road.n02_cut_half_m)-(1.58 if kind=="lamp" else .23)
	var hit:=_macro(point)
	if reserve<.40 or hit.is_empty():return {}
	var pos:Vector3=hit.position
	var h:=7.85 if s<110. else 8.05
	if kind!="lamp":
		var pad:=.29 if kind=="cover" else 1.
		var up:Vector3=hit.normal
		var span:=along.slide(up).normalized()
		basis=Basis(span,up,span.cross(up).normalized())
		for x:float in [-pad,0.,pad]:
			for z:float in [-.22,0.,.22]:
				var p:=pos+basis.x*x+basis.z*z
				var foot:=_macro(p)
				if foot.is_empty() or absf(foot.position.y-p.y)>.007:return {}
		pos+=up*(.003 if kind=="cover" else .001)
	else:
		pos-=Vector3.UP*.008
	return {"id":row[0],"station_m":s,"offset_m":u,"mount":pos,"aim":side,
			"height_m":h,"kind":kind,"basis":basis,"road_reserve_margin_m":reserve}
