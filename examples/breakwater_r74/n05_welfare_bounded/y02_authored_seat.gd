extends Node
## QA-only authored seat for one inherited static prop, captured from two
## bit-identical source-only N06 map loads. Do not let an equivalent normal
## returned by another BVH traversal rotate this unrelated prop. The stock
## compare still sees the actual exact live collider. No gate override.
const BOX_PATH:="Pass2WesternFreight/Y02GoodsBox2"
const AUTHOR_SEAT:=Basis(
	Vector3(0.999999284744263,-0.00119999528396875,-0.000000479998846003582),
	Vector3(0.00119999528396875,0.999998986721039,0.000800000852905214),
	Vector3(-0.000000479998846003582,-0.000800000852905214,0.999999701976776))
const ORIGINAL_CENTER:=Vector3(-217.498443603516,2.14599895477295,100.001037597656)
const ORIGINAL_SHAPE_SHA:="391c2255a4cbd5252dc057ca6a1d287b07690796237d1bd6ccd64281d5ba45a3"

func _ready()->void:
	for _i:int in 6:await get_tree().physics_frame
	var host:=get_parent()
	var box:=host.get_node_or_null(BOX_PATH) as StaticBody3D
	if box==null:
		set_meta("seat_disposition","observed body missing")
		return
	var matches:=box.find_children("*","CollisionShape3D",false,false)
	if matches.size()!=1:
		set_meta("seat_disposition","unexpected number of direct mesh shapes")
		return
	var physical:=matches[0] as CollisionShape3D
	if not physical.shape is BoxShape3D or physical.global_position!=ORIGINAL_CENTER:
		set_meta("seat_disposition","shape type or its exact source center differs")
		return
	var size:Vector3=physical.shape.size
	var sha:=HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(var_to_bytes(size))
	if sha.finish().hex_encode()!=ORIGINAL_SHAPE_SHA:
		set_meta("seat_disposition","exact source dimension signature differs")
		return
	var pose:=Transform3D(AUTHOR_SEAT,box.global_position)
	# Validate all support locations on the same existing macro, using the
	# original dressing acceptance (≤25mm, same owner) before placement.
	var terrain:=host.get_node_or_null("R74Terrain/MacroFormationCollision") as StaticBody3D
	if terrain==null or not box.global_basis.y.is_equal_approx(AUTHOR_SEAT.y):
		set_meta("seat_disposition","substrate or orientation reference differs")
		return
	var world:=box.get_world_3d().direct_space_state
	for a:float in [-1.,0.,1.]:
		for b:float in [-1.,0.,1.]:
			var p:=pose*Vector3(a*size.x*.5,0.,b*size.z*.5)
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.05,p-Vector3.UP*.05,1,[box.get_rid()]))
			if hit.is_empty() or hit.collider!=terrain or absf(hit.position.y-p.y)>.025:
				set_meta("seat_disposition","live substrate does not meet original support envelope")
				return
	box.global_transform=pose
	var exact:=physical.global_transform==Transform3D(AUTHOR_SEAT,ORIGINAL_CENTER)
	set_meta("authored_y02_seat_applied",exact)
	set_meta("seat_disposition","exact seated pose" if exact else "unexpected floating transform drift after seating")
