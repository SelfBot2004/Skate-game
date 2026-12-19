extends SceneTree
const World := preload("res://examples/breakwater_r74/BreakwaterR74PremadePass2QA.tscn")
const Dressing := preload("res://examples/breakwater_r74/freight_facades/FreightFacadeDressing.tscn")
var failed: Array[String]=[]
var count:=0

func _initialize()->void:
	run.call_deferred()

func ck(ok:bool, label:String)->void:
	count+=1
	if not ok: failed.append(label)

func cast(from:Vector3,to:Vector3,skip:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,skip))

func run()->void:
	var world:=World.instantiate()
	root.add_child(world)
	var props:=Dressing.instantiate()
	world.add_child(props)
	for i in range(8): await physics_frame
	ck(props.installed,"premade modules installed on native architecture")
	if not failed.is_empty():
		var old:=world.get_node_or_null("R71Architecture")
		print("host=",old," terrain=",world.get_node("R74Terrain").get("generated"))
		if old:
			for key:String in ["B05","B06"]:
				var b:=old.get_node(key)
				print(key,b.has_meta("source_record"),b.has_node("south/Wall"),b.get_meta("source_record")," vs ",props.TARGETS[key].bounds)
		print(JSON.stringify({"failed":failed,"models":props.data.keys()}))
		quit(1)
		return
	var widths:=0.
	var overlay_export: Array=[]
	for building:Node3D in props.get_children():
		var base:Node3D=world.get_node("R71Architecture").get_node(str(building.name))
		var data:Dictionary=base.get_meta("source_record")
		var sy:=base.global_position.y
		var bounds:Array=data.bounds
		var roof_y:=sy+float(data.roof.eaves_height_m)
		for v:MeshInstance3D in building.get_children():
			var box:=v.global_transform*v.get_aabb()
			var label:=str(v.name)
			var aid:String=v.get_meta("register")
			var face_z:=float(bounds[3]) if box.get_center().z>base.global_position.z else float(bounds[1])
			var front:=1. if face_z>base.global_position.z else -1.
			ck(v.mesh!=null and aid in ["A105","A096","A097","A098"],"authored mesh/"+label)
			ck(box.position.x>bounds[0] and box.end.x<bounds[2],"within host width/"+label)
			ck(absf(box.get_center().z-face_z)<.205,"wall-aligned/"+label)
			ck(box.end.y<roof_y+.40 and box.position.y>=sy-.001,"host elevation/"+label)
			widths=maxf(widths,maxf(absf(box.position.z-face_z),absf(box.end.z-face_z)))
			if aid in ["A105","A098"]:
				var s:StaticBody3D=v.get_child(0)
				var h:=cast(box.get_center()+Vector3(0,0,.52*front),box.get_center()-Vector3(0,0,.01*front))
				ck(not h.is_empty() and h.collider==s,"solid premade overlay/"+label)
				var w:=cast(box.get_center()+Vector3(0,0,.52*front),box.get_center()-Vector3(0,0,.20*front),[s.get_rid()])
				ck(not w.is_empty() and str(w.collider.name)=="Wall","original wall still seals load bay/"+label)
			var out_pos:=Vector3(box.get_center().x,sy+2.,face_z+front*.26)
			var pavement:=cast(out_pos,out_pos-Vector3.UP*4.)
			var above_floor:=box.position.y-float(pavement.position.y) if not pavement.is_empty() else -1.
			overlay_export.append({"tag":aid,"host":str(building.name),"bbox_xz":[box.position.x,box.position.z,box.end.x,box.end.z],
				"outside_native_ground_clearance_m":above_floor,"colliding":v.get_child_count()>0})
		var east:=base.get_node("east/ClosedPreviewDoor") as StaticBody3D
		var p:=east.global_position
		var e:=cast(p+Vector3(.8,0,0),p-Vector3(.15,0,0))
		ck(not e.is_empty() and e.collider==east,"existing east access remains locked")
	ck(props.witness.get("A105",0)==12 and props.witness.get("A098",0)==8,"closed shutters and downpipe counts")
	ck(world.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro owner")
	var out:=OS.get_environment("FREIGHT_FACADE_EXPORT")
	if not out.is_empty():
		var f:=FileAccess.open(out,FileAccess.WRITE)
		f.store_string(JSON.stringify(overlay_export))
	print("FREIGHT_FACADES_GATE "+JSON.stringify({"checks":count,"failed":failed,"counts":props.witness,
		"max_mount_projection_m":widths,"native_asset_aabbs":overlay_export.size()}))
	quit(int(not failed.is_empty()))
