extends Node3D
## Occupies the closed prototype only. Reuses the inherited west and northwest
## closure rather than placing duplicate colliders in the approach corridor.
const NORTH_END := Vector2(-208.5,165.65)
const NORTH_EAST := Vector2(-161.65,165.65)
const SOUTH_EAST := Vector2(-161.65,222.35)
const SOUTH_WEST := Vector2(-226.22,222.35)
const OLD_WEST_END := Vector2(-226.22,218.75)
const PANEL_HEIGHT := 1.41
const PANEL_DEPTH := .12
const STEEL := Color("#727c79")
const FRAME := Color("#495a57")
const AMBER := Color("#d4a952")

var installed := false
var panel_count := 0
var rendered_pieces := 0
var markers := 0
var floor_offsets: Array[Vector2] = []
var panels_mesh: Dictionary = {}
var mesh_anchor := Transform3D.IDENTITY

func _ready() -> void:
	var t := get_node_or_null("../R74Terrain")
	var guard := get_node_or_null("../BendClosure")
	if t == null or guard == null or not t.get("h03_generated") or not guard.generated:
		return
	if t.get("h03_bounds") != Rect2(-226.,166.,64.,56.):
		return
	var joins := [NORTH_END,NORTH_EAST,SOUTH_EAST,SOUTH_WEST,OLD_WEST_END]
	var pending: Array = []
	for edge in range(joins.size()-1):
		var a: Vector2 = joins[edge]
		var b: Vector2 = joins[edge+1]
		var count := ceili(a.distance_to(b)/2.55)
		for i in count:
			var left := a.lerp(b,float(i)/count)
			var right := a.lerp(b,float(i+1)/count)
			var y0: float = t.macro_y(left)
			var y1: float = t.macro_y(right)
			if not is_finite(y0) or not is_finite(y1) or absf(y0-y1)>.145:
				push_error("Closed H03 guard would be unsupported at %s" % left)
				return
			pending.append([edge,i,left,right,minf(y0,y1)-.095])
	for row in pending:
		_panel(row[0],row[1],row[2],row[3],row[4])
	var render := Node3D.new()
	render.name = "BatchedPerimeterSteel"
	add_child(render)
	for edge in 4:
		var st: Array = panels_mesh[edge]
		_attach(render,st[0],"Frame_%d"%edge,FRAME,.22)
		_attach(render,st[1],"Pickets_%d"%edge,STEEL,.46)
		_attach(render,st[2],"Reflectors_%d"%edge,AMBER,.1)
	panels_mesh.clear()
	installed = true

func _panel(edge: int,i: int,a: Vector2,b: Vector2,base: float) -> void:
	var body := StaticBody3D.new()
	body.name = "HeldPanel_%d_%02d" % [edge,i]
	body.collision_mask = 0
	body.add_to_group(&"h03_closed_perimeter_panel")
	var middle := a.lerp(b,.5)
	var line := b-a
	var length := line.length()
	body.position = Vector3(middle.x,base,middle.y)
	body.rotation.y = -atan2(line.y,line.x)
	add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(length+PANEL_DEPTH,PANEL_HEIGHT,PANEL_DEPTH)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = PANEL_HEIGHT*.5
	body.add_child(collision)
	mesh_anchor = body.transform
	if not panels_mesh.has(edge):
		var start := [SurfaceTool.new(),SurfaceTool.new(),SurfaceTool.new()]
		for batch: SurfaceTool in start:
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		panels_mesh[edge] = start
	var frame: SurfaceTool = panels_mesh[edge][0]
	var zinc: SurfaceTool = panels_mesh[edge][1]
	var reflect: SurfaceTool = panels_mesh[edge][2]
	_boxes(frame,Vector3(-length*.5,.69,0),Vector3(.085,1.36,.10))
	_boxes(frame,Vector3(-length*.5,.10,0),Vector3(.19,.065,.20))
	_boxes(zinc,Vector3(-length*.5,1.358,0),Vector3(.097,.033,.111))
	for y: float in [.24,.73,1.31]:
		_boxes(frame,Vector3(0,y,0),Vector3(length+.05,.052,.074))
	var pickets := maxi(1,ceili(length/.144))
	for k in pickets:
		var x := length*((float(k)+.5)/pickets-.5)
		_boxes(zinc,Vector3(x,.753,0),Vector3(.014,1.09,.020))
	if i%5==0 or edge==3:
		_boxes(reflect,Vector3(0,.73,.045),Vector3(.22,.088,.023))
		markers += 1
	if i==1 or (edge==2 and i==16):
		var notice := Label3D.new()
		notice.name = "ClosedNotice"
		notice.text = "H03  •  CLOSED"
		notice.outline_size = 2
		notice.font_size = 30
		notice.pixel_size = .0029
		notice.position = Vector3(0,1.12,.071)
		notice.double_sided = true
		notice.modulate = Color("#f6d59a")
		body.add_child(notice)
	panel_count += 1
	floor_offsets.append(middle)

func _boxes(st: SurfaceTool,centre: Vector3,size: Vector3) -> void:
	var cube := BoxMesh.new()
	cube.size = size
	st.append_from(cube,0,mesh_anchor*Transform3D(Basis.IDENTITY,centre))
	rendered_pieces += 1

func _attach(host: Node3D,st: SurfaceTool,label: String,colour: Color,metal: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.metallic = metal
	material.roughness = .75
	st.set_material(material)
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	host.add_child(mesh)
