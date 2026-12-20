extends "res://tests/shipout_miter_gate.gd"

var swept_stops := 0
var traverses: Array = []
var panel_restored := false
var base_ready := false

func report(full: bool) -> void:
	if not full or not errors.is_empty() or base_ready:
		finish()
		return
	base_ready = true
	traverse.call_deferred()

func traverse() -> void:
	var m: Node3D = root.get_child(root.get_child_count()-1).get_node("ShipOutMiter")
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .22
	capsule.height = 1.5
	collision.shape = capsule
	body.add_child(collision)
	m.add_child(body)
	var inner: Array[StaticBody3D] = [m.old[0].caps[1],m.old[1].caps[0]]
	var outer: Array[StaticBody3D] = [m.old[0].caps[0],m.old[1].caps[1]]
	var omitted: Array[RID] = [inner[0].get_rid(),inner[1].get_rid(),outer[0].get_rid(),outer[1].get_rid()]
	await physics_frame
	for phase in range(2):
		for i in range(2):
			var walk: Node3D = m.old[i]
			var s: float = walk.limits().x+.22 if i == 0 else walk.limits().y-.22
			var toward := -1. if i == 0 else 1.
			for u:float in [-.90,0.,.90]:
				var from := world_point(walk.point_at(s-toward*.82,u), walk.top_y(s,u)+.83)
				var target := world_point(walk.point_at(s+toward*.40,u), from.y)
				body.global_position = from
				var hit := body.move_and_collide(target-from,true,.001,true)
				var ok := hit != null and hit.get_collider()==outer[i]
				ck(ok,["outer swept capsule reaches original panel",phase,i,u])
				swept_stops+=int(ok)
		if not errors.is_empty():
			break
		if phase==0:
			for cap in inner: cap.collision_layer=0
			await physics_frame
	if errors.is_empty():
		for reverse in [false,true]:
			var pts: PackedVector3Array = []
			for i in [0,1]:
				var walk: Node3D=m.old[i]
				var s: float=walk.limits().y if i==0 else walk.limits().x
				var far := s-1.2 if i==0 else s+1.2
				if i==0:
					pts.append(world_point(walk.point_at(far,0.),walk.top_y(far,0.)))
					for row in m.stations: pts.append(row[4])
				else:
					pts.append(world_point(walk.point_at(far,0.),walk.top_y(far,0.)))
			if reverse: pts.reverse()
			body.global_position=pts[0]+Vector3.UP*.759
			await physics_frame
			var support_ticks:=0
			var obstruction_ticks:=0
			var max_error:=0.
			for i in range(1,pts.size()):
				var a:=pts[i-1]
				var b:=pts[i]
				var count:=ceili(a.distance_to(b)/.028)
				for j in range(1,count+1):
					var p:=a.lerp(b,float(j)/count)
					var motion := p+Vector3.UP*.759-body.global_position
					var h := body.move_and_collide(motion,false,.001,true)
					if h != null: obstruction_ticks+=1
					var q := vertical(body.global_position-Vector3.UP*.759,omitted)
					if not q.is_empty() and q.collider in [m.old[0].pavement_body,m.old[1].pavement_body,m.infill]:
						support_ticks+=1
						max_error=maxf(max_error,absf(q.position.y-(body.global_position.y-.759)))
					else: ck(false,["designated physical support lost",reverse,i,j])
					await physics_frame
			ck(obstruction_ticks==0 and body.global_position.distance_to(pts[-1]+Vector3.UP*.759)<.01,["capsule traversed",reverse])
			ck(max_error<.003,["support error below 3 mm",reverse,max_error])
			traverses.append({"reverse":reverse,"support_ticks":support_ticks,"obstruction_ticks":obstruction_ticks,"max_support_error_mm":max_error*1000.})
	for cap in inner: cap.collision_layer=1
	await physics_frame
	panel_restored=inner[0].collision_layer==1 and inner[1].collision_layer==1
	finish()

func finish() -> void:
	print("SHIPOUT_TRAVERSE "+JSON.stringify({"checks":checks,"errors":errors,"outer_swept_stops":swept_stops,"retained_road_caps":retained_road_caps,"traverses":traverses,"restored_inner_panels":panel_restored,"scope":"guided capsule geometry witness, not stock rider"}))
	quit(int(not errors.is_empty()))
