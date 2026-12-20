extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Opt-in kernel only: no allowed road list, scene or existing cap change.
const N02_INBOARD_ID := "N02InboardKerbS36875"
const N02_INBOARD_SPAN := Vector2(368.75,372.75)
const BACK := "InboardKerbBack"

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if row.id!=N02_INBOARD_ID:
		return super._batch_build(row,span)
	if row.road!="N02" or span!=N02_INBOARD_SPAN or not is_equal_approx(row.width_m,7.3):
		return {}
	var w:=_batch_half(row)
	if not is_equal_approx(row.left_cut_m,w+N02_KERB_M) or not is_equal_approx(row.left_pave_m,row.left_cut_m):
		return {}
	var out:=super._batch_build(row,span)
	if out.is_empty(): return out
	var removed:=0
	var literal_band_cuts:Array=[]
	# With zero +side paved shoulder/feather, the generic kernel emits
	# coincident placeholder bands. Remove only genuinely zero 3-D areas.
	for name:String in out.parts:
		var item:Dictionary=out.parts[name]
		var faces:=PackedVector3Array()
		var uv:=PackedVector2Array()
		if item.faces.size()%6!=0:return {}
		for j in range(0,item.faces.size(),6):
			var a:Vector3=item.faces[j];var b:Vector3=item.faces[j+1];var c:Vector3=item.faces[j+2]
			if (b-a).cross(c-a)==Vector3.ZERO:continue
			if a!=item.faces[j+3]:return {}
			var d:Vector3=item.faces[j+4];var e:Vector3=item.faces[j+5]
			var corners:Array=[a,b,c,e] if c==d else [a,d,b,c]
			if c!=d and b!=e:return {}
			if not _is_convex(corners):
				corners.reverse()
				if not _is_convex(corners):return {}
			literal_band_cuts.append(corners)
		for i in range(0,item.faces.size(),3):
			var a:Vector3=item.faces[i]
			var b:Vector3=item.faces[i+1]
			var c:Vector3=item.faces[i+2]
			if (b-a).cross(c-a)==Vector3.ZERO:
				removed+=1
				continue
			faces.append_array([a,b,c])
			uv.append_array([item.coords[i],item.coords[i+1],item.coords[i+2]])
		item.faces=faces
		item.coords=uv
	out.parts[BACK]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var back:Dictionary=out.parts[BACK]
	var rows:=_batch_stations(row,span)
	for i in range(1,rows.size()):
		var s:=rows[i-1];var t:=rows[i]
		var edge:=w+N02_KERB_M
		var a:=_batch_xyz(row,s,edge,span)
		var b:=_batch_xyz(row,t,edge,span)
		var c:=Vector3(a.x,macro_y(Vector2(a.x,a.z)),a.z)
		var d:=Vector3(b.x,macro_y(Vector2(b.x,b.z)),b.z)
		if a.y<c.y or b.y<d.y:
			return {}
		if a!=c:_append_back(back,[a,c,b],s,t,edge)
		if b!=d:_append_back(back,[c,d,b],s,t,edge)
	out["zero_placeholder_faces_removed"]=removed
	out["literal_band_cuts"]=literal_band_cuts
	return out

func _append_back(back:Dictionary,f:Array,s:float,t:float,u:float)->void:
	var a:Vector3=f[0];var b:Vector3=f[1];var c:Vector3=f[2]
	if (b-a).cross(c-a)==Vector3.ZERO:return
	back.faces.append_array(f)
	back.coords.append_array([Vector2(s,u),Vector2(s,u),Vector2(t,u)])
