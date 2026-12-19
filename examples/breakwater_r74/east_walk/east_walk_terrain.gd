extends "res://examples/breakwater_r74/east_grade_trial/e01_flush_terrain.gd"
## Build on the current native terrain owner. No road or crossing shape is edited.
const WALK_E01_VISUAL := preload("res://examples/breakwater_r74/streets/e01_visual_materials.gd")
const WALK_KERB_M := .125
const WALK_EDGE_M := .25
const WALK_END_M := 1.
const WALK_SPANS := {
	"K304WestFootway":["K3-04",57.75,91.25,3.5],
	"K304MiddleFootway":["K3-04",103.,133.5,3.5],
	"K304EastFootway":["K3-04",153.,162.75,3.5],
	"B20ProtectedFootway":["W6-B20",6.,28.,2.],
}
var walk_rows: Dictionary = {}
var walk_rejected: Array[String] = []
var _walk_once := false
var _walk_cells := {}

func _ready() -> void:
	super._ready()
	if not generated: return
	for id: String in walk_rows:
		var info: Dictionary = walk_rows[id]
		var at: float = info.start
		var mid: Vector2 = walk_xz(info,at,0.)
		var n: Vector2 = walk_axis(info,at)
		var dir := Vector2(n.y,-n.x).normalized()
		for region: String in info.pieces:
			var kind := 1 if "Kerb" in region else 2
			_emit_n02_part(id+region,info.pieces[region])
			get_node(id+region).material_override = WALK_E01_VISUAL.concrete(kind,Vector3(mid.x,mid.y,at),dir,dir)

func _walk_specs() -> Dictionary:
	return WALK_SPANS

func _prepare_walks() -> void:
	var specs := _walk_specs()
	var sources := {}
	for spec: Array in specs.values(): sources[spec[0]] = true
	var paths := {}
	for item: Dictionary in load_json(PLAN).get("items",[]):
		if sources.has(item.id): paths[item.id]=item
	for id: String in specs:
		var spec: Array = specs[id]
		if not paths.has(spec[0]) or not is_equal_approx(float(paths[spec[0]].width),float(spec[3])):
			walk_rejected.append(id+": surveyed source width mismatch")
			continue
		var r := {"id":id,"route":spec[0],"start":spec[1],"end":spec[2],"half":float(spec[3])*.5,"axis":[]}
		var count := 0.
		var prior := Vector2.INF
		for v: Array in paths[spec[0]].points:
			var pt := Vector2(v[0],v[1])
			if prior.is_finite(): count+=pt.distance_to(prior)
			r.axis.append({"s":count,"p":pt})
			prior=pt
		var formed := _walk_mesh(r)
		if formed.is_empty():
			walk_rejected.append(id+": malformed or intersects earlier native road")
			continue
		r.merge(formed)
		walk_rows[id]=r
		for cut: Dictionary in r.cuts:
			for key: Vector2i in _batch_cells(cut.bounds):
				if not _walk_cells.has(key): _walk_cells[key]=[]
				_walk_cells[key].append(cut)

func _walk_knot_normal(row: Dictionary, i: int) -> Vector2:
	var pts: Array = row.axis
	var a: Vector2 = pts[maxi(0,i-1)].p
	var b: Vector2 = pts[i].p
	var c: Vector2 = pts[mini(i+1,pts.size()-1)].p
	var d: Vector2 = (b-a).normalized() if i>0 else (c-b).normalized()
	var e: Vector2 = (c-b).normalized() if i+1<pts.size() else d
	var side := Vector2(-d.y,d.x)
	var m := (side+Vector2(-e.y,e.x)).normalized()
	return m/maxf(.82,m.dot(side))

func _walk_frame(row: Dictionary, s: float) -> Array:
	for i in row.axis.size()-1:
		var a: Dictionary = row.axis[i]
		var b: Dictionary = row.axis[i+1]
		if s>float(b.s) and i<row.axis.size()-2:continue
		var d: Vector2 = (b.p-a.p).normalized()
		var u := Vector2(-d.y,d.x)
		var out := u
		var w1 := 1.-smoothstep(0.,.65,s-float(a.s))
		var w2 := 1.-smoothstep(0.,.65,float(b.s)-s)
		out=out.lerp(_walk_knot_normal(row,i),w1).lerp(_walk_knot_normal(row,i+1),w2)
		var pt: Vector2 = a.p.lerp(b.p,clampf(inverse_lerp(float(a.s),float(b.s),s),0.,1.))
		return [pt,out]
	return [Vector2.INF,Vector2.INF]

func walk_axis(row: Dictionary,s:float)->Vector2:
	return (_walk_frame(row,s)[1] as Vector2).normalized()

func walk_xz(row: Dictionary,s:float,u:float)->Vector2:
	var frame := _walk_frame(row,s)
	return frame[0]+frame[1]*u

