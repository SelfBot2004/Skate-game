extends SceneTree
const KERNEL = preload("res://tools/breakwater_qa/n02_inboard_kerb_kernel.gd")

func _initialize()->void:
	var t:=KERNEL.new()
	t.grid=t.load_json(t.TERRAIN).grid
	var traffic:Dictionary=t.load_json(t.P75_TRAFFIC)
	t._batch_load_guards(traffic)
	var source:Dictionary={}
	var profile:Array=[]
	for r:Dictionary in traffic.roads:
		if r.road=="N02":source=r
	for row:Dictionary in t.load_json(t.TERRAIN).road_profiles:
		if row.id=="N02":profile=row.stations_m_x_z_y
	for row:Dictionary in t.load_json(t.OVERLAY).terrain_profile_overrides:
		if row.id=="N02":profile=row.stations_m_x_z_y
	var row:Dictionary={"id":t.N02_INBOARD_ID,"road":"N02","profile":profile,"width_m":source.width_m,"left_pave_m":3.81,"right_pave_m":5.61,"left_cut_m":3.81,"right_cut_m":6.26}
	var raw:=t._batch_build(row,t.N02_INBOARD_SPAN)
	if raw.is_empty():
		push_error("N02 exact native constructor withheld the whole candidate")
		t.free()
		quit(1)
		return
	var parts:Dictionary={}
	for k:String in raw.parts:
		var f:PackedVector3Array=raw.parts[k].faces
		parts[k]=[]
		for i in range(0,f.size(),3):
			parts[k].append([xyz(f[i]),xyz(f[i+1]),xyz(f[i+2])])
	var cuts:Array=[]
	for c:Dictionary in raw.cuts:
		var cut:Array=[]
		for p:Vector3 in c.verts:cut.append(xyz(p))
		cuts.append(cut)
	var exact:Array=[]
	for c:Array in raw.literal_band_cuts:
		var row_xz:Array=[]
		for v:Vector3 in c:row_xz.append(xyz(v))
		exact.append(row_xz)
	var retained:Dictionary={"source_surface":"published terrain grid compact; not mounted original owner","parts":parts,"cuts":cuts,"literal_band_cuts":exact,
		"removed_zero_placeholder_faces":raw.zero_placeholder_faces_removed,"positive_cut_m":row.left_cut_m}
	print("N02_INBOARD_EMIT ",JSON.stringify(retained,"",true,true))
	t.free()
	quit()
func xyz(p:Vector3)->Array:
	return [p.x,p.y,p.z]
