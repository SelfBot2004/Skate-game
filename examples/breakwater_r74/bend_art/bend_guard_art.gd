extends Node3D
## Optional bend-only trim. Mount to externally verified guard collision envelopes;
## supports existing box blocker panels without expanding, enabling or replacing them.
const TERMINAL_GROUP := "k316_bend_terminal_guard"
const BOWL_GROUP := "k316_bend_bowl_guard"
const FRAME := Color("#324748")
const YELLOW := Color("#be9050")
const IVORY := Color("#e7dbbb")
const BOLT := Color("#687272")
const TEAL := Color("#376264")
const BLACK := Color("#342f2b")
@export var terrain_path := NodePath("../R74Terrain")
@export var target_root_path := NodePath("..")
var finish_cache: Dictionary = {}
var installed := false
var mount_count := 0
var terminal_count := 0
var return_count := 0

func _ready() -> void:
	install.call_deferred()

func install() -> void:
	if installed:
		return
	var site := get_node_or_null(target_root_path)
	var terrain := get_node_or_null(terrain_path)
	if site == null or terrain == null or not terrain.has_method("bend_center_at"):
		return
	var terminal := _collect(site, TERMINAL_GROUP, terrain)
	var returns := _collect(site, BOWL_GROUP, terrain)
	if terminal.is_empty() or returns.is_empty():
		return
	# Leave several plain spans: not every yard screen is a signpost.
	for i in terminal.size():
		_mount(terminal[i], false, true, i)
	for i in returns.size():
		_mount(returns[i], i == 0, false, i)
	installed = true

func _collect(site: Node, group: String, terrain: Node) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for body in get_tree().get_nodes_in_group(group):
		if not body is StaticBody3D or not site.is_ancestor_of(body) or body.collision_layer == 0:
			continue
		for s in body.get_children():
			if not s is CollisionShape3D or s.disabled or not s.shape is BoxShape3D:
				continue
			var box := s.shape as BoxShape3D
			var size := box.size
			if size.y < .75 or maxf(size.x,size.z)<.50 or minf(size.x,size.z)<.055:
				continue
			var g: Transform3D = s.global_transform
			if size.x < size.z:
				g = g.rotated_local(Vector3.UP, PI*.5)
				size = Vector3(size.z, size.y, size.x)
			# Pick the physically usable side from the closest curve sample,
			# never world-axis assumptions about bend/guard orientation.
			var nearest := Vector3.ZERO
			var best := INF
			for i in range(1,48):
				var p: Vector3 = terrain.bend_center_at(float(terrain.bend_length_m)*i/48.0)
				var dd := Vector2(g.origin.x-p.x,g.origin.z-p.z).length_squared()
				if dd < best:
					best = dd
					nearest = p
			if g.basis.z.dot(nearest-g.origin) < 0.0:
				g = g.rotated_local(Vector3.UP, PI)
			result.append({"t":g,"size":size,"body":body,"shape":s})
	return result

func _mount(data: Dictionary, full: bool, terminal: bool, sequence: int) -> void:
	var group := Node3D.new()
	group.name = "%sMount%d" % ["Terminal" if terminal else "BowlReturn", sequence+1]
	add_child(group)
	group.global_transform = data.t
	group.set_meta("physical_guard_path", get_path_to(data.body))
	group.set_meta("physical_shape_path", get_path_to(data.shape))
	var size: Vector3 = data.size
	var face := size.z*.5
	var lift := minf(.28,size.y*.19)
	if full:
		var wide := minf(size.x*.81,1.42)
		var high := minf(.44,size.y*.43)
		# Reflective message plate, rolled edge, and six small fastener heads.
		_panel(group,"BrushedFrame",Vector3(0,lift,face-.016),Vector3(wide,high,.021),FRAME,.43)
		_panel(group,"PortGreenEnamel",Vector3(0,lift,face-.007),Vector3(wide-.039,high-.036,.008),TEAL,.14)
		_panel(group,"TopReflectiveStripe",Vector3(0,lift+high*.37,face-.0045),Vector3(wide-.051,.037,.005),YELLOW,.13)
		for i in 2:
			for j in 3:
				var x := (float(i)*2.-1.)*wide*.462
				var y := lift+float(j-1)*high*.30
				_panel(group,"PanelRivet_%d_%d"%[i,j],Vector3(x,y,face-.004),Vector3(.014,.014,.005),BOLT,.64)
		var label := Label3D.new()
		label.name = "ClosureNotice"
		label.text = "ROUTE END
STOP HERE" if terminal else "H03 BOWL
KEEP OUT"
		label.font_size = 48
		label.pixel_size = minf(wide*.00255, high*.0041)
		label.outline_size = 0
		label.modulate = IVORY
		label.position = Vector3(0,lift-.021,face-.0007)
		label.double_sided = false
		group.add_child(label)
	# Original enamel and reflective marker plates. No movable props on route.
	for i in 2:
		var x := (float(i)*2.-1.)*minf(.93,size.x*.34)
		var y := -minf(.19,size.y*.18)
		_panel(group,"EdgeReflectorHousing%d"%i,Vector3(x,y,face-.012),Vector3(.17,.089,.016),BLACK,.16)
		_panel(group,"EdgeReflectorFace%d"%i,Vector3(x,y,face-.004),Vector3(.144,.062,.006),YELLOW,.26)
	mount_count += 1
	if terminal: terminal_count += 1
	else: return_count += 1

func _panel(parent: Node3D, label: String, p: Vector3, size: Vector3, tint: Color, metallic: float) -> void:
	var n := MeshInstance3D.new()
	n.name = label
	var m := BoxMesh.new()
	m.size = size
	if not finish_cache.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.metallic = metallic
		material.roughness = .51
		finish_cache[tint] = material
	m.material = finish_cache[tint]
	n.mesh = m
	n.position = p
	parent.add_child(n)
