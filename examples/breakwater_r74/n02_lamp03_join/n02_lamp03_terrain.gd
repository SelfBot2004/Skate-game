extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const RUN_IN := "NorthN02S01975"
const FROM := 72.25
const JOIN_END := 75.0
const TAPER_END := 78.75
var lamp03_ready:=false

func _ready()->void:
	n02_start_s=FROM
	super._ready()
	lamp03_ready=n02_installed and _batch_by_id.has(RUN_IN)

func _narrow_lamp03(s:float,side:float)->float:
	if side<0.:return 1.-smoothstep(FROM,JOIN_END,s)
	return smoothstep(FROM,73.65,s)*(1.-smoothstep(76.5,TAPER_END,s))

func n02_pave_extent_at(s:float,side:float)->float:
	return lerpf(super.n02_pave_extent_at(s,side),n02_half_width_m+N02_KERB_M+BATCH_SHOULDER,_narrow_lamp03(s,side))

func n02_cut_extent_at(s:float,side:float)->float:
	return lerpf(super.n02_cut_extent_at(s,side),n02_half_width_m+BATCH_EDGE,_narrow_lamp03(s,side))

func _collect_n02_stations()->void:
	super._collect_n02_stations()
	# Replace the west inward feather only; preserve every later profile pin.
	var joined:Array[float]=[]
	for x:float in _n02_breaks:
		if x>=FROM:joined.append(x)
	for i in range(ceili(FROM*4.),floori(TAPER_END*4.)+1):
		var x:=float(i)/4.
		if joined.all(func(y:float):return absf(x-y)>.010):joined.append(x)
	for x:float in [73.65,JOIN_END,76.50,TAPER_END]:
		if x not in joined:
			var near:=joined.find_custom(func(y:float):return absf(x-y)<.010)
			if near>=0:joined.remove_at(near)
			joined.append(x)
	joined.sort()
	_n02_breaks=joined

func west_join_mid_knot(s:float)->float:
	return lerpf(n02_half_width_m*.5,1.85,smoothstep(FROM,JOIN_END,s))

func _build_n02_subgrade() -> void:
	_collect_n02_stations()
	for name:String in N02_REGIONS:
		_n02_pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=n02_half_width_m
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,_n02_breaks.size()):
		var a:=_n02_breaks[i-1]
		var b:=_n02_breaks[i]
		var ca:=n02_cut_extent_at(a,1.)
		var cb:=n02_cut_extent_at(b,1.)
		var ap:=n02_pave_extent_at(a,1.)
		var bp:=n02_pave_extent_at(b,1.)
		var ma:=west_join_mid_knot(a)
		var mb:=west_join_mid_knot(b)
		var na:=n02_cut_extent_at(a,-1.)
		var nb:=n02_cut_extent_at(b,-1.)
		var ax: Array[float]=[-na,-n02_pave_extent_at(a,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-ma,-.24,0.,.24,ma,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-nb,-n02_pave_extent_at(b,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-mb,-.24,0.,.24,mb,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_n02_xyz(a,ca),_n02_xyz(a,-na),_n02_xyz(b,-nb),_n02_xyz(b,cb)]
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

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var base:=super._batch_build(row,span)
	if row.id!=RUN_IN or base.is_empty():return base
	if row.road!="N02" or row.section!="left" or span!=Vector2(19.75,FROM):return {}
	var cuts:Array[Dictionary]=[]
	var stations:=_batch_stations(row,span)
	for i in base.cuts.size():
		if stations[i+1]<=FROM:cuts.append(base.cuts[i])
	base.cuts=cuts
	var piece:Dictionary=base.parts.TieInCaps
	var f:=PackedVector3Array()
	var uv:=PackedVector2Array()
	for i in range(0,piece.coords.size(),3):
		if maxf(maxf(piece.coords[i].x,piece.coords[i+1].x),piece.coords[i+2].x)<=FROM:
			for k in 3:
				f.append(piece.faces[i+k]);uv.append(piece.coords[i+k])
	piece.faces=f
	piece.coords=uv
	return base
