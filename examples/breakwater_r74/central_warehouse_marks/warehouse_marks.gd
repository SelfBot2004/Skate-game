extends Node3D
## Original text, steel backing and upper-bay signs on the actual B06 shell.
const BOUNDS := [-221,42,-158,82]
const PORTAL_X := [-211.,-202.,-193.,-184.,-175.,-166.]
var applied := false
var witnesses: Array[Dictionary] = []
var steel := StandardMaterial3D.new()
var face_coat := StandardMaterial3D.new()

func _ready() -> void:
	install.call_deferred()

func install() -> void:
	if applied or not global_transform.is_equal_approx(Transform3D.IDENTITY): return
	var b:=get_node_or_null("../R71Architecture/B06") as Node3D
	if not b or not b.has_meta("source_record"): return
	var source:Dictionary=b.get_meta("source_record")
	if source.bounds.size()!=4 or source.access_id!="ACC-B06" or source.face!="east": return
	for i in 4:
		if float(source.bounds[i])!=float(BOUNDS[i]): return
	if not b.has_node("south/Wall") or not b.has_node("north/Wall") or not b.has_node("east/ClosedPreviewDoor"): return
	var wall_s:=b.get_node("south") as Node3D
	var wall_n:=b.get_node("north") as Node3D
	if absf(wall_s.global_position.z-82.)>.0001 or absf(wall_n.global_position.z-42.)>.0001: return
	steel.albedo_color=Color("#415156")
	steel.roughness=.72
	face_coat.albedo_color=Color("#28383a")
	face_coat.roughness=.84
	for i in PORTAL_X.size():
		var x:float=PORTAL_X[i]
		mount_plate(wall_s.global_position+Vector3(x-wall_s.global_position.x,4.65,0.),
			1.,"Bay%02d"%(i+1),"B  %02d"%(i+1),Vector2(1.12,.46),.0042)
	mount_plate(wall_n.global_position+Vector3(-6.5,6.28,0.),-1.,"NorthWarehouse",
		"BREAKWATER  /  WAREHOUSE B",Vector2(4.50,.59),.0047)
	applied=true

func mount_plate(at:Vector3, side:float, id:String, caption:String, size:Vector2, pixel:float) -> void:
	var root:=Node3D.new()
	root.name=id
	add_child(root)
	root.global_position=at
	root.rotation.y=0. if side>0. else PI
	var frame:=panel(root,"Steel",Vector3(0.,0.,.014),Vector3(size.x,size.y,.036),steel)
	var plate:=panel(root,"Painted",Vector3(0.,0.,.034),Vector3(size.x-.045,size.y-.045,.013),face_coat)
	var label:=Label3D.new()
	label.name="Lettering"
	label.text=caption
	label.font_size=38
	label.pixel_size=pixel
	label.modulate=Color("#e8dbb6")
	label.outline_size=0
	label.double_sided=false
	label.no_depth_test=false
	root.add_child(label)
	label.position.z=.042
	witnesses.append({"id":id,"face_z":at.z,"sign":side,"along_m":[at.x-size.x/2.,at.x+size.x/2.],
		"heights_m":[at.y-size.y/2.,at.y+size.y/2.],
		"outward_depth_m":maxf(frame.position.z+frame.mesh.size.z/2.,plate.position.z+plate.mesh.size.z/2.)})

func panel(root:Node3D,id:String,p:Vector3,dim:Vector3,material:Material) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=id
	var mesh:=BoxMesh.new()
	mesh.size=dim
	mesh.material=material
	n.mesh=mesh
	root.add_child(n)
	n.position=p
	return n
