extends Node3D
## B24 south wall above an already-closed service entrance. No live lights,
## collision, gameplay access or cable network added by this visual-only set.
const CONDENSER = preload("res://art/bd04/premade_shared/exterior-aircon-unit-lod.glb")
const FLOOD = preload("res://art/bd04/premade_shared/pack06-wall-flood-light.glb")
const SECURITY = preload("res://art/bd04/premade_shared/security-light-lod.glb")
# World x, clearance target height above the B24 threshold, and support jamb.
const ROWS := [
	["ServiceCondenser", CONDENSER, 4.8, 3.20, "LeftJamb"],
	["WestShutterLuminaire", FLOOD, 7.5, 4.20, "LeftJamb"],
	["EastShutterLuminaire", FLOOD, 20.5, 4.20, "RightJamb"],
	["ServiceCornerSecurity", SECURITY, 23.0, 3.90, "RightJamb"],
]
const MIN_CLEARANCE := 3.0
const MIN_ACCESS_SIDE := 3.0
const FIXTURE_DEPTH_MAX := 0.60
const PLATE_THICKNESS := 0.052
var installed := false
var witnesses: Array[Dictionary] = []
var status := "Not fitted"

func _ready() -> void:
	_fit.call_deferred()

func _fit() -> void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var wall := get_node_or_null("../R71Architecture/B24/south") as Node3D
	var terrain := get_node_or_null("../R74Terrain")
	var basin := get_node_or_null("../N04BasinHolds")
	if wall == null or terrain == null or basin == null:
		return
	var host: Dictionary = wall.get_parent().get_meta("source_record", {})
	if host.get("id") != "B24" or host.get("bounds") != [1.,37.,27.,68.] or host.get("door") != [14.,68.] or not is_equal_approx(wall.global_position.z,68.):
		return
	for tick in 4:
		await get_tree().physics_frame
	if basin.get("closed_ready") != true or terrain.get("n04_installed") != true:
		return
	var state := get_world_3d().direct_space_state
	var door_origin := Vector3(14.,wall.global_position.y+1.2,68.)
	var access := _ray(state,door_origin+Vector3.BACK,door_origin+Vector3.FORWARD)
	if access.get("collider") != wall.get_node_or_null("ClosedPreviewDoor"):
		status = "Original access not closed"
		return
	var proposals: Array[Dictionary] = []
	for row: Array in ROWS:
		var asset: Node3D = row[1].instantiate()
		var bounds := _bounds(asset)
		asset.free()
		if not bounds.has_volume() or bounds.size.z+PLATE_THICKNESS > FIXTURE_DEPTH_MAX:
			status = "Invalid asset bounds: " + row[0]
			return
		var x: float = row[2]
		var offset: float = row[3]
		var half_width := bounds.size.x*0.5
		if x-half_width<1.5 or x+half_width>26.5 or absf(x-14.)-half_width<MIN_ACCESS_SIDE:
			status = "Outside facade clearance: " + row[0]
			return
		if offset+bounds.size.y > float(host.roof.eaves_height_m)-.23:
			status = "Below eaves constraint failed: " + row[0]
			return
		var mount := Vector3(x,wall.global_position.y+offset,68.)
		var plate := Vector3(minf(bounds.size.x*.77,.65),minf(bounds.size.y*.76,.40),PLATE_THICKNESS)
		var support_error := 0.0
		var clearance := INF
		for i: int in [-1,0,1]:
			for j: int in [-1,0,1]:
				var point := mount+Vector3(float(i)*plate.x*.46,bounds.size.y*.5+float(j)*plate.y*.46,0.)
				var hit := _ray(state,point+Vector3.BACK*.46,point+Vector3.FORWARD*.06)
				if hit.get("collider") != wall.get_node_or_null(row[4]) or hit.get("normal", Vector3.ZERO).dot(Vector3.BACK) < .999:
					status = "Missing native contact at " + row[0]
					return
				support_error = maxf(support_error,absf(hit.position.z-68.))
				var floor_probe := mount+Vector3(float(i)*half_width,0.,.026+float(j+1)*bounds.size.z*.5)
				var floor_hit := _ray(state,floor_probe,Vector3(floor_probe.x,-7.,floor_probe.z))
				if floor_hit.is_empty():
					status = "Missing grade support below " + row[0]
					return
				clearance = minf(clearance,floor_probe.y-floor_hit.position.y)
		if support_error > .002 or clearance < MIN_CLEARANCE:
			status = "Wall or headroom limit failed at " + row[0]
			return
		proposals.append({"row":row,"mount":mount,"bounds":bounds,"plate":plate,"headroom_m":clearance,"surface_error_m":support_error})
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("#374344")
	finish.metallic = .36
	finish.roughness = .77
	for spec: Dictionary in proposals:
		var row: Array = spec.row
		var bounds: AABB = spec.bounds
		var holder := Node3D.new()
		holder.name = row[0]
		add_child(holder)
		holder.global_position = spec.mount
		var asset: Node3D = row[1].instantiate()
		asset.name = "ReviewedModel"
		asset.position = Vector3(-bounds.get_center().x,-bounds.position.y,PLATE_THICKNESS-.012-bounds.position.z)
		holder.add_child(asset)
		var plate := BoxMesh.new()
		plate.size = spec.plate
		plate.material = finish
		var backing := MeshInstance3D.new()
		backing.name = "PowderCoatedBacking"
		backing.position = Vector3(0.,bounds.size.y*.5,PLATE_THICKNESS*.34)
		backing.mesh = plate
		holder.add_child(backing)
		witnesses.append({"id":row[0],"world_mount":str(spec.mount),"min_headroom_m":spec.headroom_m,
			"support_error_m":spec.surface_error_m,"support_rays":9,"grade_rays":9})
	installed = witnesses.size()==ROWS.size()
	status = "Visuals fitted; holds unchanged"

static func _ray(state: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

static func _bounds(root: Node3D) -> AABB:
	var result := AABB()
	for mesh: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var n: Node3D = mesh
		var transform_to_root := Transform3D.IDENTITY
		while n != root:
			transform_to_root = n.transform * transform_to_root
			n = n.get_parent()
		var bounds := transform_to_root * mesh.get_aabb()
		result = result.merge(bounds) if result.has_volume() else bounds
	return result
