extends RefCounted
## Inset, visually dressed faces only. Never edits preview shapes, roof, or access markers.
const BRICK_ATLAS := preload("res://art/bd04/harbour_brick_diffuse.jpg")
const TILE_M := Vector2(1.56,1.56)
var panels: SurfaceTool
var brick: SurfaceTool
var glazing: SurfaceTool
var used: Dictionary

func apply(building: Node3D, id: String) -> void:
	var style := {
		"brick": Color("#e1c58d") if id == "B03" else Color("#ac664f"),
		"mortar_base": Color("#8b8173") if id == "B03" else Color("#6b625b"),
		"metal": Color("#838174") if id == "B03" else Color("#6a7d62"),
		"trim": Color("#333e3b") if id == "B03" else Color("#343c34"),
		"glass": Color("#8caaac") if id == "B03" else Color("#879899"),
	}
	for face: String in ["north","south","east","west"]:
		var wall: Node3D = building.get_node(face)
		used = {}
		panels = SurfaceTool.new()
		brick = SurfaceTool.new()
		glazing = SurfaceTool.new()
		for batch: SurfaceTool in [panels,brick,glazing]:
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		for child: Node in wall.get_children():
			if child is StaticBody3D:
				_finish_volume(child, id, face, style)
		var result := MeshInstance3D.new()
		result.name = "FinishedFacade"
		var mesh := ArrayMesh.new()
		for batch: SurfaceTool in [panels,brick,glazing]:
			if used.has(batch):
				batch.generate_normals()
				batch.set_material(_material(batch))
				batch.commit(mesh)
		result.mesh = mesh
		wall.add_child(result)

func _finish_volume(body: StaticBody3D, id: String, face: String, s: Dictionary) -> void:
	var base := body.get_child(1) as MeshInstance3D
	var box := base.mesh as BoxMesh
	var a := body.position - box.size / 2.0
	var b := body.position + box.size / 2.0
	var name := String(body.name)
	if name.begins_with("Reveal") or name == "Soffit":
		var trim := StandardMaterial3D.new()
		trim.albedo_color = s.trim.lightened(.12)
		base.material_override = trim
		return
	if name == "ClosedPreviewDoor":
		_door(a,b,id,s)
		base.visible = false
		return
	# Preserve original edge volumes for oblique views; the finish overlays only the front.
	var substrate := StandardMaterial3D.new()
	substrate.albedo_color = s.trim
	base.material_override = substrate
	# Pull the base visual inward, away from its coincident raised material layer.
	base.position.z -= .044
	var vtop: float = b.y
	# A continuous corner/eave flashing faces the original facade plane.
	# Applied only at actual wall corners, never at door jamb limits.
	var wall: Node3D = body.get_parent()
	var bounds: Array = wall.get_parent().get_meta("source_record").bounds
	var span: float = bounds[2]-bounds[0] if wall.name in [&"north",&"south"] else bounds[3]-bounds[1]
	var flange: Color = s.trim.lightened(.18)
	if is_equal_approx(a.x,-span*.5):
		_quad(panels,a.x,a.x+.12,a.y,vtop,0.0,flange)
	if is_equal_approx(b.x,span*.5):
		_quad(panels,b.x-.12,b.x,a.y,vtop,0.0,flange)
	# Close the exposed top of the inset facing/eaves at oblique corners.
	# Return from the unchanged wall datum (z=0) back into the substrate.
	_return_cap(a.x,b.x,vtop-.010,-.10,0.0,s.trim.lightened(.15))
	var plinth := .84 if id == "B25" else .26
	_quad(panels,a.x,b.x,a.y,minf(b.y,plinth if id == "B03" else .14),-.026,s.mortar_base)
	var masonry_from := maxf(a.y,plinth if id == "B03" else .14)
	var masonry_to := vtop-.17 if id == "B03" else minf(vtop,plinth)
	if masonry_to > masonry_from:
		_quad(brick,a.x,b.x,masonry_from,masonry_to,-.027,s.brick)
	if id == "B25" and vtop > plinth+.18:
		_corrugated(a.x,b.x,maxf(a.y,plinth),vtop-.13,s.metal)
	_quad(panels,a.x,b.x,vtop-.14,vtop-.009,-.009,s.trim)
	if id == "B25" and a.y < plinth:
		_quad(panels,a.x,b.x,plinth-.03,plinth+.024,-.009,s.trim.lightened(.14))
	# Windows are shallow framed cladding details, not openings or implied public entry.
	var long_face := face in ["north","south"] if id == "B03" else face in ["east","west"]
	var pitch := 5.86 if id == "B03" else 5.91
	if long_face and name != "Header" and vtop >= 3.50:
		var half_window := 1.13 if id == "B03" else .97
		var origin := -20.5 if id == "B03" else -32.5
		for i in range(7 if id == "B03" else 11):
			var x := origin+(float(i)+.5)*pitch
			if x-half_window-.20 <= a.x or x+half_window+.20 >= b.x:
				continue
			var y := 1.41 if id == "B03" else 2.83
			var height := 1.12 if id == "B03" else .49
			_frame(x-half_window,x+half_window,y,y+height,s.trim,s.glass.darkened(float(i%4)*.027))
			_quad(panels,x-half_window-.075,x+half_window+.075,y-.055,y-.005,-.002,s.trim.lightened(.29))

