extends "res://examples/breakwater_r74/terrain/e03_j17_approach_recovered.gd"
## Full width E03 through a local staggered verge at the isolated W6-B21
## frontage. The alignable footprint changes only inside the two far caps.
const FULL_SPAN := Vector2(198.75,253.5)
const OLD_EAST := Vector2(234.25,253.5)
const NEW_GAP := Vector2(223.25,234.25)
const SHIFT_M := 1.3
var wide_link_ready := false
var join_records:Array[Dictionary]=[]

func _ease(a:float,b:float,s:float)->float:
	var t:=clampf(inverse_lerp(a,b,s),0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))

func e03_j17_approach_center_at(s:float)->Vector3:
	var p:=super.e03_j17_approach_center_at(s)
	if s<=218.5 or s>=244.25:return p
	var d:=super.e03_j17_approach_center_at(s+.12)-super.e03_j17_approach_center_at(s-.12)
	var n:=Vector3(-d.z,0.,d.x).normalized()
	return p+n*(SHIFT_M*_ease(218.5,227.5,s)*(1.-_ease(232.1,244.25,s)))

func _verges(s:float)->Vector4:
	# X,Y = negative paving and formation. Z,W = positive paving and
	# formation. The negative side flares into the old far-side footway.
	var in_blend:=_ease(224.1,227.1,s)
	var out_blend:=_ease(233.2,235.75,s)
	var pos_blend:=_ease(231.,235.75,s)
	return Vector4(4.08+(3.71-4.08)*in_blend+(5.46-3.71)*out_blend,
		4.33+(3.8-4.33)*in_blend+(6.11-3.8)*out_blend,
		lerpf(5.46,3.84,pos_blend),lerpf(6.11,4.33,pos_blend))

func _e03_j17_approach_surface_span(s:float,u:float,_span:Vector2)->float:
	var a:=absf(u)
	var top:=e03_j17_approach_center_at(s).y
	var edge:=top-_n02_crown_at(E03_HALF)
	var y:=0.
	if a<=E03_HALF:
		y=top-_n02_crown_at(a)
	elif a<=E03_HALF+N02_TOE_M:
		y=edge+N02_UPSTAND_M*(a-E03_HALF)/N02_TOE_M
	elif a<=E03_HALF+N02_KERB_M:
		y=edge+N02_UPSTAND_M
	else:
		var g:=_verges(s)
		var apron:=g.x if u<0. else g.z
		var extent:=g.y if u<0. else g.w
		var spread:=edge+N02_UPSTAND_M+(minf(a,apron)-E03_HALF-N02_KERB_M)*N02_SUPELEV
		y=lerpf(spread,macro_y(_e03_j17_approach_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess:=maxf(FULL_SPAN.x-s,s-FULL_SPAN.y)
	if excess>0.:y=lerpf(y,macro_y(_e03_j17_approach_xz(s,u)),smoothstep(0.,N02_CAP_M,excess))
	return y

func _bands(s:float)->Array[float]:
	var g:=_verges(s)
	var inner:=1.85 if s<=NEW_GAP.x else lerpf(1.85,1.75,smoothstep(NEW_GAP.x,NEW_GAP.y,s))
	return [-g.y,-g.x,-3.66,-3.529,-3.5,-inner,-.24,0.,.24,inner,3.5,3.529,3.66,g.z,g.w]

func build_stations(span:Vector2)->Array[float]:
	var west:=super._e03_j17_approach_stations(e03_j17_approach_spans[0])
	var stations:Array[float]=[]
	for k:float in west:
		if k<218.5:stations.append(k)
	for i in range(ceili(218.5*4.),floori((span.y+N02_CAP_M)*4.)+1):
		stations.append(i/4.)
	return stations

func _e03_j17_approach_build(prior:Vector2)->Dictionary:
	if prior!=Vector2(198.75,223.25):return {}
	var stations:=build_stations(FULL_SPAN)
	var cuts:Array[Dictionary]=[]
	var pieces:Dictionary={}
	for name:String in P75_REGIONS:pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var regions:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,stations.size()):
		var a:=stations[i-1]
		var b:=stations[i]
		var xa:=_bands(a)
		var xb:=_bands(b)
		var poly:Array=[_e03_j17_approach_xyz(a,xa[-1],FULL_SPAN),_e03_j17_approach_xyz(a,xa[0],FULL_SPAN),
			_e03_j17_approach_xyz(b,xb[0],FULL_SPAN),_e03_j17_approach_xyz(b,xb[-1],FULL_SPAN)]
		if not _is_convex(poly):
			poly.reverse()
			if not _is_convex(poly):return {}
		var contour:=PackedVector2Array()
		for p:Vector3 in poly:contour.append(Vector2(p.x,p.z))
		var bounds:=_poly_box(poly)
		for guard:Dictionary in _e03_j17_approach_reservations:
			if bounds.intersects(guard.bounds,true) and not Geometry2D.intersect_polygons(contour,guard.points).is_empty():
				print("E03_W6_NATIVE_GUARD ",a," ",b)
				return {}
		cuts.append({"verts":poly,"bounds":bounds})
		for j in range(xa.size()-1):
			var part:Dictionary=pieces[P75_REGIONS[7 if a<FULL_SPAN.x or b>FULL_SPAN.y else regions[j]]]
			var p:=_e03_j17_approach_xyz(a,xa[j],FULL_SPAN)
			var q:=_e03_j17_approach_xyz(b,xb[j],FULL_SPAN)
			var r:=_e03_j17_approach_xyz(b,xb[j+1],FULL_SPAN)
			var z:=_e03_j17_approach_xyz(a,xa[j+1],FULL_SPAN)
			var pa:=Vector2(a,xa[j]);var pb:=Vector2(b,xb[j])
			var pc:=Vector2(b,xb[j+1]);var pd:=Vector2(a,xa[j+1])
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z]);part.coords.append_array([pa,pb,pc,pa,pc,pd])
			else:
				part.faces.append_array([p,r,q,p,z,r]);part.coords.append_array([pa,pc,pb,pa,pd,pc])
	join_records=cuts
	return {"parts":pieces,"cuts":cuts}

func _ready()->void:
	super._ready()
	wide_link_ready=e03_j17_approach_installed and not join_records.is_empty()

func batch_center_at(_id:String,s:float)->Vector3:return e03_j17_approach_center_at(s)
func batch_right_at(_id:String,s:float)->Vector2:return e03_j17_approach_right_at(s)
func batch_surface_y(_id:String,s:float,u:float)->float:return e03_j17_approach_surface_y(s,u)
