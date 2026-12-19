extends SceneTree

const Look := preload("res://examples/breakwater_r74/weigh_art/B10Y08Finish.tscn")
const ScenePath := "res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn"
var errors: Array[String]=[]
var checks:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok: errors.append(what)

func all_shapes(scene:Node3D,except:Node3D=null)->Array:
	var out:Array=[]
	for c:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if except!=null and except.is_ancestor_of(c): continue
		out.append([str(c.get_path()),c.shape.get_instance_id() if c.shape else 0,c.global_transform,c.disabled])
	return out

func trace(s:Node3D,except:Array[RID])->Array:
	var out:Array=[]
	var physics:=s.get_world_3d().direct_space_state
	for i in range(38):
		for j in range(26):
			var x:=lerpf(-181.2,-157.7,float(i)/37.)
			var z:=lerpf(151.8,164.3,float(j)/25.)
			var p:=Vector3(x,5,z)
			var h:=physics.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*8.,1,except))
			out.append([str(h.collider.get_path()),h.position,h.normal] if not h.is_empty() else [])
	for z:float in [155.7,156.22,156.56,157.,157.43,157.88,158.55,160.10,161.17]:
		var p:=Vector3(-183.85,1.58,z)
		var h:=physics.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.RIGHT*1.95,1,except))
		out.append([str(h.collider.get_path()),h.position,h.normal] if not h.is_empty() else [])
	return out

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if not args.is_empty() else ScenePath
	var packed:=load(path) as PackedScene
	if packed==null: print(JSON.stringify({"errors":["missing native B10/Y08 follow-up"]})); quit(1); return
	var site:=packed.instantiate() as Node3D
	root.add_child(site)
	for i in 12: await physics_frame
	var current:=site.get_node_or_null("B10Y08Finish")
	if current:
		site.remove_child(current)
		current.queue_free()
		for i in 2: await physics_frame
	var office:=site.get_node_or_null("R71Architecture/B10")
	var hold:=site.get_node_or_null("Y08ClosedYardHolds")
	check(hold!=null and hold.get("ready_held") and hold.get("installed").size()==4,"four real inherited closures before styling")
	check(office!=null,"existing B10 shell")
	var before:=trace(site,[])
	var known:=all_shapes(site)
	var finish:=Look.instantiate()
	site.add_child(finish)
	for i in 12: await physics_frame
	check(finish.installed and finish.disabled_lamps==3,"one isolated imported mast, three dark lenses")
	check(finish.wall_count>=6,"B10 exact shell materials replaced")
	var mast:=finish.get_node_or_null("Y08IsolatedProcessMast") as StaticBody3D
	if mast==null:
		print(JSON.stringify({"checks":checks,"errors":errors,"scope":path})); quit(1); return
	var setback:Rect2=mast.get_meta("yard_art_bounds")
	check(setback.position.y>161.20 and setback.end.y<163.20 and setback.position.x>-161.4 and setback.end.x<-159.0,"mast fixed outside drive/stop reserve")
	var after:=trace(site,[mast.get_rid()])
	check(before==after,"all existing terrain, approach and facade contacts exact A/B")
	check(known==all_shapes(site,finish),"all existing project collider records unchanged")
	check(all_shapes(site).size()==known.size()+1,"only one protected local blocker")
	for node:MeshInstance3D in mast.find_children("lamp_*","MeshInstance3D",true,false):
		check(node.material_override!=null and not node.material_override.emission_enabled,"no luminous signal")
	for p:Vector3 in [mast.global_position+Vector3(0,4.0,0),mast.global_position+Vector3(.12,4.0,.08)]:
		var r:=site.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*6.,1))
		check(not r.is_empty() and r.collider==mast,"physical reserve correlates with dropped prop")
	var lo:=INF
	var hi:=-INF
	for z:float in [157.1,157.9,158.6,159.3,160.1]:
		for i in range(33):
			var x:=lerpf(-180.4,-158.6,float(i)/32.)
			var p:=Vector3(x,5,z)
			var r:=site.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*7.,1))
			check(not r.is_empty() and r.collider!=mast,"protected rolling lane and prior stop area unchanged")
			if r.is_empty(): continue
			lo=minf(lo,r.position.y);hi=maxf(hi,r.position.y)
	print(JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,8),"kept_ray_count":before.size(),"existing_shapes":known.size(),"isolated_lamps":finish.disabled_lamps,"finished_meshes":finish.wall_count,"art_bounds_xz":[setback.position.x,setback.position.y,setback.end.x,setback.end.y],"protected_road_surface_range_m":[lo,hi]}))
	quit(0 if errors.is_empty() else 1)
