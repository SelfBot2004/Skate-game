extends Node3D
## Optional construction-review entry. This does not own terrain, spawn a
## rider or register a game menu item.
@export var district: PackedScene
@export var enable_bend_station := false
@export var enable_h03_station := false
@export var enable_freight_stations := false
@export var enable_n02_station := false
@export var enable_weighbridge_station := false
@export var enable_weighbridge_detail_stations := false
@export var enable_p75_station := false
@export var east_road_surface_paths: Array[NodePath] = []
@export var e02_road_surface_paths: Array[NodePath] = []
@export var network_road_surface_paths: Array[NodePath] = []
@export var network_review_name := ""
@export var network_review_note := ""
@export var basin_road_surface_paths: Array[NodePath] = []
const STOPS := [
	{"name":"District","title":"Breakwater Docks","note":"Closed survey. Only the named construction sections are modelled; blank ground is not a route.","eye":Vector3(-204,490,528),"target":Vector3(-205,0,122),"size":590.0},
	{"name":"E01","title":"Customs road · E01","note":"Closed 30.4 m paving trial. The PC02 crossing is not open.","eye":Vector3(-106,44,3),"target":Vector3(-116,0.8,-35),"size":46.0},
	{"name":"K3-16","title":"West bowl walkway · K3-16","note":"49.5 m test strip. The bowl remains behind its guard; wider ride cases are not yet cleared.","eye":Vector3(-261,54,223),"target":Vector3(-230,0.8,191),"size":64.0},
	{"name":"H07","title":"Terrace step-up · H07","note":"Experimental landing and recovery. Observe from above; access stays held.","eye":Vector3(-187,24,232),"target":Vector3(-167,0.9,261.5),"size":29.0},
	{"name":"Y04","title":"Workshop yard · Y04","note":"The service apron meets the locked gate and stops short of the N04 road.","eye":Vector3(-65,46,182),"target":Vector3(-108,0.4,226),"size":68.0},
]
const BEND_STOP := {"name":"Bend QA","title":"North bend · K3-16","note":"Closed construction review. The guard holds the bowl branch, and the paving stops before N02 / PC12.","eye":Vector3(-248,39,207),"target":Vector3(-220,0.85,162),"size":26.0}
const H03_STOP := {"name":"H03 Bowl","title":"H03 · Bowl construction","note":"Closed geometry checks. The bowl stays behind its guards. Separate H03D remains unbuilt; no route opening.","eye":Vector3(-240,81,141),"target":Vector3(-194,-1.7,194),"size":78.0}
const FREIGHT_STOPS := [
	{"name":"LU02","title":"LU02 · Locked dispatch pad","note":"Fitted within the district terrain. The service gate remains locked; no freight access or vehicle connection.","eye":Vector3(-443,35,8),"target":Vector3(-458,4,-9),"size":18.0},
	{"name":"W6","title":"W6 · Held footway join","note":"Native footway and curb join. The adjacent road crossing has not been opened.","eye":Vector3(-128,29,-32),"target":Vector3(-127.4,.8,-42.4),"size":13.0},
]
var stations: Array = STOPS.duplicate()
var selected := 0
var produced_district: Node3D
var camera: Camera3D
var panel_title: Label
var panel_note: Label
var controls: Array[Button] = []

