extends SceneTree
const SCENE := "res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn"

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var packed:=load(SCENE) as PackedScene
	if packed==null:quit(2);return
	var root_scene:=packed.instantiate() as Node3D
	root.add_child(root_scene)
	for i in 11:await physics_frame
	var kit:=root_scene.get_node_or_null("N02EastHeldLamp")
	var t:=root_scene.get_node("R74Terrain")
	if kit==null or not bool(kit.get("installed")) or not bool(t.get("n02_east_installed")):
		printerr("Expected exact surveyed lamp and road geometry")
		quit(2)
		return
	var items:Array=kit.get("assets")
	if items.size()!=1:quit(2);return
	var sample: Dictionary = items[0]
	var lamp:=kit.get_node_or_null("L_N02_11") as StaticBody3D
	var ok := lamp!=null and items.size()==1 and float(sample.road_reserve_margin_m)>=.27
	ok = ok and absf(lamp.global_position.x-5.35)<.00003 and absf(lamp.global_position.z-147.6)<.00003
	ok = ok and kit.find_children("*","Light3D",true,false).is_empty()
	var hits:=0
	var checks:=0
	var state:=root_scene.get_world_3d().direct_space_state
	var body: RID=lamp.get_rid()
	for dh:float in [.30,1.25,7.68]:
		var center:=lamp.global_position+Vector3.UP*dh
		var strike:=state.intersect_ray(PhysicsRayQueryParameters3D.create(center-Vector3.RIGHT*.32,center+Vector3.RIGHT*.32))
		if not strike.is_empty() and strike.collider==lamp:hits+=1
	ok=ok and hits==3
	for p:float in [311.5,312.5,313.5,314.5,315.,315.5,316.5,317.5,318.5]:
		var n:Vector2=t.n02_right_at(p)
		var c:Vector3=t.n02_center_at(p)
		for u: float in [-5.52,-4.9,-3.40,-2.5,0.,2.5,3.4,4.9,5.52]:
			var xz:=Vector2(c.x,c.z)+n*u
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,c.y+2.,xz.y),Vector3(xz.x,c.y-.65,xz.y),1)
			var a:=state.intersect_ray(ray)
			ray.exclude=[body]
			var b:=state.intersect_ray(ray)
			ok=ok and not a.is_empty() and not b.is_empty() and a.collider==b.collider and a.position==b.position and a.normal==b.normal
			checks+=1
	print("N02_EAST_LAMP ", JSON.stringify({"passed":ok,"clear_m":sample.road_reserve_margin_m,"three_pole_contacts":hits,"exact_surface_pairs":checks,"lamp_count":1,"dark":true}))
	quit(0 if ok else 1)
