extends SceneTree

# Source-extracted kernels below avoid importing/mounting dependent art.
class Terrain:
	extends RefCounted
	var grid:Dictionary
	var faces:=PackedVector3Array()
	var sampler_failed:=false

	func _clip_line(poly:Array,a:Vector3,b:Vector3,sign0:float) -> Array:
		var out: Array = []
		if poly.is_empty(): return out
		var edge := Vector2(b.x-a.x,b.z-a.z)
		var last: Vector3 = poly[-1]
		var d0 := sign0*edge.cross(Vector2(last.x-a.x,last.z-a.z))
		for next: Vector3 in poly:
			var d1 := sign0*edge.cross(Vector2(next.x-a.x,next.z-a.z))
			if (d0>=0.0) != (d1>=0.0):
				out.append(last.lerp(next,d0/(d0-d1)))
			if d1>=0.0: out.append(next)
			last = next
			d0 = d1
		return out

	func _has_area(poly:Array) -> bool:
		if poly.size()<3: return false
		var a:Vector3 = poly[0]
		var area := 0.0
		for i in range(1,poly.size()-1):
			var b:Vector3 = poly[i]-a
			var c:Vector3 = poly[i+1]-a
			area += b.x*c.z-b.z*c.x
		return absf(area)>1e-9

	func _poly_box(poly:Array) -> Rect2:
		var a:Vector3 = poly[0]
		var out := Rect2(Vector2(a.x,a.z),Vector2.ZERO)
		for p:Vector3 in poly: out = out.expand(Vector2(p.x,p.z))
		return out

	func add_polygon(poly: Array) -> void:
		for j in range(1, poly.size()-1):
			var a: Vector3 = poly[0]
			var b: Vector3 = poly[j]
			var c: Vector3 = poly[j+1]
			if (b-a).cross(c-a).length_squared() > 0.00000001:
				faces.append(a)
				faces.append(b)
				faces.append(c)

	func macro_y(at: Vector2) -> float:
		var cells := (at-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)
		var ix := floori(cells.x)
		var iz := floori(cells.y)
		var x := cells.x-ix
		var z := cells.y-iz
		if ix < 0 or iz < 0 or ix+1 >= int(grid.x_count) or iz+1 >= int(grid.z_count):
			sampler_failed = true
			return 0.0
		var rows: Array = grid.rows_z_cols_x
		var v0 = rows[iz][ix]
		var v1 = rows[iz][ix+1]
		var v2 = rows[iz+1][ix]
		var v3 = rows[iz+1][ix+1]
		if null in [v0,v1,v2,v3]:
			sampler_failed = true
			return 0.0
		return (v0+(v1-v0)*x+(v2-v0)*z) if x+z <= 1.0 else (v3+(v2-v3)*(1.0-x)+(v1-v3)*(1.0-z))

const Pin = "6b1d9928daae3867beddb1110a99468b4b09cf34"

func _initialize()->void:
	run.call_deferred()

func vec(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

func xy(a:Array)->Vector2:
	return Vector2(a[0],a[1])

func read(path:String)->Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func hit(tris:PackedVector3Array, p:Vector2)->Array:
	if tris.is_empty():return []
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var mesh:=ConcavePolygonShape3D.new()
	mesh.set_faces(tris)
	shape.shape=mesh
	body.add_child(shape)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,2.,p.y),Vector3(p.x,0.,p.y))
	q.hit_back_faces=false
	var h:=root.world_3d.direct_space_state.intersect_ray(q)
	var result:Array=[]
	if not h.is_empty():
		result=[h.position.y,h.normal.x,h.normal.y,h.normal.z,h.face_index]
	body.free()
	return result

func encoded(polys:Array)->Array:
	var out:Array=[]
	for poly:Array in polys:
		var row:Array=[]
		for p:Vector3 in poly:row.append([p.x,p.y,p.z])
		out.append(row)
	return out

