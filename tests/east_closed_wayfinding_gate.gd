extends "res://tests/breakwater_premade_asset_pass.gd"

const MAP:=preload("res://examples/breakwater_r74/e02_lower_join/EastClosedRoadLinksQA.tscn")
const SIGNS:=preload("res://examples/breakwater_r74/east_wayfinding/EastClosedWayfinding.tscn")

func run()->void:
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for _i:int in 12:await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.get("quay_bridge_ready")==true,"existing E01 quay join is present")
	var before:=geometry(scene)
	var marks:=SIGNS.instantiate()
	scene.add_child(marks)
	for _i:int in 8:await physics_frame
	var after:=geometry(scene)
	check(before==after,["all legacy collider shapes and poses remain exact",before.size(),after.size()])
	check(marks.find_children("*","CollisionObject3D",true,false).is_empty(),"signs create no collisions, areas or interactables")
	check(marks.signs.size()==2 and marks.rejects.is_empty(),["two supported sign panels",marks.rejects])
	check(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"existing macro ownership")
	var votes:=0
	var report:Array=[]
	var world:=scene.get_world_3d().direct_space_state
	var cap_owner:=scene.get_node_or_null("E01EastHolds")
	var cap_rays:=0
	if cap_owner!=null:
		var h:Dictionary=cap_owner.installed.get("E01Section01EndHold",{})
		check(cap_owner.closed_ready and not h.is_empty(),"E01 far guard still installed")
		if not h.is_empty():
			var axis:Vector2=h.axis
			var along:=Vector2(axis.y,-axis.x)
			for direction:float in [-1.,1.]:
				var a:Vector2=h.xz+along*direction*.35
				var b:Vector2=h.xz-along*direction*.35
				var y:float=h.bottom+.57
				var q:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),1))
				var exact:bool=not q.is_empty() and q.collider==h.body
				check(exact,["original physical far closure retained",direction])
				cap_rays+=int(exact)
	else:check(false,"missing E01 far guard owner")
	for row:Dictionary in marks.signs:
		var s:float=row.station
		var p:Vector3=row.panel.global_position
		var forward:Vector3=row.panel.global_basis.z
		var visible:=0
		for ds:float in [5.,8.,11.]:
			var start:Vector3=t.e01_east_center_at(s-ds)+Vector3.UP*1.40
			var facing:=forward.dot((start-p).normalized())
			var block:=world.intersect_ray(PhysicsRayQueryParameters3D.create(start,p,1))
			var enough:=facing>=.40
			check(enough and block.is_empty(),["clear approach sightline",s,ds,facing,block.get("collider")])
			visible+=int(enough and block.is_empty())
			votes+=1
		check(float(row.offset)-float(row.marker_half_width)>=7.5,"panel outside E01 6.26m formation")
		report.append({"station":s,"xz":[row.x,row.z],"side_offset":row.offset,"approach_eye_rays":visible,"copy":row.lettering})
	print("EAST_WAYFINDING ",JSON.stringify({"checks":checks,"errors":errors,"exact_inherited_colliders":before.size(),
		"added_collision_objects":0,"installed":report,"approach_probes":votes,"far_cap_rays":cap_rays,"scope":"separate source visual preview; no rider or release approval"}))
	quit(int(not errors.is_empty()))
