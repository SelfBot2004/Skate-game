extends Node3D
## Closed facade cosmetics on actual B05/B06 shells, not access additions.
const Shutter := preload("res://art/bd04/freight_facades/rollershutter_door_facade_512.glb")
const Gutter := preload("res://art/bd04/freight_facades/modular_metal_gutter_facade_512.glb")
const TARGETS: Dictionary = {
	"B05":{"bounds":[-302,38,-244,78],"yard":"Y01","portal_x":[-292.,-284.,-276.,-268.,-260.,-252.]},
	"B06":{"bounds":[-221,42,-158,82],"yard":"Y02","portal_x":[-211.,-202.,-193.,-184.,-175.,-166.]},
}
var installed := false
var data: Dictionary = {}
var witness: Dictionary = {}

func _ready()->void:
	install.call_deferred()

func mesh_set()->Dictionary:
	var result:Dictionary={}
	for model:PackedScene in [Shutter,Gutter]:
		var root:=model.instantiate()
		for n:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			result[str(n.name)]=n.mesh
		root.free()
	return result

func install()->void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var arch:=get_node_or_null("../R71Architecture")
	var terrain:=get_node_or_null("../R74Terrain")
	if not arch or not terrain or terrain.get("generated")!=true:
		return
	for id:String in TARGETS:
		var b:=arch.get_node_or_null(id)
		if not b or not b.has_meta("source_record"):
			return
		var row:Dictionary=b.get_meta("source_record")
		if row.bounds.size()!=4 or row.face!="east" or not b.has_node("south/Wall"):
			return
		for k in range(4):
			if not is_equal_approx(float(row.bounds[k]),float(TARGETS[id].bounds[k])):
				return
	data=mesh_set()
	for id:String in ["rollershutter_door","modular_metal_gutter","modular_metal_gutter_gutter_bracing","modular_metal_gutter_section"]:
		if id not in data:
			push_error("missing imported facade module "+id)
			return
	for id:String in TARGETS:
		var b:=arch.get_node(id) as Node3D
		var root:=Node3D.new()
		root.name=id
		root.set_meta("host_yard",TARGETS[id].yard)
		add_child(root)
		var bounds:Array=TARGETS[id].bounds
		var y:=b.global_position.y
		var meta:Dictionary=b.get_meta("source_record")
		var eaves:=y+float(meta.roof.eaves_height_m)
		for cx:float in TARGETS[id].portal_x:
			# Closed door overlay on the real south facade; its existing
			# native wall remains behind the material and blocks all entry.
			var n:=mount(root,"ClosedLoadingBay","A105","rollershutter_door",Vector3(cx,y+.006,float(bounds[3])-.013),Vector3(3.65,3.75,.11))
			low_collision(n)
		for side:float in [-1.,1.]:
			var edge:=float(bounds[3] if side>0. else bounds[1])
			var start:=float(bounds[0])+.42
			var finish:=float(bounds[2])-.42
			var section_count:=ceili((finish-start)/1.58)
			var ds:float=(finish-start)/section_count
			for i in section_count:
				mount(root,"EavesGutter","A096","modular_metal_gutter",
					Vector3(start+(i+.5)*ds,eaves-.105,edge+.065*side),Vector3(ds+.002,.145,.29),side)
			for i in range(ceili((finish-start)/3.2)):
				mount(root,"EaveBracket","A097","modular_metal_gutter_gutter_bracing",
					Vector3(start+.85+i*3.2,eaves-.32,edge+.049*side),Vector3(.045,.15,.21),side)
			# B06 north-east is the planned K5-10 edge: keep low
			# hardware toward the west; the overhead gutter stays continuous.
			for x:float in [start+.31,-176.10 if id=="B06" and side<0. else finish-.31]:
				var height:=eaves-(y+.24)
				# Eight rainwater drops, above the plinth and clear of door
				# bays. No invented underground foundation or drain outlet.
				var n:=mount(root,"RainwaterDownpipe","A098","modular_metal_gutter_section",
					Vector3(x,y+.24,edge+.028*side),Vector3(.16,height,.16),side)
				low_collision(n)
	installed=true

func mount(parent:Node3D,id:String,tag:String,variant:String,pos:Vector3,dim:Vector3,side:float=1.)->MeshInstance3D:
	var mesh:Mesh=data[variant]
	var box:=mesh.get_aabb()
	var centre:=box.get_center()
	var n:=MeshInstance3D.new()
	n.name=id
	n.mesh=mesh
	n.visibility_range_end=float({"A105":190.,"A096":185.,"A097":95.,"A098":130.}[tag])
	n.set_meta("register",tag)
	n.set_meta("host",parent.name)
	var factor:=dim/box.size
	var basis:=Basis(Vector3.UP,0. if side>0 else PI).scaled(factor)
	n.transform=Transform3D(basis,pos-basis*Vector3(centre.x,box.position.y,centre.z if id!="ClosedLoadingBay" else box.position.z))
	parent.add_child(n,true)
	n.set_meta("local_target_size",dim)
	witness[tag]=int(witness.get(tag,0))+1
	return n

func low_collision(n:MeshInstance3D)->void:
	var b:=n.mesh.get_aabb()
	var body:=StaticBody3D.new()
	body.name="FacadeSolid"
	n.add_child(body)
	body.collision_mask=0
	var s:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	# Nonuniform visual transform: express collision in world-size units,
	# then fold rotation and exact mesh centre into the static body.
	var top:=n.global_transform*b.get_center()
	body.global_transform=Transform3D(n.global_basis.orthonormalized(),top)
	shape.size=n.get_meta("local_target_size")
	s.shape=shape
	body.add_child(s)
