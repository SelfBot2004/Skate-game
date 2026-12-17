extends RefCounted
## Reusable static original kit. Unit = meter. Guides are sight-off points, not grind targets.
const SHALE := Color("637575")
const RUST := Color("785544")
const CEMENT := Color("8a9183")
const TEAL := Color("63a8a0")
const CREAM := Color("d5cfb0")

static func build(parent: Node3D, stations: Array[Transform3D], accents: Array[Color]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in stations.size():
		var tr := stations[i]
		var tint := accents[i % accents.size()] if not accents.is_empty() else TEAL
		# Same kit can be rotated to face any course. Opaque faces only, no decals.
		_box(st,tr,Vector3(0,.19,.10),Vector3(1.75,.38,.84),CEMENT)
		_box(st,tr,Vector3(-.56,.87,.13),Vector3(.21,1.02,.23),SHALE)
		_box(st,tr,Vector3(.56,.87,.13),Vector3(.21,1.02,.23),SHALE)
		_box(st,tr,Vector3(0,1.42,.15),Vector3(1.47,.15,.28),SHALE)
		_box(st,tr,Vector3(0,1.16,.17),Vector3(.53,1.59,.32),RUST,false)
		_box(st,tr,Vector3(0,2.03,.08),Vector3(.64,.13,.46),SHALE)
		_gauge(st,tr,tint)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = .89
	var n := MeshInstance3D.new()
	n.name = "SpillwayGaugeKit"
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func _gauge(st: SurfaceTool,tr: Transform3D,tint: Color) -> void:
	# Each stripe IS the post face, not a stripe over a box face. No overlapping
	# coplanars and no micrometer decal offsets at distant camera angles.
	var x0 := -.265
	var z := .33
	var heights := [.365,.50,.56,.70,.74,.88,.92,1.06,1.10,1.24,1.28,1.42,1.46,1.56,1.955]
	for j in range(heights.size()-1):
		var y0: float = heights[j]
		var y1: float = heights[j+1]
		var c := RUST if j==0 or j==heights.size()-2 else (tint if j%2==0 else CREAM)
		_quad(st,tr,Vector3(x0,y0,z),Vector3(-x0,y0,z),Vector3(-x0,y1,z),Vector3(x0,y1,z),Vector3.BACK,c)
	# Clearly visible tri-color top cap; read at speed without tiny writing.
	_box(st,tr,Vector3(0,1.71,.36),Vector3(.52,.19,.115),tint)

static func _box(st: SurfaceTool,tr: Transform3D,center: Vector3,size: Vector3,tint: Color, front := true) -> void:
	var h := size*.5
	var p := [
		center+Vector3(-h.x,-h.y,-h.z),center+Vector3(h.x,-h.y,-h.z),
		center+Vector3(h.x,h.y,-h.z),center+Vector3(-h.x,h.y,-h.z),
		center+Vector3(-h.x,-h.y,h.z),center+Vector3(h.x,-h.y,h.z),
		center+Vector3(h.x,h.y,h.z),center+Vector3(-h.x,h.y,h.z)]
	_quad(st,tr,p[0],p[3],p[2],p[1],Vector3.FORWARD,tint)
	if front:
		_quad(st,tr,p[4],p[5],p[6],p[7],Vector3.BACK,tint)
	_quad(st,tr,p[0],p[4],p[7],p[3],Vector3.LEFT,tint)
	_quad(st,tr,p[5],p[1],p[2],p[6],Vector3.RIGHT,tint)
	_quad(st,tr,p[3],p[7],p[6],p[2],Vector3.UP,tint)
	_quad(st,tr,p[0],p[1],p[5],p[4],Vector3.DOWN,tint)

static func _quad(st: SurfaceTool,tr: Transform3D,a: Vector3,b: Vector3,c: Vector3,d: Vector3,normal: Vector3,tint: Color) -> void:
	for p: Vector3 in [a,c,b,a,d,c]:
		st.set_color(tint)
		st.set_normal(tr.basis*normal)
		st.add_vertex(tr*p)
