extends "res://examples/breakwater_r74/terrain/whole_district_terrain.gd"
## R7.1 plan-centre fit; single macro terrain owner. No junctions, crossings
## or live traffic. Upstands stay intact and do not certify civil design.
const N02_CAP_M := 1.25
const N02_FEATHER_M := .65
const N02_KERB_M := .16
const N02_TOE_M := .029
const N02_UPSTAND_M := .12
const N02_FOOTWAY_M := 1.80
const N02_CROWN := .02
const N02_SUPELEV := .015
const N02_REGIONS := ["N02LeftFeather","N02LeftFootway","N02LeftKerb","N02Carriageway",
	"N02RightKerb","N02RightFootway","N02RightFeather","N02TieInCaps"]
var n02_start_s := 75.0
var n02_end_s := 136.0
var n02_half_width_m := 0.0
var n02_pave_half_m := 0.0
var n02_cut_half_m := 0.0
var n02_installed := false
var _n02_profile: Array = []
var _n02_breaks: Array[float] = []
var _n02_ready_cuts: Array[Dictionary] = []
var _n02_pieces: Dictionary = {}

func _ready() -> void:
	var src := load_json(TERRAIN)
	if _prepare_n02(src):
		grid = src.get("grid",{})
		if not grid.is_empty() and _valid_sampling_grid(grid):
			_build_n02_subgrade()
	super._ready()
	if not generated or _n02_ready_cuts.is_empty():
		push_error("Closed N02 terrain preflight failed; untouched original retained")
		return
	for name: String in N02_REGIONS:
		var fixture: Dictionary = _n02_pieces[name]
		_emit_n02_part(name,fixture)
		stats["n02_"+name+"_triangles"] = fixture.faces.size()/3
	stats["n02_closed_span_m"] = n02_end_s - n02_start_s
	stats["n02_station_count"] = _n02_breaks.size()
	n02_installed = true

func _prepare_n02(src:Dictionary)->bool:
	var plan := load_json(PLAN)
	var road: Dictionary = {}
	for row: Dictionary in plan.get("items",[]):
		if row.id=="N02":
			road=row
			break
	for row: Dictionary in src.get("road_profiles",[]):
		if row.id=="N02":
			_n02_profile=row.stations_m_x_z_y
			break
	if road.is_empty() or _n02_profile.size()<2 or float(road.get("width",0))<6.5:
		return false
	var correction := load_json(OVERLAY)
	for row:Dictionary in correction.get("terrain_profile_overrides",[]):
		if row.id=="N02":
			_n02_profile=row.stations_m_x_z_y
			break
	if float(_n02_profile.front()[0]) > n02_start_s-N02_CAP_M or float(_n02_profile.back()[0])<n02_end_s+N02_CAP_M:
		return false
	n02_half_width_m = float(road.width)*.5
	n02_pave_half_m = n02_half_width_m+N02_KERB_M+N02_FOOTWAY_M
	n02_cut_half_m = n02_pave_half_m + N02_FEATHER_M
	return true

func n02_center_at(s:float) -> Vector3:
	if _n02_profile.size()<2:
		return Vector3.ZERO
	for i in range(1,_n02_profile.size()):
		var a:Array = _n02_profile[i-1]
		var b:Array = _n02_profile[i]
		if s<=float(b[0]) or i==_n02_profile.size()-1:
			var span := float(b[0])-float(a[0])
			var t:=clampf((s-float(a[0]))/span,0.,1.)
			var p:=Vector2(a[1],a[2])
			var q:=Vector2(b[1],b[2])
			var prev: Array=_n02_profile[maxi(0,i-2)]
			var next: Array=_n02_profile[mini(i+1,_n02_profile.size()-1)]
			var da: Vector2=(q-Vector2(prev[1],prev[2]))*span/(float(b[0])-float(prev[0]))
			var db: Vector2=(Vector2(next[1],next[2])-p)*span/(float(next[0])-float(a[0]))
			var v: Vector2 = (2.*t*t*t-3.*t*t+1.)*p+(t*t*t-2.*t*t+t)*da+(-2.*t*t*t+3.*t*t)*q+(t*t*t-t*t)*db
			return Vector3(v.x,lerpf(float(a[3]),float(b[3]),t),v.y)
	return Vector3.ZERO

