extends SceneTree
## Native shape/grade audit only: no added crossing or traffic release.
const PREVIEW:="res://examples/breakwater_r74/j19_connection/BreakwaterJ19EastJoinQA.tscn"
const OFFSETS:=[3.675,3.8,4.0,4.2,4.4,4.6,4.8,5.0,5.2,5.4,5.435]
const DEPTHS:=[-1.6,-1.3,-1.0,-.8,-.55,-.35,-.2,-.10,-.03,-.008,.008,.03,.10,.2,.35,.55,.8,1.0,1.3,1.6,1.9]
const CLEAR_RADIUS:=.25
const MAX_RESULT_ERRORS:=32
var assertions:=0
var failed:=0
var errors:Array[String]=[]
func _initialize()->void: run.call_deferred()
func need(ok:bool,name:String)->void:
	assertions+=1
	if ok:return
	failed+=1
	if errors.size()<MAX_RESULT_ERRORS: errors.append(name)
func ray(world:PhysicsDirectSpaceState3D,p:Vector2,exclude:Array[RID]=[])->Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,6.,p.y),Vector3(p.x,-2.,p.y),1,exclude))
func capsule_clear(world:PhysicsDirectSpaceState3D,at:Vector3,form:CapsuleShape3D)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	q.shape=form
	q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(form.height*.5+.045))
	return world.intersect_shape(q,1).is_empty()