func _ready() -> void:
	if district == null or not district.can_instantiate():
		push_error("District review requires a closed scene.")
		return
	produced_district = district.instantiate() as Node3D
	if produced_district == null:
		push_error("District review requires a 3D scene.")
		return
	add_child(produced_district)
	if enable_bend_station:
		stations.append(BEND_STOP)
	if enable_h03_station:
		stations.append(H03_STOP)
	if enable_freight_stations:
		stations.append_array(FREIGHT_STOPS)
	if enable_n02_station:
		var stop := find_n02_stop()
		if not stop.is_empty():
			stations.append(stop)
	if enable_weighbridge_station and produced_district.has_node("R74Terrain/Y08WeighDeck"):
		stations.append({
			"name":"B10 / Y08",
			"title":"B10 / Y08 · Closed weigh-in",
			"note":"Office and weigh-in inspection only. No crossing, queue, driver access or through traffic is open.",
			"eye":Vector3(-131,47,194),
			"target":Vector3(-179,0.9,158),
			"size":36.0
		})
	if enable_weighbridge_detail_stations and produced_district.has_node("B10WindowFitout") and produced_district.has_node("Y08IsolationEquipment"):
		stations.append({
			"name":"B10 Close", "title":"B10 · Transaction window",
			"note":"Closed glazing, dispatch furnishings and the mono-pitch roof. View only.",
			"eye":Vector3(-179.0,3.35,163.75), "target":Vector3(-185.77,2.25,159.35), "size":8.0
		})
		stations.append({
			"name":"Y08 Detail", "title":"Y08 · Isolated equipment",
			"note":"Off-lane original isolation hardware and inactive deck finish. Yard remains closed.",
			"eye":Vector3(-161.85,11.5,167.0), "target":Vector3(-173.42,0.83,157.60), "size":22.0
		})
	if enable_p75_station and produced_district.has_node("R74Terrain/P75CourtPavement") and produced_district.has_node("P75ApproachHolds"):
		stations.append({
			"name":"P75 Roads", "title":"N02 · Two held approaches",
			"note":"36 m of paved road split around the unbuilt J05 / driveway area. Barriers remain closed.",
			"eye":Vector3(-40.0,61.0,211.0), "target":Vector3(-59.0,0.4,138.0), "size":63.0
		})
		stations.append({
			"name":"P75 Court", "title":"P75 · Held staff court",
			"note":"Four ordinary stops and the protected rear strip. No vehicle entrance or staff link is opened.",
			"eye":Vector3(-46.4,13.5,151.5), "target":Vector3(-56.7,0.6,133.1), "size":22.0
		})
	if not east_road_surface_paths.is_empty():
		var east := find_east_road_stop()
		if not east.is_empty():
			stations.append(east)
	if not e02_road_surface_paths.is_empty():
		var e02 := find_e02_road_stop()
		if not e02.is_empty():
			stations.append(e02)
	if not network_road_surface_paths.is_empty():
		var held_network := find_network_road_stop()
		if not held_network.is_empty():
			stations.append(held_network)
	if not basin_road_surface_paths.is_empty():
		var basin := find_basin_road_stop()
		if not basin.is_empty():
			stations.append(basin)
	camera = Camera3D.new()
	camera.name = "SurveyCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 1800
	add_child(camera)
	make_controls()
	select_stop(0)

func find_n02_stop() -> Dictionary:
	var road := produced_district.get_node_or_null("R74Terrain/N02Carriageway") as MeshInstance3D
	if road == null or road.mesh == null:
		return {}
	var box := road.global_transform * road.get_aabb()
	var center := box.get_center()
	var extent := maxf(box.size.x,box.size.z)
	return {
		"name":"N02",
		"title":"N02 · Road and footways",
		"note":"Surveyed construction review only. PC12 and through traffic remain closed.",
		"eye":center+Vector3(-extent*.31,extent*.91,extent*.44),
		"target":center,
		"size":maxf(30.0,extent*1.42)
	}

func find_east_road_stop() -> Dictionary:
	var box := AABB()
	var found := false
	for path in east_road_surface_paths:
		var mesh_node := produced_district.get_node_or_null(path) as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			return {}
		var world := mesh_node.global_transform * mesh_node.get_aabb()
		box = box.merge(world) if found else world
		found = true
	if not found:
		return {}
	var center := box.get_center()
	var extent := maxf(box.size.x,box.size.z)
	return {
		"name":"N02 East",
		"title":"N02 · East survey",
		"note":"Closed construction preview. Holds, gaps and undelivered links do not open traffic or rider access.",
		"eye":center+Vector3(-extent*.24,extent*.87,extent*.50),
		"target":center,
		"size":maxf(27.0,extent*.90)
	}

func find_e02_road_stop() -> Dictionary:
	var box := AABB()
	var found := false
	for path in e02_road_surface_paths:
		var mesh_node := produced_district.get_node_or_null(path) as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			return {}
		var world := mesh_node.global_transform * mesh_node.get_aabb()
		box = box.merge(world) if found else world
		found = true
	if not found:
		return {}
	var center := box.get_center()
	var extent := maxf(box.size.x,box.size.z)
	return {
		"name":"E02",
		"title":"E02 · Held quay road",
		"note":"Closed road and footways. Neither terminal or any crossing opens traffic, staff, or skater access.",
		"eye":center+Vector3(extent*.26,extent*.92,-extent*.52),
		"target":center,
		"size":maxf(27.0,extent*1.36)
	}

