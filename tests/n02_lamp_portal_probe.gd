extends SceneTree
## Read-only source probe: retains both separate closures and all colliders.
const BASE := "res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn"
const BANDS: Array[float] = [-6.26,-5.,-3.65,-1.8,0.,1.8,3.65,5.,6.26]
const PINS: Array[float] = [279.75,280.,280.25,280.75,281.24,281.26,282.,283.,284.,285.,286.74,286.76,287.25,287.75,288.,288.25]
const LAMP := "L-N02-10"
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var m:Node3D=load(BASE).instantiate()
	root.add_child(m)
	for i in 8:await physics_frame
	var t:Node=m.get_node("R74Terrain")
	var p:Node=m.get_node("P75ApproachHolds")
	var e:Node=m.get_node("N02EastRoadHolds")
	if not(t.n02_east_installed and t.p75_road_installed and p.closed_ready and e.closed_ready):
		quit(2)
		return
	var caps:Dictionary={}
	for kit in [p,e]:
		for id in kit.installed:
			var item:Dictionary=kit.installed[id]
			var poly:Array=[]
			for v:Vector2 in item.footprint:poly.append([v.x,v.y])
			caps[id]={"station":item.station,"footprint":poly}
	var lamp := Vector2.ZERO
	for r in t.load_json(t.PLAN).items:
		if r.id==LAMP:lamp=Vector2(r.point[0],r.point[1])
	if lamp.is_zero_approx():quit(2);return
	var data:Dictionary={}
	var strips:Dictionary={}
	var space:=root.world_3d.direct_space_state
	for s in PINS:
		var row:Array=[]
		for u in BANDS:
			var xy:Vector2=t._n02_xz(s,u)
			var y:=t.n02_center_at(s).y as float
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(xy.x,y+7.,xy.y),Vector3(xy.x,y-8.,xy.y),1))
			if hit.is_empty():row.append({"u":u,"error":"missing"});continue
			row.append({"u":u,"xz":[xy.x,xy.y],"hit_y":hit.position.y,
				"owner":str(hit.collider.get_parent().name),"body":str(hit.collider.name),
				"target_hard_y":t._p75_road_surface_span(s,u,Vector2(263.,345.))})
		data[str(s)]=row
	for key:String in ["p75_east","n02_east"]:
		var records:Array=t._n02_east_cuts if key=="n02_east" else t._p75_road_cuts
		var endcuts:Array=[]
		for record in records:
			var poly:Array=[]
			var closest:=INF
			for v:Vector3 in record.verts:
				closest=minf(closest,Vector2(v.x,v.z).distance_to(lamp))
				poly.append([v.x,v.z])
			if closest<20.:endcuts.append(poly)
		strips[key]=endcuts
	print("N02_LAMP_PORTALS ",JSON.stringify({"read_only":true,"caps":caps,"lamp":[lamp.x,lamp.y],
		"columns":data,"native_edge_cut_polygons":strips}))
	quit(0)
