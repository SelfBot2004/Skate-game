extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const EAST_OLD:=Vector2(288.,345.)
const EAST_NEXT:="NorthServiceN02S34750"
const JOIN_END:=347.50
const TAPER:=342.50
var lamp12_bridge_cuts:Array[Dictionary]=[]
var lamp12_transition_cuts:Array[Dictionary]=[]
var lamp12_ready:=false

func _ready()->void:
	super._ready()
	lamp12_ready=n02_east_installed and _batch_by_id.has(EAST_NEXT) and not lamp12_bridge_cuts.is_empty()

func _scope(s:float,side:float)->float:
	return smoothstep(TAPER,344.10,s) if side<0. else smoothstep(345.,JOIN_END,s)

func lamp12_cut(s:float,side:float)->float:
	return lerpf(n02_cut_half_m,n02_half_width_m+BATCH_EDGE,_scope(s,side))

func lamp12_pave(s:float,side:float)->float:
	return lerpf(n02_pave_half_m,n02_half_width_m+N02_KERB_M+BATCH_SHOULDER,_scope(s,side))

func n02_east_surface_y(s:float,u:float)->float:
	if s<TAPER:return super.n02_east_surface_y(s,u)
	var width:=n02_half_width_m
	var a:=absf(u)
	if a<=width+N02_KERB_M:return _p75_road_surface_span(s,u,Vector2(EAST_OLD.x,JOIN_END))
	var side:=signf(u)
	var pavement:=lamp12_pave(s,side)
	var cut:=lamp12_cut(s,side)
	var start_y:=n02_center_at(s).y-_n02_crown_at(width)+N02_UPSTAND_M
	var y:=start_y+(minf(a,pavement)-width-N02_KERB_M)*N02_SUPELEV
	return lerpf(y,macro_y(_n02_xz(s,side*cut)),clampf(inverse_lerp(pavement,cut,a),0.,1.))

func _lamp12_xyz(s:float,u:float)->Vector3:
	var p:=_n02_xz(s,u)
	return Vector3(p.x,n02_east_surface_y(s,u),p.y)

