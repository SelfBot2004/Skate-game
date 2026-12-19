extends Node3D
## Only mounts in the held native Y08 fixture. Lamp models are kept dark.
const SiteMast := preload("res://art/bd04/freight/weigh/traffic-light.glb")
const Walls := preload("res://examples/breakwater_r74/weigh_art/B10Masonry.tres")
const MAST_XZ := Vector2(-160.30,162.20)
const RESERVE := Rect2(-181.,156.93,23.,3.34)
const SAFE_PAD := Rect2(-161.35,161.12,2.30,2.2)
var installed := false
var wall_count := 0
var disabled_lamps := 0

func _ready() -> void:
	_fit.call_deferred()

func _fit() -> void:
	var site := get_parent()
	var terrain := site.get_node_or_null("R74Terrain")
	var office := site.get_node_or_null("R71Architecture/B10")
	var hold := site.get_node_or_null("Y08ClosedYardHolds")
	if hold == null or not hold.get("ready_held") or hold.get("installed").size()!=4: return
	if terrain == null or office == null or not terrain.has_method("weigh_ground_y") or not terrain.get("weighbridge_installed"): return
	if not Vector3(-193.5,.874,157.).is_equal_approx(office.global_position): return
	var art := SiteMast.instantiate() as Node3D
	art.rotation.y = PI*.5
	var box := _bounds(art)
	# Compute exact rotated bounds in root local space, not nominal provider dims.
	box = Transform3D(art.basis,Vector3.ZERO)*box
	var footprint := Rect2(MAST_XZ+Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
	if not SAFE_PAD.encloses(footprint.grow(.02)) or footprint.grow(.02).intersects(RESERVE):
		art.free(); return
	var h:float = terrain.weigh_ground_y(MAST_XZ.x,MAST_XZ.y)
	if not is_finite(h):
		art.free(); return
	var lamp_specs: Dictionary = {"lamp_red":Color("#4b3937"),"lamp_amber":Color("#4b412d"),"lamp_green":Color("#354541")}
	for lamp: MeshInstance3D in art.find_children("lamp_*","MeshInstance3D",true,false):
		if lamp_specs.has(str(lamp.name)):
			var lens := StandardMaterial3D.new()
			lens.albedo_color=lamp_specs[str(lamp.name)]
			lens.roughness=.86
			lens.emission_enabled=false
			lamp.material_override=lens
			disabled_lamps += 1
	if disabled_lamps != 3:
		art.free(); return
	var body:=StaticBody3D.new()
	body.name="Y08IsolatedProcessMast"
	body.set_meta("yard_art_bounds", footprint)
	body.collision_mask=0
	add_child(body)
	body.global_position=Vector3(MAST_XZ.x,h-box.position.y-.003,MAST_XZ.y)
	body.add_child(art)
	var solid:=CollisionShape3D.new()
	var safe:=BoxShape3D.new()
	safe.size=box.size + Vector3(.023,.023,.023)
	solid.shape=safe
	solid.position=box.get_center()
	body.add_child(solid)
	var label:=Label3D.new()
	label.text="UNIT ISOLATED"; label.font_size=30; label.pixel_size=.0024
	label.double_sided=false; label.outline_size=2
	label.position=Vector3(box.end.x+.009,1.164,0)
	label.rotation.y=PI*.5
	label.modulate=Color("#d4c898")
	body.add_child(label)
	for wall: Node3D in office.get_children():
		if str(wall.name) not in ["north","south","east","west"]: continue
		for b:Node in wall.get_children():
			if str(b.name)=="ClosedPreviewDoor": continue
			for mesh:MeshInstance3D in b.find_children("*","MeshInstance3D",true,false):
				mesh.material_override=Walls
				wall_count+=1
	installed = true

static func _bounds(asset:Node3D)->AABB:
	var merged:=AABB()
	var first:=true
	for node:MeshInstance3D in asset.find_children("*","MeshInstance3D",true,false):
		var transform:=Transform3D.IDENTITY
		var cur:=node as Node3D
		while cur!=asset:
			transform=cur.transform*transform
			cur=cur.get_parent()
		var box:=transform*node.get_aabb()
		merged=box if first else merged.merge(box)
		first=false
	return merged
