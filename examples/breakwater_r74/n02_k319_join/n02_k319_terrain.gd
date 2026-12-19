extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const INCOMING:="NorthN02S20775"
const WEST:=217.25
const EAST:=220.
const RETURN:=237.50
const P75_WEST:=Vector2(EAST,239.)
var k319_new_cuts:Array[Dictionary]=[]
var k319_old_cuts:Array[Dictionary]=[]
var k319_taper_cuts:Array[Dictionary]=[]
var k319_ready:=false
var _k319_old_stations: Array[float]=[]

func _ready()->void:
	super._ready()
	k319_ready=p75_road_installed and _batch_by_id.has(INCOMING) and not k319_new_cuts.is_empty()

func _narrow(s:float,side:float)->float:
	if side>=0.:
		return 1.-smoothstep(235.75,RETURN,s)
	return smoothstep(222.8,224.25,s)*(1.-smoothstep(225.95,227.25,s))

func k319_pave(s:float,side:float)->float:
	return lerpf(n02_pave_half_m,n02_half_width_m+N02_KERB_M+BATCH_SHOULDER,_narrow(s,side))

func k319_cut(s:float,side:float)->float:
	return lerpf(n02_cut_half_m,n02_half_width_m+BATCH_EDGE,_narrow(s,side))

func p75_road_surface_y(s:float,u:float)->float:
	if s<WEST or s>RETURN:return super.p75_road_surface_y(s,u)
	var a:=absf(u)
	var half:=n02_half_width_m
	if a<=half+N02_KERB_M:return _p75_road_surface_span(s,u,Vector2(WEST,P75_WEST.y))
	var side:=signf(u)
	var pave:=k319_pave(s,side)
	var cut:=k319_cut(s,side)
	var start_y:=n02_center_at(s).y-_n02_crown_at(half)+N02_UPSTAND_M
	var y:=start_y+(minf(a,pave)-half-N02_KERB_M)*N02_SUPELEV
	return lerpf(y,macro_y(_n02_xz(s,side*cut)),clampf(inverse_lerp(pave,cut,a),0.,1.))

func k319_point(s:float,u:float)->Vector3:
	var p:=_n02_xz(s,u)
	# Fully retained outer feathers follow the exact old chord between its
	# fixed survey cuts. Bias only this visual/soil edge 2 mm inward between
	# the two boundary stations so raster conversion cannot create slivers
	# extending into the pre-existing parking/driveway reservation.
	if s>=EAST and s<=RETURN and absf(absf(u)-n02_cut_half_m)<.0001:
		for i in range(1,_k319_old_stations.size()):
			var a:=_k319_old_stations[i-1]
			var b:=_k319_old_stations[i]
			if s<a or s>b:continue
			p=_n02_xz(a,u).lerp(_n02_xz(b,u),inverse_lerp(a,b,s))
			p-=n02_right_at(s)*signf(u)*.002*minf(smoothstep(EAST,EAST+.02,s),1.-smoothstep(RETURN-.02,RETURN,s))
			return Vector3(p.x,macro_y(p),p.y)
	return Vector3(p.x,p75_road_surface_y(s,u),p.y)

