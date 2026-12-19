extends "res://examples/breakwater_r74/e01_customs_join/e01_customs_join_terrain.gd"
## Retain each old hard span and its far cap. The near feathers are replaced
## before the single macro owner cuts; no duplicate mesh or collider is stacked.
const WEST := 151.25
const EAST := 154.25
const WEST_SPAN := Vector2(96.5,WEST)
const EAST_SPAN := Vector2(EAST,170.25)
const EASTERN_EDGE := 5.75
var quay_bridge_cuts: Array[Dictionary] = []
var quay_bridge_ready := false

func _batch_xz(row:Dictionary,s:float,u:float)->Vector2:
	var p:=super._batch_xz(row,s,u)
	if row.id!=LINK_ID or u<=float(row.left_pave_m):return p
	var edge_weight:=smoothstep(149.35,WEST,s)
	var offset:=clampf(inverse_lerp(float(row.left_pave_m),float(row.left_cut_m),u),0.,1.)
	return p-_batch_right(row,s)*(float(row.left_cut_m)-EASTERN_EDGE)*edge_weight*offset

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var old:=super._batch_build(row,span)
	if old.is_empty() or row.id!=LINK_ID:return old
	var count:=0
	for s:float in link_stations(row,span):
		if s<=WEST:count+=1
	old.cuts.resize(count-1)
	var piece:Dictionary=old.parts[P75_REGIONS[7]]
	var n:int=piece.coords.size()
	for i in range(0,n,3):
		if maxf(maxf(piece.coords[i].x,piece.coords[i+1].x),piece.coords[i+2].x)>WEST:
			n=i
			break
	piece.coords.resize(n)
	piece.faces.resize(n)
	return old

func _e01_east_stations(span:Vector2)->Array[float]:
	var old:=super._e01_east_stations(span)
	var trimmed:Array[float]=[]
	for s:float in old:
		if s>=EAST:trimmed.append(s)
	return trimmed

func quay_bands(s:float)->Array[float]:
	var w:=n02_half_width_m
	var pos:=lerpf(EASTERN_EDGE,n02_cut_half_m,smoothstep(151.50,153.45,s))
	var neg:=smoothstep(151.35,154.15,s)
	return [-lerpf(4.48,n02_cut_half_m,neg),-lerpf(3.99,n02_pave_half_m,neg),-w-N02_KERB_M,-w-N02_TOE_M,
		-w,-lerpf(w*.5,1.85,neg),-.24,0.,.24,lerpf(w*.5,1.85,neg),w,w+N02_TOE_M,w+N02_KERB_M,n02_pave_half_m,pos]

func quay_surface(s:float,u:float)->float:
	var w:=n02_half_width_m
	var side:=1 if u>=0. else -1
	var a:=absf(u)
	if a<=w+N02_KERB_M:return _e01_east_surface_span(s,u,EAST_SPAN) if s>=EAST else _e01_east_surface_span(s,u,Vector2(WEST,EAST))
	var band:=quay_bands(s)
	var pave:=band[13] if side>0 else -band[1]
	var cut:=band[14] if side>0 else -band[0]
	var verge_y:=e01_east_center_at(s).y-_n02_crown_at(w)+N02_UPSTAND_M+(minf(a,pave)-w-N02_KERB_M)*N02_SUPELEV
	return lerpf(verge_y,macro_y(_e01_east_xz(s,side*cut)),clampf(inverse_lerp(pave,cut,a),0.,1.))

func _quay_xyz(s:float,u:float)->Vector3:
	var at:=_e01_east_xz(s,u)
	return Vector3(at.x,quay_surface(s,u),at.y)

func _e01_east_build(span:Vector2)->Dictionary:
	var old:=super._e01_east_build(span)
	if old.is_empty() or not span.is_equal_approx(EAST_SPAN):return {}
	var sectors:Array[float]=[WEST,151.375,151.50,151.75,152.,152.25,152.50,152.75,153.,153.25,153.50,153.75,154.,154.125,EAST]
	var regions:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,sectors.size()):
		var a:=sectors[i-1]
		var b:=sectors[i]
		var ax:=quay_bands(a)
		var bx:=quay_bands(b)
		var cut:Array=[_quay_xyz(a,ax[-1]),_quay_xyz(a,ax[0]),_quay_xyz(b,bx[0]),_quay_xyz(b,bx[-1])]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):return {}
		var bounds:=_poly_box(cut)
		var contour:=PackedVector2Array()
		for v:Vector3 in cut:contour.append(Vector2(v.x,v.z))
		for protected:Dictionary in _e01_east_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				push_error("Quay connector meets the recovered RT04 bound")
				return {}
		quay_bridge_cuts.append({ "verts":cut, "bounds":bounds})
		for j in range(ax.size()-1):
			var part:Dictionary=old.parts[P75_REGIONS[regions[j]]]
			var p:=_quay_xyz(a,ax[j]);var q:=_quay_xyz(b,bx[j])
			var r:=_quay_xyz(b,bx[j+1]);var z:=_quay_xyz(a,ax[j+1])
			var uv0:=Vector2(a,ax[j]);var uv1:=Vector2(b,bx[j])
			var uv2:=Vector2(b,bx[j+1]);var uv3:=Vector2(a,ax[j+1])
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z]);part.coords.append_array([uv0,uv1,uv2,uv0,uv2,uv3])
			else:
				part.faces.append_array([p,r,q,p,z,r]);part.coords.append_array([uv0,uv2,uv1,uv0,uv3,uv2])
	old.cuts.append_array(quay_bridge_cuts)
	return old

func _ready()->void:
	super._ready()
	quay_bridge_ready=e01_east_installed and _batch_by_id.has(LINK_ID) and quay_bridge_cuts.size()==14
