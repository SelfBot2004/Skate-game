extends "res://examples/breakwater_r74/e02_lower_join/e02_lower_join_terrain.gd"
## Extend only E04Lower, keeping its far end and opposite full footway. The
## P71 side uses a short initial kerbed feather before restoring the old verge.
const E04_ID:="E04P71Approach"
const E04_SPAN:=Vector2(15.5,41.25)
const E04_OLD:=Vector2(20.5,41.25)

func _p71_cut(s:float)->float:return lerpf(3.22,3.83,smoothstep(18.,20.5,s))
func _p71_apron(s:float)->float:return lerpf(3.18,3.34,smoothstep(18.,20.5,s))

func _batch_y(row:Dictionary,s:float,u:float,span:Vector2)->float:
	if row.id!=E04_ID or s>=20.5 or u>=-3.16:return super._batch_y(row,s,u,span)
	var a:=absf(u)
	var edge:=_batch_center(row,s).y-_n02_crown_at(3.)
	var apron:=_p71_apron(s)
	var y:=edge+N02_UPSTAND_M+(minf(a,apron)-3.-N02_KERB_M)*N02_SUPELEV
	var cut:=_p71_cut(s)
	y=lerpf(y,macro_y(_batch_xz(row,s,-cut)),clampf(inverse_lerp(apron,cut,a),0.,1.))
	if s<span.x:y=lerpf(y,macro_y(_batch_xz(row,s,u)),smoothstep(0.,N02_CAP_M,span.x-s))
	return y

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=E04_ID:return super._batch_stations(row,span)
	var out:Array[float]=[]
	for k in range(ceili((span.x-N02_CAP_M)*4.),82):out.append(k/4.)
	var old:=row.duplicate(false)
	old.id="E04Lower"
	for s:float in super._batch_stations(old,E04_OLD):
		if s>=20.5:out.append(s)
	return out

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if row.id!=E04_ID:return super._batch_build(row,span)
	if row.road!="E04" or row.section!="left" or not is_equal_approx(float(row.width_m),6.) or span!=E04_SPAN:return {}
	var pieces:Dictionary={}
	for name:String in P75_REGIONS:pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var cuts:Array[Dictionary]=[]
	var st:=_batch_stations(row,span)
	var piece_ids:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,st.size()):
		var a:=st[i-1];var b:=st[i]
		var x0:Array[float]=[-_p71_cut(a),-_p71_apron(a),-3.16,-3.029,-3.,-1.5,-.24,0.,.24,1.5,3.,3.029,3.16,row.left_pave_m,row.left_cut_m]
		var x1:Array[float]=[-_p71_cut(b),-_p71_apron(b),-3.16,-3.029,-3.,-1.5,-.24,0.,.24,1.5,3.,3.029,3.16,row.left_pave_m,row.left_cut_m]
		var verts:Array=[_batch_xyz(row,a,x0[-1],span),_batch_xyz(row,a,x0[0],span),
			_batch_xyz(row,b,x1[0],span),_batch_xyz(row,b,x1[-1],span)]
		if not _is_convex(verts):
			verts.reverse()
			if not _is_convex(verts):return {}
		var points:=PackedVector2Array()
		for v:Vector3 in verts:points.append(Vector2(v.x,v.z))
		var bounds:=_poly_box(verts)
		if not _batch_cut_clear("E04",bounds,points):return {}
		cuts.append({"verts":verts,"bounds":bounds})
		for j in range(x0.size()-1):
			var part:Dictionary=pieces[P75_REGIONS[7 if a<span.x or b>span.y else piece_ids[j]]]
			var p:=_batch_xyz(row,a,x0[j],span);var q:=_batch_xyz(row,b,x1[j],span)
			var r:=_batch_xyz(row,b,x1[j+1],span);var z:=_batch_xyz(row,a,x0[j+1],span)
			var pa:=Vector2(a,x0[j]);var pb:=Vector2(b,x1[j]);var pc:=Vector2(b,x1[j+1]);var pd:=Vector2(a,x0[j+1])
			if (r-p).cross(q-p).y>0.:
				part.faces.append_array([p,q,r,p,r,z]);part.coords.append_array([pa,pb,pc,pa,pc,pd])
			else:
				part.faces.append_array([p,r,q,p,z,r]);part.coords.append_array([pa,pc,pb,pa,pd,pc])
	return {"cuts":cuts,"parts":pieces}
