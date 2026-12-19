extends Node3D
## Static land-side details only. No gate control, routes, signals or paint
## in any live corridor. Official booth/process mast sources remain credited.
const BOOTH := preload("res://art/bd04/sketchfab/booth.glb")
const CONCRETE_BARRIER := preload("res://art/bd04/gate_staff/concrete-barrier-gate-lod.glb")
const PROCESS_MAST := preload("res://art/bd04/freight/weigh/traffic-light.glb")

const BOOTH_AT := Vector2(-303.95,-89.20)
const STAFF_DING := Vector2(-301.05,-90.10)
const SECURITY_AT := Vector2(-302.6,-83.0)
const ADMIN_AT := Vector2(-227.45,-63.0)
const FENCE_START := -295.0
const FENCE_END := -274.5
const FENCE_Z := -80.05

var installed := false
var terrain: Node

func _ready() -> void:
	build.call_deferred()

func build() -> void:
	if installed or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	terrain = get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("macro_y"):
		return
	var booth := cluster("AuxiliaryStaffCheckIn",BOOTH_AT,0.0)
	block(booth,"CheckInPlinth",Vector3(0.,.029,0.),Vector3(3.28,.082,2.70),Color("#67706b"),true)
	var hut := BOOTH.instantiate() as Node3D
	hut.name = "OfficialSecurityBooth"
	booth.add_child(hut)
	hut.position.y = .070
	# The broad plinth supports the roof edges; conservative box for the
	# closed wall volume only. No playable interior, handles or doorstep.
	collision(booth,"ClosedBoothShell",Vector3(0.,1.32,0.),Vector3(2.71,2.49,2.17))
	signboard(booth,"CheckInHeader","STAFF CHECK-IN",Vector3(0.,2.31,1.108),1.35,.23,.00124)
	for offset:float in [-1.20,1.20]:
		block(booth,"DoorProtectionPost",Vector3(offset,.49,1.62),Vector3(.14,1.,.14),Color("#697571"),true)
		block(booth,"PostReflector",Vector3(offset,.76,1.62),Vector3(.145,.09,.145),Color("#d2ac61"),false)

	boundary_block(booth,"CheckInBackWallBlock",Vector3(-.48,0.,-1.91),.085)

	var process := cluster("StationaryCheckInProcessMast",STAFF_DING,0.)
	block(process,"MastPlinth",Vector3(0.,.055,.16),Vector3(.82,.13,.94),Color("#747970"),true)
	var mast := PROCESS_MAST.instantiate() as Node3D
	mast.name = "OfficialInactiveProcessMast"
	process.add_child(mast)
	mast.position.y = .12
	for m:MeshInstance3D in mast.find_children("lamp_*","MeshInstance3D",true,false):
		# Turn the stock coloured lamps into a visibly inactive yard prop.
		var lens := StandardMaterial3D.new()
		lens.albedo_color = Color("#293736")
		lens.emission_enabled = false
		lens.roughness = .79
		m.material_override = lens
	collision(process,"ProtectiveMastEnvelope",Vector3(0.,1.865,.22),Vector3(.57,3.51,.70))
	var entry := cluster("B01SecurityNotice",SECURITY_AT,.15)
	mounted_sign(entry,"SecurityNotice","SECURITY | VISITORS REPORT",1.73,1.85)
	var admin := cluster("B02AdministrationNotice",ADMIN_AT,-.055)
	mounted_sign(admin,"AdministrationNotice","PORT ADMINISTRATION",1.48,1.84)
	# Separate staff apron edge; this open-ended straight protection line
	# never spans a doorway, walking corridor or actual gate mouth.
	var fence := cluster("P01StaffYardBoundary",Vector2(FENCE_START,FENCE_Z),0.0)
	for i in 9:
		var x:=lerpf(FENCE_START,FENCE_END,float(i)/8.)
		block(fence,"BoundaryPost%02d"%i,Vector3(x-FENCE_START,.56,0.),Vector3(.102,1.12,.10),Color("#455451"),true)
		if i==0:continue
		var width:=(FENCE_END-FENCE_START)/8.
		var a:=x-FENCE_START-width*.5
		block(fence,"BoundaryLowerRail%02d"%i,Vector3(a,.38,0.),Vector3(width,.075,.07),Color("#526360"),true)
		block(fence,"BoundaryUpperRail%02d"%i,Vector3(a,.88,0.),Vector3(width,.084,.085),Color("#526360"),true)
		for picket in 7:
			var u:=a+width*(float(picket+1)/8.-.5)
			block(fence,"BoundaryInfill",Vector3(u,.62,0.),Vector3(.027,.49,.033),Color("#758684"),false)
	signboard(fence,"StaffParkingNotice","STAFF PARKING",Vector3(7.7,.855,.054),.76,.18,.00089)
	boundary_block(fence,"StaffBoundaryEndBlock",Vector3(2.5,0.,-.92),-.045)
	installed = true

func boundary_block(parent:Node3D,id:String,at:Vector3,yaw:float) -> void:
	var mount:=Node3D.new()
	mount.name=id
	parent.add_child(mount)
	mount.position=at
	mount.rotation.y=yaw
	var pos:=mount.global_position
	mount.global_position.y=float(terrain.call("macro_y",Vector2(pos.x,pos.z)))
	var model:=CONCRETE_BARRIER.instantiate() as Node3D
	model.name="PolyHavenConcreteBarrier"
	mount.add_child(model)
	collision(mount,"CastConcreteCollision",Vector3(0.,.54,-.03),Vector3(1.51,1.08,.42))

func cluster(id:String,xz:Vector2,yaw:float) -> Node3D:
	var out:=Node3D.new()
	out.name=id
	add_child(out)
	out.position=Vector3(xz.x,float(terrain.call("macro_y",xz)),xz.y)
	out.rotation.y=yaw
	return out

func block(parent:Node3D,id:String,at:Vector3,size:Vector3,color:Color,solid=false) -> void:
	var m:=MeshInstance3D.new()
	m.name=id
	var mesh:=BoxMesh.new()
	mesh.size=size
	m.mesh=mesh
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=color
	paint.roughness=.82
	m.material_override=paint
	parent.add_child(m,true)
	m.position=at
	if solid:
		collision(parent,id+"Collider",at,size)

func collision(parent:Node3D,id:String,at:Vector3,size:Vector3) -> void:
	var body:=StaticBody3D.new()
	body.name=id
	body.collision_layer=1
	body.collision_mask=0
	parent.add_child(body)
	body.position=at
	var shape:=CollisionShape3D.new()
	var volume:=BoxShape3D.new()
	volume.size=size
	shape.shape=volume
	body.add_child(shape)

func mounted_sign(parent:Node3D,id:String,word:String,y:float,w:float) -> void:
	for i in 2:
		var x:=(-1. if i==0 else 1.)*w*.36
		block(parent,id+"Standard",Vector3(x,y*.5,0.),Vector3(.08,y,.074),Color("#455651"),true)
	signboard(parent,id,word,Vector3(0.,y,.05),w,.29,.00145)

func signboard(parent:Node3D,id:String,word:String,at:Vector3,w:float,h:float,pixel:float) -> void:
	block(parent,id,at,Vector3(w,h,.033),Color("#233c41"),true)
	var label:=Label3D.new()
	label.name=id+"Wording"
	label.text=word
	label.font_size=47
	label.outline_size=0
	label.pixel_size=pixel
	label.modulate=Color("#e8e5d7")
	label.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(label)
	label.position=at+Vector3(0.,0.,.021)