func find_network_road_stop() -> Dictionary:
	var box := AABB()
	var found := false
	for path in network_road_surface_paths:
		var mesh_node := produced_district.get_node_or_null(path) as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			return {}
		var world := mesh_node.global_transform * mesh_node.get_aabb()
		box = box.merge(world) if found else world
		found = true
	if not found:
		return {}
	var center := box.get_center()
	var extent := maxf(box.size.x,box.size.z)
	return {
		"name":network_review_name,
		"title":network_review_name + " · Closed road works",
		"note":network_review_note,
		"eye":center+Vector3(extent*.26,extent*.92,-extent*.52),
		"target":center,
		"size":maxf(27.0,maxf(box.size.x*.74,box.size.z*1.27))
	}

func find_basin_road_stop() -> Dictionary:
	var box := AABB()
	var found := false
	for path in basin_road_surface_paths:
		var mesh_node := produced_district.get_node_or_null(path) as MeshInstance3D
		if mesh_node == null or mesh_node.mesh == null:
			return {}
		var world := mesh_node.global_transform * mesh_node.get_aabb()
		box = box.merge(world) if found else world
		found = true
	if not found:
		return {}
	var center := box.get_center()
	var extent := maxf(box.size.x,box.size.z)
	return {
		"name":"N04",
		"title":"N04 · Basin service crescent",
		"note":"Closed construction review only. No connection to N03, yard entrances, crossings or traffic is open.",
		"eye":center+Vector3(-extent*.52,extent*.96,extent*.26),
		"target":center,
		"size":maxf(27.0,maxf(box.size.x*.90,box.size.z*1.10))
	}

func make_controls() -> void:
	var overlay := CanvasLayer.new()
	overlay.name = "DistrictReviewControls"
	add_child(overlay)
	var panel := PanelContainer.new()
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.027,0.046,0.054,0.95)
	background.border_color = Color(0.25,0.42,0.44,1)
	background.set_border_width_all(1)
	background.set_corner_radius_all(9)
	background.content_margin_left = 17
	background.content_margin_right = 17
	background.content_margin_bottom = 14
	background.content_margin_top = 12
	panel.add_theme_stylebox_override("panel",background)
	overlay.add_child(panel)
	panel.position = Vector2(18,18)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	panel.add_child(stack)
	var badge := Label.new()
	badge.text = "SKATELAB  /  CLOSED DISTRICT REVIEW"
	badge.add_theme_color_override("font_color",Color(0.49,0.84,0.8))
	badge.add_theme_font_size_override("font_size",13)
	stack.add_child(badge)
	panel_title = Label.new()
	panel_title.add_theme_font_size_override("font_size",22)
	stack.add_child(panel_title)
	panel_note = Label.new()
	panel_note.custom_minimum_size = Vector2(305,0)
	panel_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(panel_note)
	var tabs := HFlowContainer.new()
	stack.add_child(tabs)
	var mutually_exclusive := ButtonGroup.new()
	for i in stations.size():
		var button := Button.new()
		button.custom_minimum_size.y = 34
		button.text = stations[i].name
		button.toggle_mode = true
		button.button_group = mutually_exclusive
		button.pressed.connect(select_stop.bind(i))
		tabs.add_child(button)
		controls.append(button)

func select_stop(index: int) -> void:
	if not is_instance_valid(camera) or index < 0 or index >= stations.size():
		return
	selected = index
	var stop: Dictionary = stations[index]
	camera.position = stop.eye
	camera.size = stop.size
	camera.look_at(stop.target)
	camera.make_current()
	panel_title.text = stop.title
	panel_note.text = stop.note
	controls[index].set_pressed_no_signal(true)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_Q or event.keycode == KEY_E:
		select_stop(posmod(selected + (1 if event.keycode == KEY_E else -1),stations.size()))
		get_viewport().set_input_as_handled()
