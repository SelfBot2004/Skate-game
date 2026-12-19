extends Node3D
## Unpowered A287 fittings on priority service faces. All plate samples must
## hit the named existing jamb at its surveyed face, not a ledge or trigger.
const Fixture := preload("res://art/bd04/premade_shared/security-light-lod.glb")
const POSITIONS := [
	["B17", "south", -7.50, 3.80],
	["B17", "south", 7.50, 3.80],
	["B18", "south", -4.50, 3.25],
	["B18", "south", 4.50, 3.25],
	["B19", "east", -6.00, 3.70],
	["B19", "east", 6.00, 3.70],
	["B20", "north", -4.50, 3.30],
	["B20", "north", 4.50, 3.30],
]
const OUTWARD_M := .026
const HOUSING_MIN_Y := -.35934
var fixtures: Array[Dictionary]=[]
var ready_for_review := false
var status := "not fitted"

func _ready()->void:
	fit.call_deferred()

func fit()->void:
	var architecture:=get_node_or_null("../R71Architecture")
	if architecture==null or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		status="wrong host or transform";return
	for tick in 4:await get_tree().physics_frame
	var accepted:Array[Dictionary]=[]
	for row:Array in POSITIONS:
		var face:=architecture.get_node_or_null(str(row[0])+"/"+str(row[1])) as Node3D
		var id:=str(row[0])+("_Port" if float(row[2])<0. else "_Starboard")
		var region:=_support(face,row)
		if region.is_empty():
			status="unqualified wall/grade at "+id;return
		region.id=id
		accepted.append(region)
	for region:Dictionary in accepted:
		var holder:=StaticBody3D.new()
		holder.name=region.id
		holder.collision_mask=0
		holder.transform=Transform3D(region.basis,to_local(region.mount))
		add_child(holder)
		var model:=Fixture.instantiate() as Node3D
		model.name="Pack06SecurityLight"
		holder.add_child(model)
		# Only the close body of the high fixture is solid. No light,
		# cable, sensor, or interaction is enabled.
		var hitbox:=CollisionShape3D.new()
		hitbox.name="HousingCollision"
		var housing:=BoxShape3D.new()
		housing.size=Vector3(.28,.185,.26)
		hitbox.position=Vector3(0.,-.251,.211)
		hitbox.shape=housing
		holder.add_child(hitbox)
		fixtures.append(region)
	ready_for_review=true
	status="fitted"

func _ray(a:Vector3,b:Vector3)->Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func _support(face:Node3D,row:Array)->Dictionary:
	if face==null:return {}
	var meta:Dictionary=face.get_parent().get_meta("source_record",{})
	if meta.get("id","")!=row[0] or meta.get("face","")!=row[1] or not meta.has("roof"):
		return {}
	if float(row[3])+.18>=float(meta.roof.eaves_height_m):
		return {}
	var basis:=face.global_transform.basis
	var outside:=basis.z
	var point:=face.to_global(Vector3(float(row[2]),float(row[3]),0))
	var same_owner:Node=null
	var plate_error:=0.
	for u:float in [-.075,0.,.075]:
		for v:float in [-.07,0.,.07]:
			var on_wall:=point+basis.x*u+basis.y*v
			var hit:=_ray(on_wall+outside*.56,on_wall-outside*.08)
			if hit.is_empty() or hit.collider.get_parent()!=face or str(hit.collider.name) not in ["LeftJamb","RightJamb"]:
				return {}
			if same_owner!=null and same_owner!=hit.collider:return {}
			same_owner=hit.collider
			if hit.normal.dot(outside)<.999:return {}
			plate_error=maxf(plate_error,absf((hit.position-on_wall).dot(outside)))
	if plate_error>.002:return {}
	var under:=point+outside*.44
	var ground:=_ray(under,Vector3(under.x,-3.,under.z))
	if ground.is_empty() or not ground.collider is StaticBody3D:
		return {}
	var clearance:float=point.y+HOUSING_MIN_Y-float(ground.position.y)
	if clearance<2.60:return {}
	return {"host":row[0],"face":row[1],"register_key":"A287","basis":basis,
			"mount":point+outside*OUTWARD_M,"wall":point,"support_name":str(same_owner.name),
			"plate_error":plate_error,"clearance":clearance,"ground_body":str(ground.collider.name)}
