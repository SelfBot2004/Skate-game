extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const WEST := "ReserveN02Lower"
const EAST := "NorthN02S01975"
const FROM := 16.75
const TO := 19.75
var bridge_cuts: Array[Dictionary]=[]
var early_ready := false

func _ready() -> void:
	super._ready()
	early_ready = not bridge_cuts.is_empty() and _batch_by_id.has(WEST) and _batch_by_id.has(EAST)

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var result:=super._batch_build(row,span)
	if result.is_empty() or row.id not in [WEST,EAST]: return result
	var western:bool=row.id==WEST
	if row.road!="N02" or row.section!=("right" if western else "left") or not span.is_equal_approx(Vector2(9.75,FROM) if western else Vector2(TO,72.25)):
		return {}
	var stations:=_batch_stations(row,span)
	var kept:Array[Dictionary]=[]
	for i in result.cuts.size():
		if (western and stations[i+1] <= FROM) or (not western and stations[i] >= TO): kept.append(result.cuts[i])
	result.cuts=kept
	var caps:Dictionary=result.parts.TieInCaps
	var c:=PackedVector2Array()
	var f:=PackedVector3Array()
	for i in range(0,caps.coords.size(),3):
		var valid:=true
		for j in 3:
			if (western and caps.coords[i+j].x>FROM) or (not western and caps.coords[i+j].x<TO): valid=false
		if valid:
			for j in 3:
				c.append(caps.coords[i+j]);f.append(caps.faces[i+j])
	caps.coords=c
	caps.faces=f
	if western:
		if not _batch_by_id.has(EAST):return {}
		var rim:=_early_bridge(row,_batch_by_id[EAST],result.parts)
		if rim.is_empty():return {}
		bridge_cuts=rim
		result.cuts.append_array(rim)
	return result

func bridge_row(w:Dictionary,e:Dictionary,s:float)->Dictionary:
	var shape:=w.duplicate(false)
	var mix:=smoothstep(FROM,TO,s)
	for k:String in ["left_pave_m","right_pave_m","left_cut_m","right_cut_m"]:
		shape[k]=lerpf(w[k],e[k],mix)
	return shape

func bridge_bands(r:Dictionary)->Array[float]:
	var w:=_batch_half(r)
	return [-r.right_cut_m,-r.right_pave_m,-w-N02_KERB_M,-w-N02_TOE_M,-w,-w*.5,-.24,0.,.24,w*.5,w,
		w+N02_TOE_M,w+N02_KERB_M,r.left_pave_m,r.left_cut_m]

func bridge_point(s:float,u:float)->Vector3:
	return _batch_xyz(bridge_row(_batch_by_id[WEST],_batch_by_id[EAST],s),s,u,Vector2(FROM,TO))

func _early_bridge(w:Dictionary,e:Dictionary,parts:Dictionary)->Array[Dictionary]:
	var stations:Array[float]=[]
	for i in 16: stations.append(lerpf(FROM,TO,i/15.))
	for pin:Array in w.profile:
		var x:=float(pin[0])
		if x>FROM and x<TO and stations.all(func(y:float):return absf(x-y)>.012):
			stations.append(x)
	stations.sort()
	var out:Array[Dictionary]=[]
	var regions:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,stations.size()):
		var a:=stations[i-1]
		var b:=stations[i]
		var ar:=bridge_row(w,e,a);var br:=bridge_row(w,e,b)
		var ax:=bridge_bands(ar);var bx:=bridge_bands(br)
		var ring:Array=[_batch_xyz(ar,a,ax[-1],Vector2(FROM,TO)),_batch_xyz(ar,a,ax[0],Vector2(FROM,TO)),
			_batch_xyz(br,b,bx[0],Vector2(FROM,TO)),_batch_xyz(br,b,bx[-1],Vector2(FROM,TO))]
		if not _is_convex(ring):
			ring.reverse()
			if not _is_convex(ring):return []
		var contour:=PackedVector2Array()
		for p:Vector3 in ring:contour.append(Vector2(p.x,p.z))
		var bounds:=_poly_box(ring)
		if not _batch_cut_clear("N02",bounds,contour):return []
		out.append({"verts":ring,"bounds":bounds})
		for j in ax.size()-1:
			var p:=_batch_xyz(ar,a,ax[j],Vector2(FROM,TO))
			var q:=_batch_xyz(br,b,bx[j],Vector2(FROM,TO))
			var r:=_batch_xyz(br,b,bx[j+1],Vector2(FROM,TO))
			var z:=_batch_xyz(ar,a,ax[j+1],Vector2(FROM,TO))
			var uv0:=Vector2(a,ax[j]);var uv1:=Vector2(b,bx[j]);var uv2:=Vector2(b,bx[j+1]);var uv3:=Vector2(a,ax[j+1])
			var data:Dictionary=parts[P75_REGIONS[regions[j]]]
			if (r-p).cross(q-p).y>0.:
				data.faces.append_array([p,q,r,p,r,z]);data.coords.append_array([uv0,uv1,uv2,uv0,uv2,uv3])
			else:
				data.faces.append_array([p,r,q,p,z,r]);data.coords.append_array([uv0,uv2,uv1,uv0,uv3,uv2])
	return out
