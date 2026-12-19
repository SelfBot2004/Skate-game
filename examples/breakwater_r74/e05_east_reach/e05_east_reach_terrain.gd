extends "res://examples/breakwater_r74/terrain/e05_east_closed.gd"
## One guarded E05 strip joins the two east QA spans and approaches J18
## without entering the port reserve or altering the surveyed road centre.
const REACH:=Vector2(122.,177.5)
const JOIN:=Vector2(155.25,158.25)
const EXTENSION:=Vector2(170.5,177.5)
var reach_ready:=false

func _e05_span_stat()->String:return "e05_east_reach_closed_span_m"

func _ease(a:float,b:float,s:float)->float:
	var t:=clampf(inverse_lerp(a,b,s),0.,1.)
	return t*t*t*(10.+t*(-15.+6.*t))

func _e05_east_apron(s:float)->float:
	return lerpf(E05_PAVE,3.72,_ease(171.,175.,s))

func _e05_east_cut(s:float)->float:return lerpf(E05_CUT,3.85,_ease(171.,175.,s))
func _positive_pave(s:float)->float:return lerpf(E05_PAVE,3.84,_ease(154.5,157.3,s))
func _positive_cut(s:float)->float:return lerpf(E05_CUT,4.33,_ease(154.5,157.3,s))

func _e05_west_prepare()->bool:
	if not super._e05_west_prepare():return false
	var seen:=false
	for row:Dictionary in load_json(P75_TRAFFIC).get("roads",[]):
		if row.road!="E05":continue
		for sec:Dictionary in row.sections:
			if sec.type=="hold" and float(sec.from_m)<REACH.y+N02_CAP_M and float(sec.to_m)>REACH.x-N02_CAP_M:return false
		seen=true
	if not seen:return false
	e05_west_spans=[REACH]
	return true

func _e05_west_surface_span(s:float,u:float,span:Vector2)->float:
	if u<=3.66 or s<=154.5:return super._e05_west_surface_span(s,u,span)
	var edge:=e05_west_center_at(s).y-_n02_crown_at(E05_HALF)
	var apron:=_positive_pave(s)
	var extent:=_positive_cut(s)
	var y:=edge+N02_UPSTAND_M+(minf(u,apron)-E05_HALF-N02_KERB_M)*N02_SUPELEV
	y=lerpf(y,macro_y(_e05_west_xz(s,extent)),clampf(inverse_lerp(apron,extent,u),0.,1.))
	var excess:=maxf(span.x-s,s-span.y)
	if excess>0.:y=lerpf(y,macro_y(_e05_west_xz(s,u)),smoothstep(0.,N02_CAP_M,excess))
	return y

func reach_stations(span:Vector2)->Array[float]:
	var knots:=super._e05_west_stations(EAST_SPAN)
	var out:Array[float]=[]
	for s:float in knots:
		if s<154.5:out.append(s)
	for i in range(ceili(154.5*4.),floori((span.y+N02_CAP_M)*4.)+1):
		# Rephase one tessellation seam implicated by a short centre-ray
		# miss. This is not an alignment, grade or clearance change.
		if i==698:out.append_array([174.375,174.625])
		else:out.append(i/4.)
	return out

func _bands(s:float)->Array[float]:
	var lane_sample:=1.85 if s<154.5 else 1.82
	return [-_e05_east_cut(s),-_e05_east_apron(s),-3.66,-3.529,-3.5,-lane_sample,-.24,0.,.24,lane_sample,3.5,3.529,3.66,
		_positive_pave(s),_positive_cut(s)]

func _e05_west_build(span:Vector2)->Dictionary:
	if span!=REACH:return {}
	var breaks:=reach_stations(span)
	var pieces:Dictionary={}
	var cuts:Array[Dictionary]=[]
	for name:String in P75_REGIONS:pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var regions:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var xa:=_bands(a)
		var xb:=_bands(b)
		var verts:Array=[_e05_west_xyz(a,xa[-1],span),_e05_west_xyz(a,xa[0],span),
			_e05_west_xyz(b,xb[0],span),_e05_west_xyz(b,xb[-1],span)]
		if not _is_convex(verts):
			verts.reverse()
			if not _is_convex(verts):return {}
		var contour:=PackedVector2Array()
		for p:Vector3 in verts:contour.append(Vector2(p.x,p.z))
		var bounds:=_poly_box(verts)
		for protected:Dictionary in _e05_west_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				print("E05_EAST_KEEP ",a," ",b)
				return {}
		cuts.append({"verts":verts,"bounds":bounds})
		for j in range(xa.size()-1):
			var part:Dictionary=pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var p:=_e05_west_xyz(a,xa[j],span);var q:=_e05_west_xyz(b,xb[j],span)
			var r:=_e05_west_xyz(b,xb[j+1],span);var z:=_e05_west_xyz(a,xa[j+1],span)
			var x0:=Vector2(a,xa[j]);var x1:=Vector2(b,xb[j]);var x2:=Vector2(b,xb[j+1]);var x3:=Vector2(a,xa[j+1])
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z]);part.coords.append_array([x0,x1,x2,x0,x2,x3])
			else:
				part.faces.append_array([p,r,q,p,z,r]);part.coords.append_array([x0,x2,x1,x0,x3,x2])
	return {"parts":pieces,"cuts":cuts}

func _ready()->void:
	super._ready()
	reach_ready=e05_west_installed and e05_west_spans==[REACH]

func batch_center_at(_id:String,s:float)->Vector3:return e05_west_center_at(s)
func batch_right_at(_id:String,s:float)->Vector2:return e05_west_right_at(s)
func batch_surface_y(_id:String,s:float,u:float)->float:return e05_west_surface_y(s,u)
