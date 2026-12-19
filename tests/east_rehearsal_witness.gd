extends SceneTree
## Read-only capture/repro coordinates; intentionally creates no Camera3D,
## rider, teleport, controller, decoration, or navigation object.
const MAP:=preload("res://examples/breakwater_r74/e02_lower_join/EastClosedRoadLinksQA.tscn")
const CUSTOMS:="E01CustomsLink"
const E02:="E02LowerJoin"
const WITNESSES:=[
	["customs_join","E01",137.00,143.25,-1.00,"previously unbuilt Customs join s140.25–146.25"],
	["quay_join","E01",147.75,152.75,1.00,"previously unbuilt quay join s151.25–154.25"],
	["quay_far_hold","E01",162.00,170.25,0.00,"actual terminal, not a through exit"],
	["e02_lower_join","E02",13.00,19.625,-.85,"E02 is an independent trial, not accessed through E01"],
	["e02_far_hold","E02",25.50,31.00,0.00,"actual terminal, not through J17"],
]
var errs:Array=[]
var checks:=0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,info:Variant)->void:
	checks+=1
	if not ok:errs.append(info)
func vec(v:Vector3)->Array:return [v.x,v.y,v.z]
func centre(t:Node,id:String,s:float)->Vector3:
	if id=="E02":return t.batch_center_at(E02,s)
	if s<=151.25:return t.batch_center_at(CUSTOMS,s)
	return t.e01_east_center_at(s)
func run()->void:
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for _i:int in 12:await physics_frame
	var t:=scene.get_node("R74Terrain")
	var world:=scene.get_world_3d().direct_space_state
	var b:=scene.get_node("RoadBatchHolds")
	var e:=scene.get_node("E01EastHolds")
	check(t.get("quay_bridge_ready")==true,"exact E01 join mounted")
	check(b.closed_ready and e.closed_ready,"all original capped fixture holds")
	var report:Array=[]
	for r:Array in WITNESSES:
		var ahead:=centre(t,r[1],r[2]+.10)-centre(t,r[1],r[2]-.10)
		var side:=Vector3(-ahead.z,0.,ahead.x).normalized()
		var source:=centre(t,r[1],r[2])+side*float(r[4])
		var floor:=world.intersect_ray(PhysicsRayQueryParameters3D.create(source+Vector3.UP*.6,source-Vector3.UP*.45,1))
		ck(not floor.is_empty() and floor.collider is StaticBody3D and "Carriageway" in str(floor.collider.get_parent().name),["native road witness origin",r[0],floor])
		if floor.is_empty():continue
		var eye:Vector3=floor.position+Vector3.UP*1.55
		var at:=centre(t,r[1],r[3])+Vector3.UP*.48
		var expected:StaticBody3D=null
		if r[0] in ["quay_far_hold","e02_far_hold"]:
			var shape:Dictionary=e.installed.get("E01Section01EndHold",{}) if r[1]=="E01" else b.installed.get(E02+"EndHold",{})
			ck(not shape.is_empty(),["reserved terminal available",r[0]])
			if not shape.is_empty():
				expected=shape.body
				var xz:Vector2=shape.xz
				at=Vector3(xz.x,shape.bottom+.66,xz.y)
		var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(eye,at,1))
		var visible:bool=hit.is_empty() if expected==null else not hit.is_empty() and hit.collider==expected
		ck(visible,["first sightline obstruction",r[0],hit.get("collider")])
		report.append({"witness":r[0],"road":r[1],"eye_station_m":r[2],"target_station_m":r[3],"eye_x_y_z_m":vec(eye),
			"target_x_y_z_m":vec(at),"suggested_fov_deg":67,"first_visibility_collider":null if hit.is_empty() else str(hit.collider.name),"scope":r[5]})
	print("EAST_REHEARSAL_WITNESS ",JSON.stringify({"checks":checks,"errors":errs,"fixture":MAP.resource_path,
		"witnesses":report,"scope":"static source witnesses, not automated travel, camera activation, elapsed playtest or release approval"}))
	quit(int(not errs.is_empty()))
func check(ok:bool,label:Variant)->void: ck(ok,label)
