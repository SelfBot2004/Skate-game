extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var t:Node=load("res://examples/breakwater_r74/west_walk/west_walk_terrain.gd").new()
	t.grid=t.load_json(t.TERRAIN).grid
	var source:Dictionary={}
	for item:Dictionary in t.load_json(t.PLAN).items:
		if item.id=="W402": source=item
	var r:Dictionary={"id":"W402LowerFootway","route":"W402","start":10.,"end":20.75,"half":1.25,"axis":[]}
	var count:=0.
	var prior:=Vector2.INF
	for v:Array in source.points:
		var pt:=Vector2(v[0],v[1])
		if prior.is_finite(): count+=pt.distance_to(prior)
		r.axis.append({"s":count,"p":pt})
		prior=pt
	var formed:Dictionary=t._walk_mesh(r)
	var pavement:Dictionary=formed.pieces.Pavement
	var original_xz:Array=[]
	for cut:Dictionary in formed.cuts:
		var poly:Array=[]
		for p:Vector3 in cut.verts:poly.append([p.x,p.z])
		original_xz.append(poly)
	var source_file:=FileAccess.open("res://docs/breakwater-docks/qa/west-footway-native-footprints.json",FileAccess.READ)
	var baseline:Dictionary=JSON.parse_string(source_file.get_as_text())
	var actual:Array=baseline.walk.W402LowerFootway.cut
	var exact := actual.size()==original_xz.size()
	if exact:
		for i in actual.size():
			for j in actual[i].size():
				if Vector2(actual[i][j][0],actual[i][j][1])!=Vector2(original_xz[i][j][0],original_xz[i][j][1]): exact=false
	var parts:Dictionary={}
	var stations:Dictionary={}
	for region:String in ["SouthTie","SouthKerb","Pavement"]:
		var data:Dictionary=formed.pieces[region]
		var info:Array=[]
		for i in range(0,data.faces.size(),3):
			var ranges:Array=[data.coords[i].x,data.coords[i+1].x,data.coords[i+2].x]
			if ranges.min()<10.0 or ranges.max()>20.75: continue
			var vertices:Array=[]
			for j in range(i,i+3):
				var xy:Vector2=data.coords[j]
				var w:Vector3=data.faces[j]
				stations[xy.x]=true
				vertices.append({"station_m":xy.x,"offset_m":xy.y,"xyz":[w.x,w.y,w.z]})
			info.append({"face_index":i/3.0,"v":vertices})
		parts[region]=info
	var knots:Array=stations.keys()
	knots.sort()
	print("W402_SIDE_OLD_SOURCE ",JSON.stringify({"actual_native_cut_matches":exact,"original_cut_quads":actual.size(),
		"station_limits_m":[10.0,20.75],"knots_m":knots,"triangles":parts}))
	t.free()
	quit(int(not exact))
