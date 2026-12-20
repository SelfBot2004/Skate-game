extends "res://examples/breakwater_r74/n03_arm_reaches/terrain.gd"
## One continuous Arm5 native owner; retain the exact pre-s496 hard mesh.
const OLD_END := 496.
const REACH_END := 500.75
const TAIL_CUT := 4.48
const TAIL_PAVE := 3.99

func _init() -> void:
	super._init()
	n03_spans[4] = Vector2(425.25,REACH_END)

func _cut_at(s:float) -> float:
	return lerpf(_closed_cut(),TAIL_CUT,smoothstep(OLD_END,497.,s))

func _pave_at(s:float) -> float:
	return lerpf(_closed_pave(),TAIL_PAVE,smoothstep(OLD_END,497.,s))

func _closed_surface_span(s:float,u:float,span:Vector2) -> float:
	if s<=OLD_END or span.y != REACH_END:
		return super._closed_surface_span(s,u,span)
	var w:=_closed_half()
	var a:=absf(u)
	var h:=closed_road_center_at(s).y
	var edge:=h-_n02_crown_at(w)
	var pave:=_pave_at(s)
	var cut:=_cut_at(s)
	var floor_y:=0.
	if a<=w:
		floor_y=h-_n02_crown_at(a)
	elif a<=w+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-w)/N02_TOE_M
	elif a<=w+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=pave:
		floor_y=edge+N02_UPSTAND_M+(a-w-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(pave-w-N02_KERB_M)*N02_SUPELEV
		floor_y=lerpf(apron_y,macro_y(_closed_xz(s,signf(u)*cut)),clampf(inverse_lerp(pave,cut,a),0.,1.))
	return lerpf(floor_y,macro_y(_closed_xz(s,u)),smoothstep(REACH_END,REACH_END+N02_CAP_M,s))

func _tail_stations() -> Array[float]:
	var pins: Array[float]=[]
	for i in range(49):
		pins.append(OLD_END+i*.125)
	for row:Array in _closed_profile:
		var s:=float(row[0])
		if s>OLD_END and s<REACH_END+N02_CAP_M:
			pins.append(s)
	pins.sort()
	var breaks: Array[float]=[]
	for s:float in pins:
		if breaks.is_empty() or s-breaks[-1]>.0001:
			breaks.append(s)
	var more: Array[float]=[]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		for side:float in [-1.,1.]:
			var p:=_closed_xz(a,side*_cut_at(a))
			var q:=_closed_xz(b,side*_cut_at(b))
			for vals in [[p.x,q.x,grid.x_origin],[p.y,q.y,grid.z_origin],[p.x+p.y,q.x+q.y,grid.x_origin+grid.z_origin]]:
				var x0:=float(vals[0])
				var x1:=float(vals[1])
				var o:=float(vals[2])
				var step:=float(grid.step)
				if absf(x1-x0)<.00001: continue
				for k in range(floori((minf(x0,x1)-o)/step)+1,ceili((maxf(x0,x1)-o)/step)):
					more.append(lerpf(a,b,inverse_lerp(x0,x1,o+float(k)*step)))
	for s:float in more:
		if not breaks.any(func(q:float)->bool:return absf(s-q)<.010):
			breaks.append(s)
	breaks.sort()
	return breaks

func _closed_build(span:Vector2) -> Dictionary:
	if span.y != REACH_END:
		return super._closed_build(span)
	var old_span := Vector2(span.x,OLD_END)
	var old := super._closed_build(old_span)
	if old.is_empty():
		return {}
	var old_breaks := _closed_stations(old_span)
	var breaks := _tail_stations()

	var pieces: Dictionary = {}
	var cuts: Array[Dictionary] = []
	for name:String in P75_REGIONS:
		pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=_closed_half()
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ca:=_cut_at(a)
		var cb:=_cut_at(b)
		var ap:=_pave_at(a)
		var bp:=_pave_at(b)
		var ax: Array[float]=[-ca,-ap,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-cb,-bp,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_closed_xyz(a,ca,span),_closed_xyz(a,-ca,span),_closed_xyz(b,-cb,span),_closed_xyz(b,cb,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut: contour.append(Vector2(point.x,point.z))
		var bounds := _poly_box(cut)
		for protected: Dictionary in _closed_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				return {}
		cuts.append({"verts":cut,"bounds":bounds})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var pa:=_closed_xyz(a,au0,span)
			var pb:=_closed_xyz(b,bu0,span)
			var pc:=_closed_xyz(b,bu1,span)
			var pd:=_closed_xyz(a,au1,span)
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
	# Transplant the old hard geometry, not the old inward feather.
	var retained := []
	for i in old.cuts.size():
		if old_breaks[i+1] <= OLD_END:
			retained.append(old.cuts[i])
	for key: String in P75_REGIONS:
		var before: Dictionary = old.parts[key]
		var after: Dictionary = pieces[key]
		var out_faces := PackedVector3Array()
		var out_coords := PackedVector2Array()
		for i in range(0,before.faces.size(),3):
			if maxf(before.coords[i].x,maxf(before.coords[i+1].x,before.coords[i+2].x)) > OLD_END:
				continue
			for j in range(3):
				out_faces.append(before.faces[i+j])
				out_coords.append(before.coords[i+j])
		out_faces.append_array(after.faces)
		out_coords.append_array(after.coords)
		pieces[key]={"faces":out_faces,"coords":out_coords}
	retained.append_array(cuts)
	return {"parts":pieces,"cuts":retained}