func _lamp12_bands(s:float)->Array[float]:
	var w:=n02_half_width_m
	var mid:=lerpf(1.85,tau_asphalt_knot(),smoothstep(345.,JOIN_END,s))
	return [-lamp12_cut(s,-1.),-lamp12_pave(s,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-mid,-.24,0.,.24,mid,
		w,w+N02_TOE_M,w+N02_KERB_M,lamp12_pave(s,1.),lamp12_cut(s,1.)]

func tau_asphalt_knot()->float:
	return n02_half_width_m*.5

func _p75_road_build(span:Vector2)->Dictionary:
	var old:=super._p75_road_build(span)
	if span!=EAST_OLD or old.is_empty():return old
	var stations:=_p75_road_stations(span)
	var keep:Array[Dictionary]=[]
	for i in old.cuts.size():
		if stations[i+1]<=TAPER:keep.append(old.cuts[i])
	old.cuts=keep
	for name:String in old.parts:
		var piece:Dictionary=old.parts[name]
		var f:=PackedVector3Array()
		var uv:=PackedVector2Array()
		for i in range(0,piece.coords.size(),3):
			if maxf(maxf(piece.coords[i].x,piece.coords[i+1].x),piece.coords[i+2].x)<=TAPER:
				for k in 3:
					f.append(piece.faces[i+k]);uv.append(piece.coords[i+k])
		piece.faces=f
		piece.coords=uv
	var cuts:=_lamp12_build_parts(old.parts)
	if cuts.is_empty():return {}
	old.cuts.append_array(cuts)
	return old

func _lamp12_build_parts(parts:Dictionary)->Array[Dictionary]:
	var stations:Array[float]=[TAPER,344.10,345.,JOIN_END]
	for i in range(ceil(TAPER*4.),floor(JOIN_END*4.)+1):
		var at:=float(i)/4.
		if at not in stations:stations.append(at)
	for pin:Array in _n02_profile:
		var at:=float(pin[0])
		if at>TAPER and at<JOIN_END and stations.all(func(in_row:float):return absf(at-in_row)>.01):stations.append(at)
	stations.sort()
	var plan_stations: Array[float]=stations.duplicate()
	for i in range(1,plan_stations.size()):
		var a:=plan_stations[i-1];var b:=plan_stations[i]
		for side:float in [-1.,1.]:
			var p:=_n02_xz(a,side*lamp12_cut(a,side))
			var q:=_n02_xz(b,side*lamp12_cut(b,side))
			for line:Array in [[p.x,q.x,grid.x_origin],[p.y,q.y,grid.z_origin],[p.x+p.y,q.x+q.y,grid.x_origin+grid.z_origin]]:
				if absf(line[0]-line[1])<.00001:continue
				var step:float=grid.step
				for k in range(floori((minf(line[0],line[1])-line[2])/step)+1,ceili((maxf(line[0],line[1])-line[2])/step)):
					var at:=lerpf(a,b,inverse_lerp(line[0],line[1],line[2]+k*step))
					if stations.all(func(in_row:float):return absf(at-in_row)>.010):stations.append(at)
	stations.sort()
	var out:Array[Dictionary]=[]
	var regions:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,stations.size()):
		var a:=stations[i-1];var b:=stations[i]
		var af:=_lamp12_bands(a);var bf:=_lamp12_bands(b)
		var ring:Array=[_lamp12_xyz(a,af[-1]),_lamp12_xyz(a,af[0]),_lamp12_xyz(b,bf[0]),_lamp12_xyz(b,bf[-1])]
		if not _is_convex(ring):
			ring.reverse()
			if not _is_convex(ring):return []
		var bounds:=_poly_box(ring)
		var xy:=PackedVector2Array()
		for p:Vector3 in ring:xy.append(Vector2(p.x,p.z))
		if not _p75_court_outline.is_empty() and not Geometry2D.intersect_polygons(xy,_p75_court_outline).is_empty():return []
		var cut:Dictionary={"verts":ring,"bounds":bounds}
		out.append(cut)
		if a>=345.:lamp12_bridge_cuts.append(cut)
		else:lamp12_transition_cuts.append(cut)
		for j in af.size()-1:
			var part:Dictionary=parts[P75_REGIONS[regions[j]]]
			var p:=_lamp12_xyz(a,af[j]);var q:=_lamp12_xyz(b,bf[j])
			var r:=_lamp12_xyz(b,bf[j+1]);var z:=_lamp12_xyz(a,af[j+1])
			var uv0:=Vector2(a,af[j]);var uv1:=Vector2(b,bf[j]);var uv2:=Vector2(b,bf[j+1]);var uv3:=Vector2(a,af[j+1])
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z]);part.coords.append_array([uv0,uv1,uv2,uv0,uv2,uv3])
			else:
				part.faces.append_array([p,r,q,p,z,r]);part.coords.append_array([uv0,uv2,uv1,uv0,uv3,uv2])
	return out

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var base:=super._batch_build(row,span)
	if row.id!=EAST_NEXT or base.is_empty():return base
	if row.road!="N02" or row.section!="maintenance" or span!=Vector2(JOIN_END,355.25):return {}
	var cuts:Array[Dictionary]=[]
	var stations:=_batch_stations(row,span)
	for i in base.cuts.size():
		if stations[i]>=JOIN_END:cuts.append(base.cuts[i])
	base.cuts=cuts
	var piece:Dictionary=base.parts.TieInCaps
	var f:=PackedVector3Array()
	var uv:=PackedVector2Array()
	for i in range(0,piece.coords.size(),3):
		if minf(minf(piece.coords[i].x,piece.coords[i+1].x),piece.coords[i+2].x)>=JOIN_END:
			for k in 3:
				f.append(piece.faces[i+k]);uv.append(piece.coords[i+k])
	piece.faces=f
	piece.coords=uv
	return base
