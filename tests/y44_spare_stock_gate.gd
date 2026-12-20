extends SceneTree
const KIT:=preload("res://examples/breakwater_r74/marine_repair/MarineRepairSpareStock.tscn")
var errors:Array[String]=[]
var checks:=0

func _initialize()->void: run.call_deferred()

func claim(ok:bool,label:String)->void:
	checks+=1
	if not ok:errors.append(label)

func bounds(n:Node3D)->AABB:
	var merged:=AABB()
	var first:=true
	var meshes:=n.find_children("*","MeshInstance3D",true,false)
	if n is MeshInstance3D:meshes.append(n)
	for m:MeshInstance3D in meshes:
		var q:=m.global_transform*m.get_aabb()
		merged=q if first else merged.merge(q)
		first=false
	return merged

func run()->void:
	var n:=KIT.instantiate() as Node3D
	root.add_child(n)
	await process_frame
	var refs:Dictionary={}
	for id:String in ["LongSpool","ShortSpool","LongSpoolA","LongSpoolB","ShortSpoolA","ShortSpoolB","GasketPallet","GasketCrate1","GasketCrate2"]:
		var item:=n.find_child(id,true,false) as Node3D
		claim(item!=null,"present "+id)
		if item==null:continue
		var b:=bounds(item)
		claim(b.has_volume(),"visible mesh "+id)
		claim(b.position.z>=254.90 and b.end.z<=256.15,"clear both service lanes "+id)
		refs[id]=b
	claim(n.find_children("*","MeshInstance3D",true,false).size()==9,"five imported and four original meshes")
	claim(n.find_children("*","CollisionObject3D",true,false).is_empty(),"no collision change")
	claim(n.find_children("*","Light3D",true,false).is_empty(),"no extra lights")
	if refs.size()==9:
		for pair:Array in [["LongSpool","LongSpoolA"],["LongSpool","LongSpoolB"],["ShortSpool","ShortSpoolA"],["ShortSpool","ShortSpoolB"],["GasketCrate1","GasketPallet"],["GasketCrate2","GasketPallet"]]:
			var a:AABB=refs[pair[0]]
			var b:AABB=refs[pair[1]]
			claim(absf(a.position.y-b.end.y)<.002,"physical seating "+str(pair))
	var emitted:Dictionary={}
	for key:String in refs:
		var b:AABB=refs[key]
		emitted[key]=[[b.position.x,b.position.y,b.position.z],[b.end.x,b.end.y,b.end.z]]
	print("Y44_SPARES_GATE "+JSON.stringify({"checks":checks,"errors":errors,"native_bounds":emitted,"scope":"ISOLATED_VISUAL_ASSEMBLY_NO_INHERITED_TERRAIN_OR_CLOSURES"}))
	quit(int(not errors.is_empty()))
