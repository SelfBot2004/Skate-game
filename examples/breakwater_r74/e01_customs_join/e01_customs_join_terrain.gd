extends "res://examples/breakwater_r74/east_grade_trial/e01_flush_terrain.gd"
## The two earlier isolated test roads remain untouched. In this fixture one
## owner regenerates their common interior seam with the driveway kept clear.
const LINK_ID := "E01CustomsLink"
const LINK_SHIFT_M := .16

func link_edge_transition(s: float) -> float:
	return smoothstep(140.65,142.45,s)*(1.-smoothstep(144.15,145.90,s))

func _batch_center(row: Dictionary,s:float)->Vector3:
	var p:=super._batch_center(row,s)
	if row.id!=LINK_ID: return p
	var d:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	var positive:=Vector3(-d.z,0.,d.x).normalized()
	# Rounded envelope bounds curvature even on the outside footway;
	# the original centre and derivative are unchanged at both old ends.
	var phase := clampf(inverse_lerp(140.38,146.12,s),0.,1.)
	var taper := sin(PI*phase)
	return p+positive*LINK_SHIFT_M*taper*taper

func _batch_right(row: Dictionary,s:float)->Vector2:
	if row.id != LINK_ID:return super._batch_right(row,s)
	# Translate each surveyed section on its original normal rather than
	# rotating the outside edge inward near the tight customs bend.
	var d:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return Vector2(-d.z,d.x).normalized()

func link_grade_weight(s: float) -> float:
	return smoothstep(140.25,142.65,s)*(1.-smoothstep(144.,146.25,s))

func link_negative_cut(row: Dictionary,s:float)->float:
	return float(row.right_cut_m)-.70*link_edge_transition(s)

func _batch_y(row:Dictionary,s:float,u:float,span:Vector2)->float:
	if row.id != LINK_ID or s<=140.25 or s>=146.25:
		return super._batch_y(row,s,u,span)
	var w:=_batch_half(row)
	var regular_edge:=super._batch_y(row,s,-w,span)
	var flush_edge:=macro_y(_batch_xz(row,s,-w))
	var lift:float=(flush_edge-regular_edge)*link_grade_weight(s)
	if u>=-w:
		var after_walk:=clampf(inverse_lerp(float(row.left_pave_m),float(row.left_cut_m),u),0.,1.)
		return super._batch_y(row,s,u,span)+lift*(1.-after_walk)
	var neg:=link_negative_cut(row,s)
	var frac:=clampf((-u-w)/(neg-w),0.,1.)
	var old_edge_ground:=macro_y(_batch_xz(row,s,-float(row.right_cut_m)))
	var new_edge_ground:=macro_y(_batch_xz(row,s,-neg))
	var old_u:=lerpf(-w,-float(row.right_cut_m),frac)
	var raised_legacy:=super._batch_y(row,s,old_u,span)+(new_edge_ground-old_edge_ground)*frac+lift*(1.-frac)
	var sealed:=lerpf(regular_edge+lift,new_edge_ground,frac)
	return lerpf(raised_legacy,sealed,link_edge_transition(s))

func _link_bands(row: Dictionary,s:float)->Array[float]:
	var w:=_batch_half(row)
	var factor:float=(link_negative_cut(row,s)-w)/(float(row.right_cut_m)-w)
	return [-link_negative_cut(row,s),-w-(float(row.right_pave_m)-w)*factor,-w-N02_KERB_M*factor,-w-N02_TOE_M*factor,
		-w,-w*.5,-.24,0.,.24,w*.5,w,w+N02_TOE_M,w+N02_KERB_M,row.left_pave_m,row.left_cut_m]

func link_stations(row: Dictionary,span:Vector2)->Array[float]:
	var breaks:=_batch_stations(row,span)
	var extras:Array[float]=[140.25,140.40,140.65,142.45,142.50,142.65,144.15,145.90,146.10,146.25]
	for at:float in extras:
		if breaks.all(func(s:float):return absf(s-at)>.01):breaks.append(at)
	breaks.sort()
	return breaks

func _batch_build(row: Dictionary,span:Vector2)->Dictionary:
	if row.id!=LINK_ID:return super._batch_build(row,span)
	if row.road!="E01" or not span.is_equal_approx(Vector2(96.5,151.25)) or not is_equal_approx(float(row.width_m),7.3):
		return {}
	var breaks:=link_stations(row,span)
	var pieces:Dictionary={}
	var faces: Array[Dictionary]=[]
	for name:String in P75_REGIONS:pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var regions:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ax:=_link_bands(row,a)
		var bx:=_link_bands(row,b)
		var cut:Array=[_batch_xyz(row,a,ax[-1],span),_batch_xyz(row,a,ax[0],span),_batch_xyz(row,b,bx[0],span),_batch_xyz(row,b,bx[-1],span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				print("R9_CONVEX ",a," ",b,cut)
				return {}
		var contour:=PackedVector2Array()
		for p:Vector3 in cut:contour.append(Vector2(p.x,p.z))
		var bounds:=_poly_box(cut)
		if not _batch_cut_clear("E01",bounds,contour):
			print("R9_GUARD ",a," ",b)
			return {}
		faces.append({"verts":cut,"bounds":bounds})
		for j in ax.size()-1:
			var part:Dictionary=pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var au:=ax[j]
			var av:=ax[j+1]
			var bu:=bx[j]
			var bv:=bx[j+1]
			var p:=_batch_xyz(row,a,au,span);var q:=_batch_xyz(row,b,bu,span)
			var r:=_batch_xyz(row,b,bv,span);var z:=_batch_xyz(row,a,av,span)
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z])
				part.coords.append_array([Vector2(a,au),Vector2(b,bu),Vector2(b,bv),Vector2(a,au),Vector2(b,bv),Vector2(a,av)])
			else:
				part.faces.append_array([p,r,q,p,z,r])
				part.coords.append_array([Vector2(a,au),Vector2(b,bv),Vector2(b,bu),Vector2(a,au),Vector2(a,av),Vector2(b,bv)])
	return {"parts":pieces,"cuts":faces}
