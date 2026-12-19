extends SceneTree
const Stop := preload("res://examples/breakwater_r74/p75_assets/P75OrdinaryBayStops.tscn")
const DEFAULT := "res://examples/breakwater_r74/BreakwaterR74P75QA.tscn"
var checks:=0
var fails:Array[String]=[]
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok: fails.append(label)
func rays(point:Array[Vector2],scene:Node3D,except:Array[RID])->Array:
	var out: Array=[]
	var physics:=scene.get_world_3d().direct_space_state
	for p in point:
		var q:=Vector3(p.x,4.,p.y)
		var hit:=physics.intersect_ray(PhysicsRayQueryParameters3D.create(q,q-Vector3.UP*6.,1,except))
		out.append([] if hit.is_empty() else [str(hit.collider.get_path()),hit.position,hit.normal])
	return out
func shape_list(n:Node3D,exclude:Node3D=null)->Array:
	var out:Array=[]
	for o:CollisionShape3D in n.find_children("*","CollisionShape3D",true,false):
		if exclude!=null and exclude.is_ancestor_of(o):continue
		out.append([str(o.get_path()),o.shape.get_instance_id(),o.global_transform,o.disabled])
	return out

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var src:=args[0] if args.size() else DEFAULT
	var scene:Node3D=(load(src) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 12: await physics_frame
	var original:=scene.find_child("P75OrdinaryBayStops",true,false)
	if original:
		original.get_parent().remove_child(original); original.queue_free()
		for i in 3: await physics_frame
	var art:=Stop.instantiate()
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(art.PLAN))
	var rp:PackedVector2Array=art._find_poly(data,"P75-REAR")
	var acc:PackedVector2Array=art._find_poly(data,"P75-05")
	var allp:PackedVector2Array=art._find_poly(data,"P75")
	var coordinate: Array[Vector2]=[]
	var protected: Array[Vector2]=[]
	for i in range(41):
		for j in range(33):
			var a:=allp[1].lerp(allp[2],lerpf(.002,.998,float(i)/40.))
			var b:=allp[0].lerp(allp[3],lerpf(.002,.998,float(i)/40.))
			var point:=a.lerp(b,lerpf(.002,.998,float(j)/32.))
			coordinate.append(point)
			if Geometry2D.is_point_in_polygon(point,rp) or Geometry2D.is_point_in_polygon(point,acc):
				protected.append(point)
	var before:=rays(coordinate,scene,[])
	var guard:=rays(protected,scene,[])
	var pre:=shape_list(scene)
	scene.add_child(art)
	for i in 4: await physics_frame
	check(art.installed and art.supports==4 and art.min_rear_gap>=1.10,"four held ordinary bays only with measured strip margin")
	if not art.installed:
		print(JSON.stringify({"checks":checks,"failed":fails,"scene":src}));quit(1);return
	var except:Array[RID]=[]
	var locations: Array[Vector2]=[]
	for block:StaticBody3D in art.get_children():
		except.append(block.get_rid())
		locations.append(Vector2(block.global_position.x,block.global_position.z))
	check(shape_list(scene,art)==pre and shape_list(scene).size()==pre.size()+4,"exact native shape identity except four held parking stops")
	check(rays(coordinate,scene,except)==before,"all dense existing bay/aisle/rear floor rays exact")
	check(rays(protected,scene,[])==guard,"rear strip and accessible reservation physically unchanged without exclusions")
	check(rays(locations,scene,[]).all(func(h):return not h.is_empty() and "WheelStop" in h[0]),"all four local supports test as real collisions")
	var models:=0
	for o: StaticBody3D in art.get_children():
		var box:CollisionShape3D=o.get_child(0)
		var size:Vector3=box.shape.size
		for m:MeshInstance3D in o.find_children("*","MeshInstance3D",true,false):
			models+=1
			for corner in 8:
				var d:=box.to_local(m.to_global(m.get_aabb().get_endpoint(corner))).abs()
				check(d.x<=size.x*.5+.0001 and d.y<=size.y*.5+.0001 and d.z<=size.z*.5+.0001,"existing hardware visibility bounded by collision")
	check(models==44,"precast bodies, reflectors and anchor heads complete")
	print(JSON.stringify({"checks":checks,"failures":fails.slice(0,8),"failure_count":fails.size(),"entire_court_ray_pairs":coordinate.size(),"unfiltered_protected_ray_pairs":protected.size(),"four_stop_mesh_parts":models,"closest_rear_strip_m":art.min_rear_gap,"unchanged_shapes":pre.size(),"scene":src}))
	quit(0 if fails.is_empty() else 1)
