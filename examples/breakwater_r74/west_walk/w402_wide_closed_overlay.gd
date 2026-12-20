extends "res://examples/breakwater_r74/west_walk/west_walk_terrain.gd"
## Optional test only. Never referred to by default-world or main scenes.
const REPLACE_MACRO: Array[int] = [19074,19075,19678,19679,19680,19681,19682]
const FIXTURE_SHA := "1a6ebb353d4545ebbbb23979bb1b691d48125eed9ca949c8e05e982bdb8ed472"
const CAGE_SHA := "7c3624fdede22b4f2790658c7d60864d9208006662bdcaba6dff7c5f8cf19a97"
const SOURCE_DECK := "res://docs/breakwater-docks/qa/w402-relocated-deck-source.json"
const HOLD_IDS: Array[String] = ["StemStop","OuterFence","InnerFence","NearReturn","FarReturn","MouthStop"]
var overlay_activated := false
var original_to_current := {}
var installed_guards := {}

func _wide_vec(p: Array) -> Vector3:
	return Vector3(p[0],p[1],p[2])

func _wide_rows(rows: Array, up: bool) -> PackedVector3Array:
	var all := PackedVector3Array()
	for row: Array in rows:
		if row.size()!=3:
			return PackedVector3Array()
		var a := _wide_vec(row[0])
		var b := _wide_vec(row[1])
		var c := _wide_vec(row[2])
		if (b-a).cross(c-a).length_squared()<=1.e-8:
			return PackedVector3Array()
		if up and (c-a).cross(b-a).y<=0.:
			all.append_array([a,c,b])
		else:
			all.append_array([a,b,c])
	return all

