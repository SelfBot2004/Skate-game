extends "res://tests/n04_s81_combined_compact.gd"
## Isolated native recheck with exact hard-side middle pins.
func run() -> void:
	var originals := read_document("n04-va-y04-s81-wider-source-native.json")
	var source := read_document("n04-va-y04-s81-wider-lateral.json")
	var witness := read_document("n04-va-y04-s81-strict-full-exact.json")
	var low_name := "n04-va-y04-s81-lower-bypass.json" if OS.get_environment("N04_LOWER_BYPASS")=="1" else "n04-va-y04-s81-lower-corner-native-pins.json"
	var low := segment_mesh(read_document(low_name))
	var upper_data := read_document("n04-va-y04-s81-upper-corner.json")
	var high := segment_mesh(upper_data)
	for owner: String in originals.native_triangles:
		if not originals.native_triangles[owner].is_empty():
			mount_faces(owner,originals.native_triangles[owner],1)
	var design: Dictionary = source.trials[2]
	var lo: int = -1
	var hi: int = -1
	for i: int in range(design.front.size()):
		var v: float = design.front[i][2]
		if absf(v-221.148773193359)<1.e-8: lo=i
		if absf(v-222.646469116211)<1.e-8: hi=i
	assert(lo>=0 and hi>lo)
	var centre := segment_mesh(read_document("n04-va-y04-s81-strict-middle.json"))
	var all: Array = low+centre+high
	var checks:=0
	var failures: Array[String]=[]
	for tri: Array in all:
		var n: Vector3 = (vxyz(tri[1])-vxyz(tri[0])).cross(vxyz(tri[2])-vxyz(tri[0]))
		checks+=1
		if n.y==0. or n.length()==0. or Vector2(n.x,n.z).length()/absf(n.y)>.053:
			failures.append("degenerate or steep native triangle "+str(tri)+" n="+str(n))
		if n.y>0.:
			var p: Array=tri[1]
			tri[1]=tri[2]
			tri[2]=p
	draft = mount_faces("DraftSingleOwner",all,2)
	for _i: int in range(4):
		await physics_frame
	var seams: Array=[]
	var seam_controls:=0
	var max_error:=0.
	for i: int in [lo,hi]:
		var a:=vxyz(design.front[i])
		var b:=vxyz(design.back[i])
		var left:=edge_count(low if i==lo else centre,a,b)
		var right:=edge_count(centre if i==lo else high,a,b)
		checks+=2
		if left!=1 or right!=1: failures.append("shared edge is not exactly one per side")
		var here:=0
		for j: int in range(1,10):
			var target:=a.lerp(b,j*.1)
			for dz: float in [-.002,0.,.002]:
				var hit:=has_hit(Vector2(target.x,target.z+dz),2)
				checks+=1
				if hit.get("collider")!=draft:
					failures.append("missing sole owner at seam")
				else:
					var diff := absf(hit.position.y-target.y)
					max_error=maxf(max_error,diff)
					if diff>.053*absf(dz)+0.00002:
						failures.append("seam height exceeds gradient+measurement limit")
					here+=1
		seam_controls+=here
		seams.append([a.z,left,right,here])
	var p:=Vector2(witness.old_void_xz[0],witness.old_void_xz[1])
	var old:=has_hit(p,1)
	var newer:=has_hit(p,2)
	var void_diff: float=absf(newer.position.y-witness.new_middle_void_height_m) if newer.get("collider")==draft else -1.
	checks+=2
	if not old.is_empty(): failures.append("captured old void not empty")
	if void_diff<0. or void_diff>0.00002: failures.append("named old void not caught by sole draft")
	var protected_count:=0
	for item: Array in [[-79.50,222.03,"N04Arm3RightFootway"],[-80.70,222.03,"MacroFormationCollision"],
			[-79.50,221.5,"N04Arm3RightFootway"],[-80.70,221.5,"MacroFormationCollision"]]:
		var at:=Vector2(item[0],item[1])
		var h:=has_hit(at,1)
		var fresh:=has_hit(at,2)
		checks+=1
		if not h.is_empty() and h.collider.name==item[2] and fresh.is_empty(): protected_count+=1
		else: failures.append("outside support reached by draft or changed owner control")
	print("N04_S81_STRICT_COMBINED_COMPACT "+JSON.stringify({"checks":checks,"failures":failures,
		"scope":"isolated_separate_masks_not_a_weld","faces":[low.size(),centre.size(),high.size()],
		"seams":seams,"native_seam_hit_count":seam_controls,"max_abs_seam_height_deviation_m":max_error,
		"void_height_error_m":void_diff,"protected_controls":protected_count}))
	quit(0 if failures.is_empty() else 1)
