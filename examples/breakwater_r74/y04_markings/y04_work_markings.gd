extends Node3D
## Four internal stock zones. No traffic control, access or collision changes.
## Each paint fragment is cut directly from the local concrete collision faces.
const Y_OFFSET := 0.0028
const BAYS := [
	["RETURN", "empty_cage_return", -124.4, 248.6, 3.44, 3.44],
	["METAL", "metal_drop_bin", -119.75, 248.4, 4.50, 3.52],
	["STOCK", "recoverable_stock", -114.0, 248.5, 4.63, 3.31],
	["SUPPLY", "yard_supply_locker", -103.5, 248.2, 3.79, 2.98],
]
# A deliberately small, authored maintenance stencil alphabet.
const FONT := {
	"A":[14,17,17,31,17,17,17], "C":[14,17,16,16,16,17,14], "E":[31,16,16,30,16,16,31],
	"K":[17,18,20,24,20,18,17], "L":[16,16,16,16,16,16,31], "M":[17,27,21,21,17,17,17],
	"N":[17,25,21,19,17,17,17], "O":[14,17,17,17,17,17,14], "P":[30,17,17,30,16,16,16],
	"R":[30,17,17,30,20,18,17], "S":[15,16,16,14,1,1,30], "T":[31,4,4,4,4,4,4],
	"U":[17,17,17,17,17,17,14], "Y":[17,17,10,4,4,4,4],
}
var installed := false
var rectangles: Array[Rect2] = []
var paint_areas := PackedFloat32Array()
var floor_faces := PackedVector3Array()

func _ready() -> void:
	var terrain := get_node_or_null("../R74Terrain")
	var dressing := get_node_or_null("../WorkshopDressing")
	if terrain == null or dressing == null or not dressing.installed:
		return
	var apron := terrain.get_node_or_null("WorkshopApronSurface") as StaticBody3D
	if apron == null or apron.get_child_count()!=1:
		return
	var shape := (apron.get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D
	if shape == null:
		return
	for v: Vector3 in shape.get_faces():
		floor_faces.append(to_local(apron.to_global(v)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(preload("res://examples/breakwater_r74/y04_markings/y04_work_paint.tres"))
	for bay: Array in BAYS:
		var x: float = bay[2]
		var z: float = bay[3]
		var width: float = bay[4]
		var depth: float = bay[5]
		var bounds := Rect2(x-width*.5,z-depth*.5,width,depth)
		var support := dressing.get_node_or_null(bay[1]) as StaticBody3D
		if support == null or not bounds.encloses(support.get_meta("survey_rect_xz")):
			return
		var prefix := rectangles.size()
		_brackets(st,bounds,Color("#c5a55b"))
		_word(st,bay[0],Vector2(x,bounds.position.y+.37),Color("#d0bf8f"))
		for index in range(prefix,rectangles.size()):
			var rect := rectangles[index]
			if rect.position.y < 243.5 or rect.end.y > 252.5 or rect.position.x < -133.78 or rect.end.x > -89.35:
				return
			if rect.intersects(support.get_meta("survey_rect_xz")):
				return
			if absf(paint_areas[index]-rect.get_area())>0.000025:
				return
	st.generate_normals()
	var finish := MeshInstance3D.new()
	finish.name = "WeatheredStockAndReturnPaint"
	finish.mesh = st.commit()
	if finish.mesh == null:
		finish.free()
		return
	finish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(finish)
	installed = true

func _brackets(st: SurfaceTool,bounds: Rect2,colour: Color) -> void:
	# Short corner marks rather than a continuous trip-like border.
	var w := .070
	var arm := .37
	for sx: int in [-1,1]:
		for sz: int in [-1,1]:
			var x := bounds.position.x if sx<0 else bounds.end.x
			var z := bounds.position.y if sz<0 else bounds.end.y
			var c := Vector2(x,z)
			var dx := Vector2(-sx,0)
			var dz := Vector2(0,-sz)
			_strip(st,c,c+dx*arm+dz*w,colour)
			_strip(st,c+dz*w,c+dx*w+dz*arm,colour)

func _word(st: SurfaceTool,word: String,centre: Vector2,colour: Color) -> void:
	var step := .071
	var w := (word.length()*6-1)*step
	var start := centre-Vector2(w*.5,7.*step*.5)
	for i in word.length():
		var code: Array = FONT[word[i]]
		for r in 7:
			var col := 0
			while col<5:
				if (int(code[r]) & (1<<(4-col))) == 0:
					col += 1
					continue
				var begin := col
				while col<5 and (int(code[r]) & (1<<(4-col))) != 0:
					col += 1
				var corner := start+Vector2((i*6+begin)*step,r*step)
				# Read from the active aisle north of these southern bays.
				var far := corner+Vector2((col-begin)*step-.009,step-.007)
				_strip(st,2.*centre-corner,2.*centre-far,colour)

func _strip(st: SurfaceTool,a: Vector2,b: Vector2,colour: Color) -> void:
	var rectangle := Rect2(a.min(b), (b-a).abs())
	rectangles.append(rectangle)
	var area := 0.0
	for i in range(0,floor_faces.size(),3):
		var poly: Array[Vector3] = [floor_faces[i],floor_faces[i+1],floor_faces[i+2]]
		var min_x := minf(poly[0].x,minf(poly[1].x,poly[2].x))
		var max_x := maxf(poly[0].x,maxf(poly[1].x,poly[2].x))
		var min_z := minf(poly[0].z,minf(poly[1].z,poly[2].z))
		var max_z := maxf(poly[0].z,maxf(poly[1].z,poly[2].z))
		if max_x<=rectangle.position.x or max_z<=rectangle.position.y or min_x>=rectangle.end.x or min_z>=rectangle.end.y:
			continue
		poly = _clip(poly,0,rectangle.position.x,1.)
		poly = _clip(poly,0,rectangle.end.x,-1.)
		poly = _clip(poly,2,rectangle.position.y,1.)
		poly = _clip(poly,2,rectangle.end.y,-1.)
		for j in range(1,poly.size()-1):
			var measure := absf((poly[j+1]-poly[0]).cross(poly[j]-poly[0]).y)*.5
			if measure<0.00000001:
				continue
			area += measure
			for p: Vector3 in [poly[0],poly[j],poly[j+1]]:
				st.set_color(colour)
				st.add_vertex(p+Vector3.UP*Y_OFFSET)
	paint_areas.append(area)

func _clip(poly: Array[Vector3],axis: int,h: float,side: float) -> Array[Vector3]:
	var result: Array[Vector3]=[]
	if poly.is_empty():
		return result
	var previous: Vector3 = poly.back()
	for v: Vector3 in poly:
		var a: float = (previous[axis]-h)*side
		var b: float = (v[axis]-h)*side
		if (a<0.)!=(b<0.):
			result.append(previous.lerp(v,a/(a-b)))
		if b>=0.:
			result.append(v)
		previous=v
	return result