func n02_right_at(s:float)->Vector2:
	var v := n02_center_at(s+.12)-n02_center_at(s-.12)
	return Vector2(-v.z,v.x).normalized()

func _n02_xz(s:float,u:float)->Vector2:
	var c:=n02_center_at(s)
	return Vector2(c.x,c.z)+n02_right_at(s)*u

func _n02_crown_at(u:float)->float:
	var d:=absf(u)
	# Fixed shoulder fall with eased crown, not a pointed knife edge.
	var k:=.24
	return N02_CROWN*(d*d/(2.*k) if d<k else d-k*.5)

func n02_pave_extent_at(s:float,side:float)->float:
	return lerpf(n02_pave_half_m,3.91,smoothstep(110.,121.,s)) if side>0. else n02_pave_half_m

func n02_cut_extent_at(s:float,side:float)->float:
	return lerpf(n02_cut_half_m,4.04,smoothstep(110.,121.,s)) if side>0. else n02_cut_half_m

func n02_surface_y(s:float,u:float)->float:
	var a:=absf(u)
	var edge:=n02_center_at(s).y-_n02_crown_at(n02_half_width_m)
	var apron:=n02_pave_extent_at(s,signf(u))
	var at:=_n02_xz(s,u)
	var floor_y:=0.
	if a <= n02_half_width_m:
		floor_y=n02_center_at(s).y-_n02_crown_at(a)
	elif a<=n02_half_width_m+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-n02_half_width_m)/N02_TOE_M
	elif a<=n02_half_width_m+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=apron:
		floor_y=edge+N02_UPSTAND_M+(a-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(apron-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
		var extent:=n02_cut_extent_at(s,signf(u))
		floor_y=lerpf(apron_y,macro_y(_n02_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess := maxf(n02_start_s-s,s-n02_end_s)
	if excess>0.:
		floor_y=lerpf(floor_y,macro_y(at),smoothstep(0.,N02_CAP_M,excess))
	return floor_y

func _collect_n02_stations() -> void:
	var lo:=n02_start_s-N02_CAP_M
	var hi:=n02_end_s+N02_CAP_M
	var list: Array[float]=[lo,n02_start_s,n02_end_s,hi]
	for i in range(ceili(lo*2.),floori(hi*2.)+1):
		list.append(float(i)*.5)
	for row:Array in _n02_profile:
		var at:=float(row[0])
		if lo<at and at<hi: list.append(at)
	list.sort()
	for s in list:
		if _n02_breaks.is_empty() or s-_n02_breaks[-1]>.0001: _n02_breaks.append(s)
	var raster_breaks: Array[float]=[]
	for i in range(1,_n02_breaks.size()):
		var a:=_n02_breaks[i-1]
		var b:=_n02_breaks[i]
		for side:float in [-1.,1.]:
			var p:=_n02_xz(a,side*n02_cut_extent_at(a,side))
			var q:=_n02_xz(b,side*n02_cut_extent_at(b,side))
			for triple in [[p.x,q.x,grid.x_origin],[p.y,q.y,grid.z_origin],[p.x+p.y,q.x+q.y,grid.x_origin+grid.z_origin]]:
				var x0:=float(triple[0])
				var x1:=float(triple[1])
				var o:=float(triple[2])
				var step:=float(grid.step)
				if absf(x1-x0)<.00001: continue
				for i0 in range(floori((minf(x0,x1)-o)/step)+1,ceili((maxf(x0,x1)-o)/step)):
					raster_breaks.append(lerpf(a,b,inverse_lerp(x0,x1,o+float(i0)*step)))
	# Preserve nominal ends, centre grade pins and regular paving rows,
	# then add edge raster breaks unless they form a sub-10mm needle.
	# An almost coincident break causes poor concave ray conditioning
	# on otherwise metre-wide longitudinal triangles.
	for s in raster_breaks:
		var too_close := false
		for prior in _n02_breaks:
			if absf(prior-s)<.010:
				too_close = true
				break
		if not too_close: _n02_breaks.append(s)
	_n02_breaks.sort()

func _n02_xyz(s:float,u:float)->Vector3:
	var p:=_n02_xz(s,u)
	return Vector3(p.x,n02_surface_y(s,u),p.y)

func _build_n02_subgrade() -> void:
	_collect_n02_stations()
	for name:String in N02_REGIONS:
		_n02_pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=n02_half_width_m
	var p:=n02_pave_half_m
	var c:=n02_cut_half_m
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,_n02_breaks.size()):
		var a:=_n02_breaks[i-1]
		var b:=_n02_breaks[i]
		var ca:=n02_cut_extent_at(a,1.)
		var cb:=n02_cut_extent_at(b,1.)
		var ap:=n02_pave_extent_at(a,1.)
		var bp:=n02_pave_extent_at(b,1.)
		var ax: Array[float]=[-c,-p,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-c,-p,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_n02_xyz(a,ca),_n02_xyz(a,-c),_n02_xyz(b,-c),_n02_xyz(b,cb)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				_n02_ready_cuts.clear()
				return
		_n02_ready_cuts.append({"verts":cut,"bounds":_poly_box(cut)})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = _n02_pieces[N02_REGIONS[7 if a<n02_start_s or b>n02_end_s else regions[j]]]
			var pa:=_n02_xyz(a,au0)
			var pb:=_n02_xyz(b,bu0)
			var pc:=_n02_xyz(b,bu1)
			var pd:=_n02_xyz(a,au1)
			var qa:=Vector2(a,au0)
			var qb:=Vector2(b,bu0)
			var qc:=Vector2(b,bu1)
			var qd:=Vector2(a,au1)
			if (pc-pa).cross(pb-pa).y>0.:
				part.faces.append_array([pa,pb,pc,pa,pc,pd])
				part.coords.append_array([qa,qb,qc,qa,qc,qd])
			else:
				part.faces.append_array([pa,pc,pb,pa,pd,pc])
				part.coords.append_array([qa,qc,qb,qa,qd,qc])

func cut_additional(polys:Array,cell:Rect2)->Array:
	var out := super.cut_additional(polys,cell)
	for data in _n02_ready_cuts:
		var bounds:Rect2 = data.bounds
		if not bounds.intersects(cell,true): continue
		var next: Array=[]
		for poly in out:
			if poly.size()<3 or not bounds.intersects(_poly_box(poly)):
				next.append(poly)
				continue
			var inside: Array=poly
			var outside: Array=[]
			for k in 4:
				var a:Vector3=data.verts[k]
				var b:Vector3=data.verts[(k+1)%4]
				var extra:=_clip_line(inside,a,b,-1.)
				if _has_area(extra): outside.append(extra)
				inside=_clip_line(inside,a,b,1.)
				if inside.size()<3: break
			if _has_area(inside): next.append_array(outside)
			else: next.append(poly)
		out=next
	return out

func _emit_n02_part(name:String,part:Dictionary)->void:
	var faces:PackedVector3Array=part.faces
	var axes:PackedVector2Array=part.coords
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in faces.size():
		var p:=faces[i]
		st.set_uv(Vector2(p.x,p.z))
		st.set_uv2(axes[i])
		st.add_vertex(p)
	st.generate_normals()
	var view:=MeshInstance3D.new()
	view.name=name
	view.mesh=st.commit()
	var tint:=Color("#494b49") if name=="N02Carriageway" else Color("#8b8e83")
	if "Kerb" in name: tint=Color("#ada896")
	if "Feather" in name: tint=Color("#79887c")
	view.material_override=preload("res://examples/breakwater_r74/streets/n02_art/N02IndicativeDashQA.tres") if name=="N02Carriageway" else project_material(tint)
	add_child(view)
	var body:=StaticBody3D.new()
	body.name="Collision"
	body.collision_mask=0
	view.add_child(body)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var foot:=CollisionShape3D.new()
	foot.shape=shape
	body.add_child(foot)