func mask_cast(world:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3)->Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
func run()->void:
	var scene:=load(PREVIEW).instantiate() as Node3D
	print("J19_FOOTWAY_LOADING")
	root.add_child(scene)
	for i in 15:await physics_frame
	var terrain:=scene.get_node("R74Terrain")
	if terrain.get("j19_ready")!=true or terrain.get("east_join_accepted")!=true:
		print("J19_FOOTWAY_GATE ",JSON.stringify({"status":"NATIVE_SHAPE_NOT_READY","failure_count":1,"errors":[terrain.get("j19_reason")]}))
		quit(1)
		return
	print("J19_FOOTWAY_READY")
	var port:Dictionary=terrain.j19_portals.east
	var center:=Vector2(port.xz[0],port.xz[1])
	var side:=Vector2(port.right_xz[0],port.right_xz[1])
	var inside:=Vector2(port.inward_xz[0],port.inward_xz[1])
	var world:=scene.get_world_3d().direct_space_state
	var e05caps=scene.get_node("E05WestHolds")
	var localcaps=scene.get_node("J19PadHolds")
	need(e05caps.installed.size()==1 and e05caps.installed.has("E05Section01EndHold"),"existing E05 far cap retained")
	need(localcaps.installed.size()==2 and localcaps.installed.has("J19NorthPadHold") and localcaps.installed.has("J19SouthPadHold"),"both E03 arms remain capped")
	need(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one underlying terrain owner")
	var fit:=CapsuleShape3D.new()
	fit.radius=CLEAR_RADIUS
	fit.height=1.78
	var n_floor:=0
	var n_no_duplicate:=0
	var n_capsules:=0
	var n_curb_pairs:=0
	var n_custom_walk_sweeps:=0
	var reports:={}
	for sign_side:float in [-1.,1.]:
		var grid:=[]
		var kerb_min:=INF
		var kerb_max:=0.
		var joint_delta:=0.
		var run_grade:=0.
		var cross_grade:=0.
		for d:float in DEPTHS:
			var spine:=center+inside*d
			var row:Array[float]=[]
			for u:float in OFFSETS:
				var p:=spine+side*(sign_side*u)
				var h:=ray(world,p)
				n_floor+=1
				if h.is_empty():
					need(false,"missing walk support at "+str([sign_side,d,u]))
					row.append(NAN)
					continue
				var name:=str(scene.get_path_to(h.collider))
				need(name.begins_with("R74Terrain/"+("E05West" if d<0. else "J19Pad")) and name.ends_with("Footway/Collision"),
					"walk support is not exact footway owner "+str([sign_side,d,u])+" "+name)
				var excludes:Array[RID]=[h.collider.get_rid()]
				var beneath:=ray(world,p,excludes)
				need(beneath.is_empty(),"stacked floor under walk at "+str([sign_side,d,u]))
				n_no_duplicate+=int(beneath.is_empty())
				row.append(h.position.y)
			grid.append(row)
			for u:float in [3.98,4.25,4.56,4.87,5.13]:
				var p:=spine+side*(sign_side*u)
				var h:=ray(world,p)
				if h.is_empty():continue
				need(capsule_clear(world,h.position,fit),"pedestrian head/shoulder space at "+str([sign_side,d,u]))
				n_capsules+=1
			var on_road:=ray(world,spine+side*(sign_side*3.43))
			var on_kerb:=ray(world,spine+side*(sign_side*3.595))
			if not on_road.is_empty() and not on_kerb.is_empty():
				var rise:float=on_kerb.position.y-on_road.position.y
				kerb_min=minf(kerb_min,rise)
				kerb_max=maxf(kerb_max,rise)
				# J19 is not a designated crossing: retain a positive
				# segregation edge rather than fabricate tactile or a ramp.
				need(rise>.085 and rise<.141,"lost/oversized ordinary kerb at "+str([sign_side,d,rise]))
				n_curb_pairs+=1
			for i in range(1,row.size()):
				if is_finite(row[i]) and is_finite(row[i-1]):
					cross_grade=maxf(cross_grade,100.*absf(row[i]-row[i-1])/float(OFFSETS[i]-OFFSETS[i-1]))
		for i in range(1,grid.size()):
			var step:float=DEPTHS[i]-DEPTHS[i-1]
			for j in grid[i].size():
				if not is_finite(grid[i][j]) or not is_finite(grid[i-1][j]):continue
				var dy:float=absf(grid[i][j]-grid[i-1][j])
				if DEPTHS[i]>0 and DEPTHS[i-1]<0:
					joint_delta=maxf(dy,joint_delta)
				run_grade=maxf(run_grade,100.*dy/step)
		need(joint_delta<.0015,"walk seam jump >1.5mm over 16mm bracket")
		need(run_grade<6.,"localized longitudinal grade unexpectedly steep")
		need(cross_grade<6.,"localized crossfall unexpectedly steep")
		# Two directional chest-height travel rays through each footway
		# half establish there is no hidden cross-corridor cap or obstacle.
		for u:float in [4.,4.56,5.08]:
			var a:=center+side*(sign_side*u)-inside*1.40
			var b:=center+side*(sign_side*u)+inside*1.70
			var from:=Vector3(a.x,1.68,a.y)
			var to:=Vector3(b.x,1.68,b.y)
			need(mask_cast(world,from,to).is_empty() and mask_cast(world,to,from).is_empty(),"continuous footway approach clearance")
			n_custom_walk_sweeps+=2
		reports["negative" if sign_side<0. else "positive"]={"nominal_width_m":1.8,"supported_lateral_core_m":1.76,
			"seam_16mm_height_delta_mm":1000.*joint_delta,"max_longitudinal_percent_sampled":run_grade,"max_crossfall_percent_sampled":cross_grade,
			"kerb_upstand_min_mm":1000.*kerb_min,"kerb_upstand_max_mm":1000.*kerb_max}
	print("J19_FOOTWAY_GATE ",JSON.stringify({"status":"NATIVE_WALKWAY_SEAM_QA_ONLY_NO_CROSSING","assertions":assertions,
		"failure_count":failed,"errors":errors,"footway_floor_rays":n_floor,"single_support_rays":n_no_duplicate,
		"pedestrian_clearance_capsules":n_capsules,"kerb_pairs":n_curb_pairs,"bidirectional_walk_rays":n_custom_walk_sweeps,
		"sides":reports,"asphalt_source_sha256":FileAccess.get_sha256("res://examples/breakwater_r74/j19_connection/j19-east-joined-surface.json")}))
	quit(int(failed>0))
