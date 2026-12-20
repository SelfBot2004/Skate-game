extends SceneTree
const A := preload("res://examples/breakwater_r74/w306_walk/w306_walk.gd")
const B := preload("res://examples/breakwater_r74/w307_walk/w307_walk.gd")
const M := preload("res://examples/breakwater_r74/shipout_miter/shipout_miter.gd")

# Native authoritative terrain generator, with the same triangular grid
# calculation as expanded_terrain_tiein.gd; not the full street host.
class NarrowTerrain extends "res://examples/breakwater_r74/terrain/breakwater_terrain.gd":
	var grid: Dictionary
	func _ready() -> void:
		grid = load_json(TERRAIN).grid
		super()
	func macro_y(at: Vector2) -> float:
		var p := (at-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)
		var ix := floori(p.x)
		var iz := floori(p.y)
		var x := p.x-ix
		var z := p.y-iz
		var rows: Array = grid.rows_z_cols_x
		var v0 = rows[iz][ix]
		var v1 = rows[iz][ix+1]
		var v2 = rows[iz+1][ix]
		var v3 = rows[iz+1][ix+1]
		return (v0+(v1-v0)*x+(v2-v0)*z) if x+z<=1. else (v3+(v2-v3)*(1.-x)+(v1-v3)*(1.-z))

var checks:=0
var errors: Array = []
var max_floor_error_mm:=0.0
var cap_hits:=0
var infill_rays:=0
var exterior_rays:=0
var seam_rays:=0
var retained_road_caps:=0


func _initialize()->void: run.call_deferred()


func ck(ok: bool, label: Variant) -> void:
	checks+=1
	if not ok: errors.append(label)


func world_point(p:Vector2,y:float)->Vector3:
	return Vector3(p.x,y,p.y)


func vertical(p:Vector3, except:Array[RID])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p+Vector3.UP*.3,p-Vector3.UP*.25,1,except))


func phase(_tag: String) -> void:
	pass


func run()->void:
	var full := OS.get_cmdline_user_args().has("--full-host")
	var host: Node3D
	if full:
		phase("before_resource_load")
		var source := load("res://examples/breakwater_r74/shipout_miter/ShipOutMiterClosedQA.tscn") as PackedScene
		phase("after_resource_load")
		if source==null:
			print("missing full scene")
			quit(1);return
		phase("before_instantiate")
		host=source.instantiate() as Node3D
	else:
		host=Node3D.new()
		var terrain:=NarrowTerrain.new()
		terrain.name="R74Terrain"
		host.add_child(terrain)
		var first:=A.new()
		first.name="W306ShipOutApproach"
		host.add_child(first)
		var last:=B.new()
		last.name="W307SouthQuayApproach"
		host.add_child(last)
		var reviewed:=M.new()
		reviewed.name="ShipOutMiter"
		host.add_child(reviewed)
	phase("before_enter_tree")
	root.add_child(host)
	phase("after_enter_tree")
	for i in range(18): await physics_frame
	phase("after_physics_warmup")
	var m:=host.get_node_or_null("ShipOutMiter")
	var terrain:=host.get_node_or_null("R74Terrain")
	ck(m!=null and m.get("installed")==true,"miter mounted: "+str(m.get("reason") if m!=null else null))
	if full:
		var holds:=host.get_node_or_null("RoadBatchHolds")
		if holds!=null: retained_road_caps=holds.installed.size()
		ck(retained_road_caps==80 and holds.get("closed_ready")==true and terrain.batch_rejected.is_empty(),"all 80 full host road caps retained")
	if not errors.is_empty():
		report(full)
		return
	var omit: Array[RID]=[]
	for approach: Node3D in m.old:
		for cap: StaticBody3D in approach.caps: omit.append(cap.get_rid())
		for i in range(2):
			var at: float=approach.limits().x+.22 if i==0 else approach.limits().y-.22
			for u:float in [-1.395,-1.14,-.55,0.,.55,1.14,1.395]:
				for direct:float in [-1.,1.]:
					for lift:float in [.30,.81]:
						var p:=world_point(approach.point_at(at+direct*.32,u),approach.top_y(at,u)+lift)
						var q:=world_point(approach.point_at(at-direct*.32,u),approach.top_y(at,u)+lift)
						var h:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p,q,1))
						var ok:bool=not h.is_empty() and h.collider==approach.caps[i]
						ck(ok,["original bilateral hold",approach.label(),at,u,direct,lift])
						cap_hits+=int(ok)
	for i in range(1,m.stations.size()):
		var a: PackedVector3Array=m.stations[i-1]
		var b: PackedVector3Array=m.stations[i]
		for j: int in [0,2,3,4,5,7]:
			var p:=a[j].lerp(a[j+1],.4).lerp(b[j].lerp(b[j+1],.4),.37)
			var h:=vertical(p,omit)
			var e:=absf(float(h.position.y)-p.y) if not h.is_empty() else INF
			ck(not h.is_empty() and h.collider==m.infill and e<.005,["unique miter deck/kerb",i,j])
			if e<INF:max_floor_error_mm=maxf(max_floor_error_mm,e*1000.)
			infill_rays+=1
		for j in [0,8]:
			var p:=a[j].lerp(b[j],.34)
			var outward:=(a[j]-a[4]).normalized()
			p+=outward*.30
			var h:=vertical(p,omit)
			ck(not h.is_empty() and h.collider.name=="MacroFormationCollision",["retained outside terrain",i,j])
			exterior_rays+=1
	for i in range(2):
		var approach: Node3D=m.old[i]
		var edge:float=approach.limits().y if i==0 else approach.limits().x
		var near:float=edge-.003 if i==0 else edge+.003
		var row: PackedVector3Array=m.stations[0 if i==0 else m.stations.size()-1]
		var adjacent: PackedVector3Array=m.stations[1 if i==0 else m.stations.size()-2]
		var exact:PackedVector3Array=m.row_at(approach,edge)
		for j in row.size():
			ck(row[j].distance_to(exact[j])<.00001,["coincident finish vertices",i,j])
		for pair: Vector2i in [Vector2i(0,1),Vector2i(2,3),Vector2i(3,4),Vector2i(4,5),Vector2i(5,6),Vector2i(7,8)]:
			var p:=row[pair.x].lerp(row[pair.y],.5)
			var q:=adjacent[pair.x].lerp(adjacent[pair.y],.5)
			var w:=p.lerp(q,.003/p.distance_to(q))
			var u:float=(M.OFFSETS[pair.x]+M.OFFSETS[pair.y])*.5
			var v:=world_point(approach.point_at(near,u),approach.top_y(near,u))
			var old:=vertical(v,omit)
			var added:=vertical(w,omit)
			ck(not old.is_empty() and not added.is_empty() and old.collider==approach.pavement_body
				and added.collider==m.infill and absf(old.position.y-added.position.y)<.003,
				["either side of physical seam",i,u])
			seam_rays+=2
	report(full)


func report(full:bool)->void:
	print("SHIPOUT_MITER "+JSON.stringify({"scope":"full_opt_in_host" if full else "native_macro_and_exact_walks_only",
		"checks":checks,"errors":errors,"cap_hits":cap_hits,"infill_support_rays":infill_rays,
		"exterior_rays":exterior_rays,"seam_rays":seam_rays,"retained_road_caps":retained_road_caps,
		"max_floor_error_mm":max_floor_error_mm}))
	quit(int(not errors.is_empty()))