func walk_point(row: Dictionary,s:float,u:float)->Vector3:
	var p := walk_xz(row,s,u)
	var ground := macro_y(p)
	var half: float = row.half
	var side := absf(u)
	var top := macro_y(walk_xz(row,s,0.))+.085-u*.012
	if side>half:
		var kerb_tilt := lerpf(0.,.006,smoothstep(half,half+.04,side))
		top += kerb_tilt
	if side>half+.106:
		# A full 125mm modeled kerb with a small outer batter; its
		# exposed face lands exactly at the existing ground.
		top = lerpf(top,ground,clampf(inverse_lerp(half+.106,half+WALK_KERB_M,side),0.,1.))
	var blend := smoothstep(0.,WALK_END_M,maxf(row.start-s,s-row.end))
	return Vector3(p.x,lerpf(top,ground,blend),p.y)

func _walk_centre_mesh_knot() -> float:
	return 0.

func _walk_mesh(row:Dictionary)->Dictionary:
	var w: float= row.half
	var terms: Array[float]=[row.start-WALK_END_M,row.start,row.end,row.end+WALK_END_M]
	for i in range(ceili(terms[0]*4.),floori(terms[-1]*4.)+1):
		if float(i)/4. not in terms: terms.append(float(i)/4.)
	for pin: Dictionary in row.axis:
		for s: float in [pin.s-.65,pin.s,pin.s+.65]:
			if float(row.start)-WALK_END_M<s and s<float(row.end)+WALK_END_M and s not in terms:terms.append(s)
	terms.sort()
	# Resolve native-grid edge crossings on both outer feather faces;
	# this keeps the single macro/path seam welded to the source lattice.
	var knots: Array[float] = terms.duplicate()
	for i in range(1,terms.size()):
		for u: float in [-w-WALK_EDGE_M,w+WALK_EDGE_M]:
			var a := walk_xz(row,terms[i-1],u)
			var b := walk_xz(row,terms[i],u)
			for line in [[a.x,b.x,grid.x_origin],[a.y,b.y,grid.z_origin],[a.x+a.y,b.x+b.y,grid.x_origin+grid.z_origin]]:
				if absf(line[0]-line[1])<.0001:continue
				var step: float = grid.step
				for k in range(floori((minf(line[0],line[1])-line[2])/step)+1,ceili((maxf(line[0],line[1])-line[2])/step)):
					var at := lerpf(terms[i-1],terms[i],inverse_lerp(line[0],line[1],line[2]+k*step))
					if knots.all(func(prior: float):return absf(prior-at)>=.005):knots.append(at)
	knots.sort()
	var names := ["SouthTie","SouthKerb","SouthKerb","SouthKerb","Pavement","Pavement","NorthKerb","NorthKerb","NorthKerb","NorthTie"]
	var offsets: Array[float]=[-w-.25,-w-.125,-w-.106,-w-.04,-w,_walk_centre_mesh_knot(),w,w+.04,w+.106,w+.125,w+.25]
	var parts := {}
	for name: String in names:parts[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var cuts: Array[Dictionary]=[]
	for i in range(1,knots.size()):
		var a := knots[i-1]
		var b := knots[i]
		var rim: Array=[walk_point(row,a,w+.25),walk_point(row,a,-w-.25),walk_point(row,b,-w-.25),walk_point(row,b,w+.25)]
		if not _is_convex(rim):
			rim.reverse()
			if not _is_convex(rim):return {}
		var contour:=PackedVector2Array()
		for p: Vector3 in rim:contour.append(Vector2(p.x,p.z))
		var bounds:=_poly_box(rim)
		if not _batch_cut_clear("K3-04",bounds,contour):return {}
		cuts.append({"verts":rim,"bounds":bounds})
		for j in offsets.size()-1:
			var u := offsets[j]
			var v := offsets[j+1]
			var p := walk_point(row,a,u)
			var q := walk_point(row,b,u)
			var r := walk_point(row,b,v)
			var z := walk_point(row,a,v)
			var part: Dictionary=parts[names[j]]
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z])
				part.coords.append_array([Vector2(a,u),Vector2(b,u),Vector2(b,v),Vector2(a,u),Vector2(b,v),Vector2(a,v)])
			else:
				part.faces.append_array([p,r,q,p,z,r])
				part.coords.append_array([Vector2(a,u),Vector2(b,v),Vector2(b,u),Vector2(a,u),Vector2(a,v),Vector2(b,v)])
	return {"pieces":parts,"cuts":cuts}

func cut_additional(polys:Array,cell:Rect2)->Array:
	var out:=super.cut_additional(polys,cell)
	if not _walk_once:
		_walk_once=true
		_prepare_walks()
	var key:=Vector2i(((cell.position-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)).round())
	for data:Dictionary in _walk_cells.get(key,[]):
		var bounds: Rect2=data.bounds
		if not bounds.intersects(cell,true):continue
		var kept: Array=[]
		for poly in out:
			if poly.size()<3 or not bounds.intersects(_poly_box(poly)):
				kept.append(poly)
				continue
			var inside: Array=poly
			var outside: Array=[]
			for k in 4:
				var a: Vector3=data.verts[k]
				var b: Vector3=data.verts[(k+1)%4]
				var extra:=_clip_line(inside,a,b,-1.)
				if _has_area(extra):outside.append(extra)
				inside=_clip_line(inside,a,b,1.)
				if inside.size()<3:break
			if _has_area(inside):kept.append_array(outside)
			else:kept.append(poly)
		out=kept
	return out
