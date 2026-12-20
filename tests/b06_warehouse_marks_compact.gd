extends SceneTree
const Arch=preload("res://examples/breakwater_r74/architecture/Architecture.tscn")
const Marks=preload("res://examples/breakwater_r74/central_warehouse_marks/WarehouseMarks.tscn")
var errs:Array[String]=[]
var checks:=0

func _initialize()->void:
	run.call_deferred()

func ck(b:bool,s:String)->void:
	checks+=1
	if not b:errs.append(s)

func shot(a:Vector3,b:Vector3)->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))

func run()->void:
	var arch:=Arch.instantiate()
	arch.finish_staff_and_rail_facades=false
	root.add_child(arch)
	for i in 3:await physics_frame
	var b:=arch.get_node("B06") as Node3D
	var rays:Array=[]
	for sign_x:float in [-216.,-211.,-202.,-193.,-184.,-175.,-166.]:
		for h:float in [1.3,4.65,6.28]:
			rays.append([Vector3(sign_x,b.position.y+h,90.),Vector3(sign_x,b.position.y+h,80.)])
			rays.append([Vector3(sign_x,b.position.y+h,35.),Vector3(sign_x,b.position.y+h,44.)])
	rays.append([Vector3(-155.,b.position.y+1.2,62.),Vector3(-161.,b.position.y+1.2,62.)])
	var held:Array=[]
	for l:Array in rays:
		var h:=shot(l[0],l[1])
		ck(not h.is_empty(),"original closed wall or door supported")
		held.append(h)
	ck(not held[-1].is_empty() and held[-1].collider.name=="ClosedPreviewDoor","actual east door closed")
	var obj:=Marks.instantiate()
	root.add_child(obj)
	for i in 3:await physics_frame
	ck(obj.applied and obj.witnesses.size()==7,"actual B06 record accepted, seven installed plates")
	ck(obj.find_children("*","CollisionObject3D",true,false).is_empty(),"adds no collision owner or obstacle")
	for i in rays.size():
		var l:Array=rays[i]
		ck(shot(l[0],l[1])==held[i],"exact prior collision signature")
	var min_height:=99.
	for row:Dictionary in obj.witnesses:
		ck(row.along_m[0]>-221. and row.along_m[1]<-158.,"actual shell attachment")
		ck(row.heights_m[0]>b.position.y+4.3 and row.heights_m[1]<b.position.y+9.54,"above old bays and below eaves")
		ck(row.outward_depth_m<.045,"under 45mm visual projection")
		min_height=minf(min_height,row.heights_m[0]-b.position.y)
	# Reject a translated opt-in module rather than floating plates in a route.
	var wrong:=Marks.instantiate() as Node3D
	wrong.position.x=1.
	root.add_child(wrong)
	for i in 3:await physics_frame
	ck(not wrong.get("applied") and wrong.get_child_count()==0,"invalid root transform refused")
	print("B06_MARKS "+JSON.stringify({"scope":"compact actual architecture no terrain or route opening","checks":checks,
		"errors":errs,"retained_wall_and_door_rays":rays.size(),"sign_count":obj.witnesses.size(),
		"min_clearance_above_building_floor_m":min_height,"placements":obj.witnesses}))
	quit(int(not errs.is_empty()))
