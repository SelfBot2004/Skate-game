extends SceneTree
const QA:=preload("res://examples/breakwater_r74/n08_finish/N08RoadFinishQA.tscn")
const ID:="N08WestShiftApproach"
var failures:Array[String]=[]
var checks:=0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures.append(msg)
func shape_snapshot(scene:Node)->Dictionary:
	var result:Dictionary={}
	for shape:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		if shape.shape==null:continue
		var native:=shape.shape.get_rid()
		result[str(shape.get_path())]=[native,shape.global_transform,shape.disabled,hash(PhysicsServer3D.shape_get_data(native))]
	return result
func material_snapshot(scene:Node)->Dictionary:
	var result:Dictionary={}
	for mesh:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		result[str(mesh.get_path())]=[mesh.mesh,mesh.material_override,mesh.global_transform]
	return result
func rays(scene:Node3D,terrain:Node3D,requests:Array[Vector2])->Array:
	var out:Array=[]
	var world:=scene.get_world_3d().direct_space_state
	for pair:Vector2 in requests:
		var s:=pair.x
		var u:=pair.y
		var c:Vector3=terrain.batch_center_at(ID,s)
		var r:Vector2=terrain.batch_right_at(ID,s)
		var p:=Vector3(c.x+r.x*u,c.y,c.z+r.y*u)
		out.append(world.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*2.,1)))
	return out
func run()->void:
	var scene:=QA.instantiate() as Node3D
	var finish:=scene.get_node("N08RoadFinish")
	finish.defer_fixture=true
	root.add_child(scene)
	for i in 24:await physics_frame
	var terrain:=scene.get_node("R74Terrain") as Node3D
	var holds:=scene.get_node("RoadBatchHolds")
	var target:=terrain.get_node(ID+"Carriageway") as MeshInstance3D
	var initial:=target.material_override
	var before_shapes:=shape_snapshot(scene)
	var before_art:=material_snapshot(scene)
	var x:Array[Vector2]=[]
	for i:int in range(129):
		for u:float in [-3.46,-2.7,-1.83,-.31,.11,1.67,2.68,3.46]:
			x.append(Vector2(88.8+i*.50,u))
	var before:=rays(scene,terrain,x)
	var mesh_fingerprint:=hash(target.mesh.surface_get_arrays(0))
	finish.install_finish()
	for i in 2:await physics_frame
	var after:=rays(scene,terrain,x)
	var after_shapes:=shape_snapshot(scene)
	var after_art:=material_snapshot(scene)
	ck(finish.installed and target.material_override!=initial,"Assigned isolated N08 shader material: "+finish.error)
	ck(before_shapes==after_shapes and before_shapes.size()>640,"Every pre-existing physical shape and transform unchanged")
	ck(hash(target.mesh.surface_get_arrays(0))==mesh_fingerprint,"Exact native visible mesh arrays unchanged")
	ck(before_art.keys()==after_art.keys(),"No new or missing rendered geometry "+str([before_art.size(),after_art.size()]))
	var changed:Array[String]=[]
	for key:String in before_art:
		if before_art[key]!=after_art[key]:changed.append(key)
	ck(changed==[str(target.get_path())],"Only exact target road material changed")
	ck(holds.closed_ready and holds.installed.size()==80 and holds.installed.has(ID+"StartHold") and holds.installed.has(ID+"EndHold"),"80 original native stop holds retained")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Single macro ground")
	ck(terrain.batch_rejected.is_empty() and absf(terrain.stats.batch_length_m-666.)<.0001,"Unchanged hard road lengths")
	for i:int in x.size():
		ck(not before[i].is_empty() and before[i]==after[i],"Unchanged paired ray at "+str(x[i]))
	if finish.installed:
		ck(target.material_override.get_shader_parameter("repair_count")==5,"Five repair profiles bound")
	print("N08_ROAD_FINISH_GATE ",JSON.stringify({"checks":checks,"failures":failures,"shape_count_unchanged":before_shapes.size(),
		"visible_mesh_count_unchanged":before_art.size(),"paired_layer1_rays":x.size(),"material_only_changes":changed,
		"held_stops":holds.installed.size(),"updated_material_length_m":64.5,"new_road_m":0.}))
	quit(int(not failures.is_empty()))