func _k319_bands(s:float)->Array[float]:
	var w:=n02_half_width_m
	var mid:=lerpf(w*.5,1.85,smoothstep(WEST,EAST,s))
	return [-k319_cut(s,-1.),-k319_pave(s,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-mid,-.24,0.,.24,mid,
		w,w+N02_TOE_M,w+N02_KERB_M,k319_pave(s,1.),k319_cut(s,1.)]

func _p75_road_build(span:Vector2)->Dictionary:
	var old:=super._p75_road_build(span)
	if span!=P75_WEST or old.is_empty():return old
	var stations:=_p75_road_stations(span)
	_k319_old_stations=stations
	var kept:Array[Dictionary]=[]
	for i in old.cuts.size():
		if stations[i]>=RETURN:kept.append(old.cuts[i])
		if stations[i]>=EAST and stations[i+1]<=RETURN:k319_old_cuts.append(old.cuts[i])
	old.cuts=kept
	for name:String in old.parts:
		var part:Dictionary=old.parts[name]
		var f:=PackedVector3Array()
		var uv:=PackedVector2Array()
		for i in range(0,part.coords.size(),3):
			if minf(minf(part.coords[i].x,part.coords[i+1].x),part.coords[i+2].x)>=RETURN:
				for k in 3:
					f.append(part.faces[i+k]);uv.append(part.coords[i+k])
		part.faces=f
		part.coords=uv
	var cuts:=_k319_build_parts(old.parts)
	if cuts.is_empty():return {}
	old.cuts.append_array(cuts)
	return old

func _k319_build_parts(parts:Dictionary)->Array[Dictionary]:
	var stations:Array[float]=[WEST,EAST,222.8,224.25,225.95,227.25,235.75,RETURN]
	for i in range(ceili(WEST*4.),floori(RETURN*4.)+1):
		var at:=float(i)/4.
		if stations.all(func(r:float):return absf(at-r)>.010):stations.append(at)
	for pin:Array in _n02_profile:
		var x:=float(pin[0])
		if x>WEST and x<RETURN and stations.all(func(r:float):return absf(x-r)>.010):stations.append(x)
	stations.sort()
	var slow:=stations.duplicate()
	for i in range(1,slow.size()):
		var a:float=slow[i-1];var b:float=slow[i]
		for side:float in [-1.,1.]:
			var p:=_n02_xz(a,side*k319_cut(a,side))
			var q:=_n02_xz(b,side*k319_cut(b,side))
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
		var af:=_k319_bands(a);var bf:=_k319_bands(b)
		var ring:Array=[k319_point(a,af[-1]),k319_point(a,af[0]),k319_point(b,bf[0]),k319_point(b,bf[-1])]
		if not _is_convex(ring):
			ring.reverse()
			if not _is_convex(ring):return []
		var bounds:=_poly_box(ring)
		var xy:=PackedVector2Array()
		for p:Vector3 in ring:xy.append(Vector2(p.x,p.z))
		if not _p75_court_outline.is_empty() and not Geometry2D.intersect_polygons(xy,_p75_court_outline).is_empty():return []
		var cut:Dictionary={"verts":ring,"bounds":bounds}
		out.append(cut)
		if a<EAST:k319_new_cuts.append(cut)
		else:k319_taper_cuts.append(cut)
		for j in af.size()-1:
			var part:Dictionary=parts[P75_REGIONS[regions[j]]]
			var p:=k319_point(a,af[j]);var q:=k319_point(b,bf[j])
			var r:=k319_point(b,bf[j+1]);var z:=k319_point(a,af[j+1])
			var uv0:=Vector2(a,af[j]);var uv1:=Vector2(b,bf[j]);var uv2:=Vector2(b,bf[j+1]);var uv3:=Vector2(a,af[j+1])
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z]);part.coords.append_array([uv0,uv1,uv2,uv0,uv2,uv3])
			else:
				part.faces.append_array([p,r,q,p,z,r]);part.coords.append_array([uv0,uv2,uv1,uv0,uv3,uv2])
	return out

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var base:=super._batch_build(row,span)
	if row.id!=INCOMING or base.is_empty():return base
	if row.road!="N02" or row.section!="right" or span!=Vector2(207.75,WEST):return {}
	var cols:=_batch_stations(row,span)
	var kept:Array[Dictionary]=[]
	for i in base.cuts.size():
		if cols[i+1]<=WEST:kept.append(base.cuts[i])
	base.cuts=kept
	var piece:Dictionary=base.parts.TieInCaps
	var f:=PackedVector3Array()
	var uv:=PackedVector2Array()
	for i in range(0,piece.coords.size(),3):
		if maxf(maxf(piece.coords[i].x,piece.coords[i+1].x),piece.coords[i+2].x)<=WEST:
			for k in 3:
				f.append(piece.faces[i+k]);uv.append(piece.coords[i+k])
	piece.faces=f
	piece.coords=uv
	return base
