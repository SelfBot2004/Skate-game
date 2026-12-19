extends "res://examples/breakwater_r74/e04_p71_approach/e04_p71_terrain.gd"
## Closed 6 m carriageway, surveyed design levels and two original outer stops.
## Miter-free local approach transition bypasses the registered footways.
const GUIDE := [[26.,0.,0.],[34.,0.,0.],[46.,66.5,-45.5],[56.,74.4,-41.],
	[65.,80.,-34.8],[74.,83.,-28.3],[84.,0.,0.],[91.,0.,0.]]

func _bend_cut(s:float)->float:
	return 3.83+1.78*(1.-smoothstep(31.,40.,s)+smoothstep(79.,86.,s))

func _bend_pave(s:float)->float:return _bend_cut(s)-.65

func _batch_center(row:Dictionary,s:float)->Vector3:
	var stock:=super._batch_center(row,s)
	if row.id!=E04_ID or s<=34. or s>=84.:return stock
	var controls:=row.duplicate(false)
	var entries:Array=[]
	for p:Array in GUIDE:
		var orig:=super._batch_center(row,p[0])
		entries.append([p[0],orig.x if p[1]==0. else p[1],orig.z if p[2]==0. else p[2],orig.y])
	controls.profile=entries
	controls.id="E04Lower"
	var fitted:=super._batch_center(controls,s)
	var w:=smoothstep(34.,44.,s)*(1.-smoothstep(74.,84.,s))
	return Vector3(lerpf(stock.x,fitted.x,w),stock.y,lerpf(stock.z,fitted.z,w))

func _batch_y(row:Dictionary,s:float,u:float,span:Vector2)->float:
	if row.id!=E04_ID or u<=3.16 or s<=31. or s>=86.:return super._batch_y(row,s,u,span)
	var edge:=_batch_center(row,s).y-_n02_crown_at(3.)
	var apron:=_bend_pave(s)
	var y:=edge+N02_UPSTAND_M+(minf(u,apron)-3.-N02_KERB_M)*N02_SUPELEV
	var cut:=_bend_cut(s)
	return lerpf(y,macro_y(_batch_xz(row,s,cut)),clampf(inverse_lerp(apron,cut,u),0.,1.))

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=E04_ID:return super._batch_stations(row,span)
	var original:=super._batch_stations(row,E04_SPAN)
	var out:Array[float]=[]
	for s:float in original:
		if s<30.5:out.append(s)
	for k in range(122,347):out.append(k/4.)
	var upper:=row.duplicate(false)
	upper.id="E04Upper"
	upper.start_m=76.5
	for s:float in super._batch_stations(upper,Vector2(76.5,92.75)):
		if s>86.5:out.append(s)
	return out

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if row.id!=E04_ID:return super._batch_build(row,span)
	if row.road!="E04" or row.section!="left" or not is_equal_approx(float(row.width_m),6.) or span!=Vector2(15.5,92.75):return {}
	var pieces:Dictionary={}
	for name:String in P75_REGIONS:pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var cuts:Array[Dictionary]=[]
	var st:=_batch_stations(row,span)
	var piece_ids:Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,st.size()):
		var a:=st[i-1];var b:=st[i]
		var x0:Array[float]=[-_p71_cut(a),-_p71_apron(a),-3.16,-3.029,-3.,-1.5,-.24,0.,.24,1.5,3.,3.029,3.16,_bend_pave(a),_bend_cut(a)]
		var x1:Array[float]=[-_p71_cut(b),-_p71_apron(b),-3.16,-3.029,-3.,-1.5,-.24,0.,.24,1.5,3.,3.029,3.16,_bend_pave(b),_bend_cut(b)]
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
