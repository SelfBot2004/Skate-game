extends "res://examples/breakwater_r74/terrain/n02_east_terrain.gd"
## One macro terrain owner, two strips with an exact shared transverse edge.
## This trial joins no crossing, driveway or junction; existing scenes stay intact.
const P75_INNER := Vector2(263.,280.)
const EAST_INNER := Vector2(288.,345.)
const CLOSED_SPAN := Vector2(263.,345.)
const SHARED_EDGE := 284.

func _narrow(s:float) -> float:
	return 1.46 * smoothstep(282.8,284.05,s) * (1. - smoothstep(285.1,286.75,s))

func p75_road_cut_extent_at(s:float,side:float) -> float:
	return n02_cut_half_m - (_narrow(s) if side < 0. else 0.)

func p75_road_pave_extent_at(s:float,side:float) -> float:
	return n02_pave_half_m - (_narrow(s) if side < 0. else 0.)

func p75_road_surface_y(s:float,u:float) -> float:
	if s < 250.:
		return super.p75_road_surface_y(s,u)
	return joined_surface_at(s,u)

func n02_east_surface_y(s:float,u:float) -> float:
	return joined_surface_at(s,u)

func joined_surface_at(s:float,u:float) -> float:
	var p := p75_road_pave_extent_at(s,signf(u))
	if is_equal_approx(p,n02_pave_half_m):
		return _p75_road_surface_span(s,u,CLOSED_SPAN)
	var edge := n02_center_at(s).y-_n02_crown_at(n02_half_width_m)
	if absf(u) < p:
		return _p75_road_surface_span(s,u,CLOSED_SPAN)
	var c := p75_road_cut_extent_at(s,-1.)
	var y := edge+N02_UPSTAND_M+(p-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
	return lerpf(y,macro_y(_n02_xz(s,-c)),clampf(inverse_lerp(p,c,absf(u)),0.,1.))

func _joint_xyz(s:float,u:float,_span:Vector2) -> Vector3:
	var xz := _n02_xz(s,u)
	return Vector3(xz.x,joined_surface_at(s,u),xz.y)

func _joint_stations(span:Vector2) -> Array[float]:
	var breaks:Array[float] = []
	var west := span == P75_INNER
	for s:float in _p75_road_stations(span):
		if (west and s <= 280.) or (not west and s >= 288.):
			breaks.append(s)
	for i in range(1,32):
		var s := 280. + float(i)*.25
		if (west and s <= SHARED_EDGE) or (not west and s >= SHARED_EDGE):
			breaks.append(s)
	breaks.sort()
	return breaks

func _p75_road_build(span:Vector2) -> Dictionary:
	if span not in [P75_INNER, EAST_INNER]:
		return super._p75_road_build(span)
	var breaks := _joint_stations(span)
	var pieces: Dictionary = {}
	var cuts: Array[Dictionary] = []
	for name:String in P75_REGIONS:
		pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=n02_half_width_m
	var p:=n02_pave_half_m
	var c:=n02_cut_half_m
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ca:=p75_road_cut_extent_at(a,-1.)
		var cb:=p75_road_cut_extent_at(b,-1.)
		var ap:=p75_road_pave_extent_at(a,-1.)
		var bp:=p75_road_pave_extent_at(b,-1.)
		var ax: Array[float]=[-ca,-ap,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,p,c]
		var bx: Array[float]=[-cb,-bp,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,p,c]
		var cut: Array=[_joint_xyz(a,c,span),_joint_xyz(a,-ca,span),_joint_xyz(b,-cb,span),_joint_xyz(b,c,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut:
			contour.append(Vector2(point.x,point.z))
		if not Geometry2D.intersect_polygons(contour,_p75_court_outline).is_empty():
			return {}
		cuts.append({"verts":cut,"bounds":_poly_box(cut)})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<CLOSED_SPAN.x or b>CLOSED_SPAN.y else regions[j]]]
			var pa:=_joint_xyz(a,au0,span)
			var pb:=_joint_xyz(b,bu0,span)
			var pc:=_joint_xyz(b,bu1,span)
			var pd:=_joint_xyz(a,au1,span)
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
	return {"parts":pieces,"cuts":cuts}