func _wide_mesh(points: PackedVector3Array, axes: PackedVector2Array, dual_uv: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in points.size():
		var p := points[i]
		if dual_uv:
			surface.set_uv(Vector2(p.x,p.z))
			surface.set_uv2(axes[i])
		surface.add_vertex(p)
	surface.generate_normals()
	return surface.commit()

func _wide_concave(points: PackedVector3Array, two_sided: bool) -> ConcavePolygonShape3D:
	var surface := ConcavePolygonShape3D.new()
	surface.set_faces(points)
	surface.backface_collision=two_sided
	return surface

func _wide_shoulders(deck: Dictionary) -> Dictionary:
	var stage := {}
	for k: String in ["SouthTie","SouthKerb"]:
		var label := "W402LowerFootway"+k
		var mesh := get_node(label) as MeshInstance3D
		var shape := mesh.get_node("Collision").get_child(0) as CollisionShape3D
		var part: Dictionary = walk_rows.W402LowerFootway.pieces[k]
		var a: PackedVector3Array = shape.shape.get_faces()
		var old_faces: PackedVector3Array = part.faces
		var old_axes: PackedVector2Array = part.coords
		if a!=old_faces:
			return {}
		var replacing := {}
		for ref: Dictionary in deck.triangles[k]:
			var id := int(ref.face_index)
			if id<0 or id*3+2>=a.size() or replacing.has(id):
				return {}
			for j: int in 3:
				if a[id*3+j]!=_wide_vec(ref.v[j].xyz):
					return {}
			replacing[id]=true
		if replacing.size()!=(30 if k=="SouthTie" else 90):
			return {}
		var points := PackedVector3Array()
		var axes := PackedVector2Array()
		for i: int in a.size():
			if not replacing.has(i/3):
				points.append(a[i])
				axes.append(old_axes[i])
		if points.size()!=a.size()-3*replacing.size():
			return {}
		stage[k]={"shape":shape,"mesh":mesh,"faces":points,"axes":axes}
	return stage

func _wide_guards(plan: Dictionary) -> Node3D:
	var root_node := Node3D.new()
	root_node.name="W402WideClosedCage"
	var axis := Vector2(plan.axis_origin[0],plan.axis_origin[1])
	var forward := Vector2(plan.forward[0],plan.forward[1]).normalized()
	var right := Vector2(-forward.y,forward.x)
	var tint := project_material(Color("#cd9c4f"))
	if plan.panels.size()!=6:
		root_node.free()
		return null
	for row: Dictionary in plan.panels:
		var id: String = row.id
		var s: Array=row.bounds
		if id not in HOLD_IDS or installed_guards.has(id) or s[1]<=s[0] or s[3]<=s[2] or row.top_y<=row.bottom_y:
			root_node.free()
			return null
		var m: Vector2 = axis+forward*((s[0]+s[1])*.5)+right*((s[2]+s[3])*.5)
		var panel := StaticBody3D.new()
		panel.name=id
		panel.collision_layer=1
		panel.collision_mask=0
		panel.transform=Transform3D(Basis(Vector3(right.x,0.,right.y),Vector3.UP,Vector3(-forward.x,0.,-forward.y)),Vector3(m.x,(row.top_y+row.bottom_y)*.5,m.y))
		var collision := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size=Vector3(s[3]-s[2],row.top_y-row.bottom_y,s[1]-s[0])
		collision.shape=box
		panel.add_child(collision)
		var view := MeshInstance3D.new()
		var visual := BoxMesh.new()
		visual.size=box.size
		view.mesh=visual
		view.material_override=tint
		panel.add_child(view)
		root_node.add_child(panel)
		var footprint: Array=[]
		for v: Vector2 in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
			var p:=panel.transform*Vector3(v.x*box.size.x*.5,0.,v.y*box.size.z*.5)
			footprint.append([p.x,p.z])
		installed_guards[id]={"node":panel,"scope":row.bounds,"footprint_xz":footprint}
	return root_node

func _ready() -> void:
	super._ready()
	if not generated:
		return
	var fixture_path := OS.get_environment("W402_WIDE_FIXTURE")
	var guard_path := OS.get_environment("W402_WIDE_CAGE_PLAN")
	if fixture_path.is_empty() or guard_path.is_empty():
		return
	if FileAccess.get_sha256(fixture_path)!=FIXTURE_SHA or FileAccess.get_sha256(guard_path)!=CAGE_SHA:
		return
	var f: Variant = JSON.parse_string(FileAccess.get_file_as_string(fixture_path))
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(guard_path))
	var deck: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOURCE_DECK))
	if not f is Dictionary or not plan is Dictionary or not deck is Dictionary:
		return
	var macro := get_node("MacroFormationCollision").get_child(0) as CollisionShape3D
	var drawing := get_node("MacroFormation") as MeshInstance3D
	var a: PackedVector3Array=macro.shape.get_faces()
	var archive: Dictionary={}
	for ref: Dictionary in f.native.baseline_macro_native_faces:
		archive[int(ref.native_face_index)]=ref.xyz
	for id: int in REPLACE_MACRO:
		if not archive.has(id) or id*3+2>=a.size():
			return
		for j: int in 3:
			if a[id*3+j]!=_wide_vec(archive[id][j]):
				return
	var shoulders := _wide_shoulders(deck)
	if shoulders.size()!=2:
		return
	var retain := _wide_rows(f.candidate.retained_terrain_xyz,true)
	var upper := _wide_rows(f.mouth.candidate_faces,true)
	var wall_rows: Array=[]
	for q: Dictionary in f.candidate.wall_xyz:
		wall_rows.append(q.xyz)
	var walls := _wide_rows(wall_rows,false)
	if retain.size()!=345 or upper.size()!=4848 or walls.size()!=576:
		return
	var out := PackedVector3Array()
	for i: int in range(0,a.size(),3):
		var id: int = i/3
		if id not in REPLACE_MACRO:
			original_to_current[id]=out.size()/3
			out.append_array([a[i],a[i+1],a[i+2]])
	out.append_array(retain)
	var cage := _wide_guards(plan)
	if cage==null:
		return
	# All proofs established before mutation. Activate closed cage before changing floors.
	add_child(cage)
	macro.shape=_wide_concave(out,false)
	drawing.mesh=_wide_mesh(out,PackedVector2Array(),false)
	for k: String in shoulders:
		var s: Dictionary=shoulders[k]
		s.shape.shape=_wide_concave(s.faces,false)
		s.mesh.mesh=_wide_mesh(s.faces,s.axes,true)
	for payload: Array in [["W402WideMouth",upper,false],["W402WideReturnKerbs",walls,true]]:
		var view := MeshInstance3D.new()
		view.name=payload[0]
		view.mesh=_wide_mesh(payload[1],PackedVector2Array(),false)
		var tint := project_material(Color("#999995"))
		tint.cull_mode=BaseMaterial3D.CULL_DISABLED if payload[2] else BaseMaterial3D.CULL_BACK
		view.material_override=tint
		var solid := StaticBody3D.new()
		solid.name="Collision"
		solid.collision_mask=0
		var s := CollisionShape3D.new()
		s.shape=_wide_concave(payload[1],payload[2])
		solid.add_child(s)
		view.add_child(solid)
		add_child(view)
	overlay_activated=true