func scan(t:Terrain, cell:Rect2, source:Array, cuts:Array, p:Vector2)->Dictionary:
	var out:Array=source
	var rows:Array=[]
	var original_support: Array=[]
	var original_polygons:=encoded(source)
	var transition:Dictionary={}
	for cutter_idx in range(-1,cuts.size()):
		var before:Array=out
		if cutter_idx>=0:
			var raw:Array=cuts[cutter_idx]
			var line:Array=[]
			for xz:Array in raw:
				var pt:=xy(xz)
				line.append(Vector3(pt.x,t.macro_y(pt),pt.y))
			var cross:float=(xy(raw[1])-xy(raw[0])).cross(xy(raw[2])-xy(raw[0]))
			if cross<0.0:line.reverse()
			var bounds:Rect2=t._poly_box(line)
			if not bounds.intersects(cell,true):continue
			var kept:Array=[]
			for poly:Array in out:
				if poly.size()<3 or not bounds.intersects(t._poly_box(poly)):
					kept.append(poly)
					continue
				var inside:Array=poly
				var outside:Array=[]
				for k in line.size():
					var a:Vector3=line[k]
					var b:Vector3=line[(k+1)%line.size()]
					var ext:Array=t._clip_line(inside,a,b,-1.)
					if t._has_area(ext):outside.append(ext)
					inside=t._clip_line(inside,a,b,1.)
					if inside.size()<3:break
				if t._has_area(inside):kept.append_array(outside)
				else:kept.append(poly)
			out=kept
		t.faces=PackedVector3Array()
		var count:=0
		var clip_guard_triangles:Array=[]
		for poly:Array in out:
			count+=poly.size()-2
			t.add_polygon(poly)
			var a:Vector3=poly[0]
			for j in range(1,poly.size()-1):
				var b:Vector3=poly[j];var c:Vector3=poly[j+1]
				if (b-a).cross(c-a).length_squared()<=0.00000001 and b!=a and c!=a and b!=c:
					var contour:=PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])
					if Geometry2D.is_point_in_polygon(p,contour):
						clip_guard_triangles.append(encoded([[a,b,c]])[0])
		var native:Array=await hit(t.faces,p)
		if cutter_idx==-1:original_support=native
		var row:Dictionary={"cutter":cutter_idx,"polygons":out.size(),"accepted_fans":t.faces.size()/3.,
			"guard_dropped_fans":count-t.faces.size()/3.,"ray":native,
			"guard_dropped_triangles_projected_over_ray":clip_guard_triangles}
		if native.is_empty() and not original_support.is_empty() and (rows.is_empty() or not rows[-1].ray.is_empty()):
			var local:Rect2=Rect2(p-Vector2(.002,.002),Vector2(.004,.004))
			transition={"cutter":cutter_idx,"before":encoded(before.filter(func(poly):return t._poly_box(poly).intersects(local,true))),
				"after":encoded(out.filter(func(poly):return t._poly_box(poly).intersects(local,true))),
				"cut_xz":cuts[cutter_idx]}
		rows.append(row)
	return {"source":original_polygons,"trace":rows,"loss":transition}

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or str(Engine.get_version_info().hash)!=Pin:
		quit(2)
		return
	var t:=Terrain.new()
	t.grid=read("res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json").grid
	var fixture:Dictionary=read(args[0])
	var payload:Dictionary=fixture.payload
	var plan:Dictionary=fixture.plan
	var axis:=xy(plan.axis_origin)
	var direction:=xy(plan.forward)
	var p:=axis+direction*12.25+Vector2(-direction.y,direction.x)*-4.756173
	var at:=Vector2(-375,140)
	var size:=Vector2(5,5)
	var cell:=Rect2(at,size)
	var pts:Array=[]
	for corner:Vector2 in [at,at+Vector2(5,0),at+Vector2(0,5),at+size]:
		pts.append(Vector3(corner.x,t.macro_y(corner),corner.y))
	var atlas:Dictionary=await scan(t,cell,[[pts[0],pts[1],pts[2]],[pts[1],pts[3],pts[2]]],
		payload.exact_macro_cut_triangles_xz,p)
	var host:Dictionary={}
	if fixture.has("capture"):
		var capture:Dictionary=fixture.capture
		var polys:Array=[]
		for entry:Dictionary in capture.exact_cells:
			if xy(entry.cell)==at:
				for poly:Array in entry.original_pre_east_output:
					var converted:Array=[]
					for pt:Array in poly:converted.append(vec(pt))
					polys.append(converted)
		if polys.is_empty():quit(3);return
		host=await scan(t,cell,polys,payload.exact_macro_cut_triangles_xz,p)
	print("W402_V3_ATLAS_TRACE "+JSON.stringify({"scope":"compact only; raw atlas is not mounted host","witness":[p.x,p.y],
		"atlas":atlas,"captured_pre_east_cell":host}, "", true))
	quit()