func _return_cap(l: float,r: float,y: float,back: float,front: float,c: Color) -> void:
	used[panels] = true
	var points := [Vector3(l,y,front),Vector3(l,y,back),Vector3(r,y,back),Vector3(r,y,front)]
	for i: int in [0,1,2,0,2,3]:
		panels.set_color(c)
		panels.set_uv(Vector2.ZERO)
		panels.add_vertex(points[i])

func _corrugated(l: float,r: float,bt: float,tp: float,metal: Color) -> void:
	var repeat := .208
	var x := l
	while x < r - .00001:
		var edge := minf(x + repeat,r)
		var t := metal.darkened(.023*float(posmod(int(floor((x+60)/2.496))*7,5)))
		var p := minf(x+.027,edge)
		var q := minf(x+.055,edge)
		var s := minf(x+.079,edge)
		_quad(panels,x,p,bt,tp,-.036,t.darkened(.12),-.012)
		_quad(panels,p,q,bt,tp,-.012,t.lightened(.09))
		_quad(panels,q,s,bt,tp,-.012,t,-.036)
		_quad(panels,s,edge,bt,tp,-.036,t)
		x=edge

func _frame(l: float,r: float,bt: float,tp: float,frame: Color,glass: Color) -> void:
	var m := (l+r)*.5
	_quad(panels,l,r,bt,tp,-.007,frame)
	_quad(glazing,l+.061,m-.025,bt+.056,tp-.056,-.004,glass)
	_quad(glazing,m+.025,r-.061,bt+.056,tp-.056,-.004,glass.darkened(.039))

func _door(a: Vector3,b: Vector3,id: String,s: Dictionary) -> void:
	var l := a.x
	var r := b.x
	var tp := b.y
	var z := b.z
	var leaf := Color("#577274") if id == "B03" else Color("#455b51")
	_quad(panels,l,r,.004,tp,z+.001,s.trim)
	_quad(panels,l+.067,r-.067,.046,tp-.061,z+.004,leaf)
	_quad(panels,l+.078,r-.078,.079,.23,z+.009,Color("#8e9290"))
	if id == "B03":
		_quad(panels,l+.26,r-.26,1.32,2.04,z+.009,s.trim)
		_quad(glazing,l+.304,r-.304,1.365,1.996,z+.012,s.glass)
	else:
		for i in range(6):
			var y := .30+float(i)*.043
			_quad(panels,l+.24,r-.24,y,y+.018,z+.014,s.trim)
	_quad(panels,r-.31,r-.149,.938,1.103,z+.015,Color("#a6aca5"))
	_quad(panels,r-.357,r-.199,1.039,1.065,z+.021,s.trim)
	_quad(panels,r-.240,r-.222,.979,1.001,z+.022,Color("#232b2a"))

func _quad(batch: SurfaceTool,l: float,r: float,bt: float,tp: float,z: float,c: Color,zr: float=NAN) -> void:
	if r-l < .00001 or tp-bt < .00001:
		return
	if is_nan(zr):
		zr = z
	used[batch] = true
	var points := [Vector3(l,bt,z),Vector3(l,tp,z),Vector3(r,tp,zr),Vector3(r,bt,zr)]
	for i: int in [0,1,2,0,2,3]:
		var v: Vector3 = points[i]
		batch.set_color(c)
		batch.set_uv(Vector2(v.x/TILE_M.x,-v.y/TILE_M.y))
		batch.add_vertex(v)

func _material(batch: SurfaceTool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = .69
	if batch == brick:
		mat.albedo_texture = BRICK_ATLAS
		mat.roughness = .91
	elif batch == glazing:
		mat.roughness = .41
		mat.metallic = .14
	else:
		mat.metallic = .13
	return mat
