extends Node3D
## Original project A151 wrapped pallets. Bounded visual dressing; no skate collision.
const PLACEMENTS := {
	"RailWrappedFreight": ["Y41", Vector2(-467.2,46.)],
	"Y01DispatchWrapped": ["Y01", Vector2(-296.5,109.)],
	"Y01SecuredWrapped": ["Y01", Vector2(-295.5,104.)],
	"Y01TransferWrapped": ["Y01", Vector2(-295.5,100.)],
	"Y02DispatchWrapped": ["Y02", Vector2(-215.5,114.)],
	"Y02ArrivalWrapped": ["Y02", Vector2(-215.5,88.)],
	"Y02SecuredWrapped": ["Y02", Vector2(-214.5,109.)],
}
const HALF := Vector2(.61,.41)
var installed := false
var reason := ""
var witness := {}

func _ready() -> void:
	install.call_deferred()

func ray(p:Vector3)->Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p+Vector3.UP*5.,p-Vector3.UP*4.,1))

func block(parent:Node3D,size:Vector3,at:Vector3,material:StandardMaterial3D)->void:
	var visual:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=material
	visual.mesh=mesh
	visual.position=at
	parent.add_child(visual)

func mat(tint:Color,roughness:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.roughness=roughness
	return m

func master()->Node3D:
	var stock:=Node3D.new()
	var wood:=mat(Color("795637"),.87)
	var wrap:=mat(Color("a8b9ae"),.43)
	var band:=mat(Color("bbc6ba"),.32)
	var tag:=mat(Color("d7ca9e"),.72)
	for x:float in [-.48,0.,.48]:
		block(stock,Vector3(.135,.098,.78),Vector3(x,.049,0.),wood)
	for z:float in [-.33,-.165,0.,.165,.33]:
		block(stock,Vector3(1.20,.045,.12),Vector3(0.,.12,z),wood)
	block(stock,Vector3(1.17,1.14,.775),Vector3(0.,.715,0.),wrap)
	for y:float in [.20,.375,.55,.725,.90,1.075,1.24]:
		block(stock,Vector3(1.185,.024,.790),Vector3(0.,y,0.),band)
	block(stock,Vector3(.23,.145,.010),Vector3(.28,1.02,.398),tag)
	return stock

func install()->void:
	if installed:return
	var terrain:=get_node_or_null("../R74Terrain")
	if terrain==null or terrain.get("generated")!=true or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		reason="Expected native preview terrain and identity mount"
		return
	for frame in range(3):await get_tree().physics_frame
	if installed:return
	var prepared:={}
	var report:={}
	for id:String in PLACEMENTS:
		var xz:Vector2=PLACEMENTS[id][1]
		var floor_hit:=ray(Vector3(xz.x,0.,xz.y))
		if floor_hit.is_empty() or str(floor_hit.collider.name)!="MacroFormationCollision" or not terrain.is_ancestor_of(floor_hit.collider) or floor_hit.normal.y<.99:
			reason="Non-macro or steep support: "+id
			return
		var rest:=Transform3D(Basis(Quaternion(Vector3.UP,floor_hit.normal)),floor_hit.position)
		var worst:=0.
		for u:float in [-1.,0.,1.]:
			for v:float in [-1.,0.,1.]:
				var p:=rest*Vector3(u*HALF.x,0.,v*HALF.y)
				var h:=ray(p)
				if h.is_empty() or h.collider!=floor_hit.collider:
					reason="Mixed or absent floor: "+id
					return
				worst=maxf(worst,absf(h.position.y-p.y))
		if worst>.025:
			reason="Footprint support exceeds 25 mm: "+id
			return
		prepared[id]=rest
		report[id]={"supports":9,"max_floor_error_mm":worst*1000.}
	var mesh_master:=master()
	for id:String in prepared:
		var asset:=mesh_master.duplicate() as Node3D
		asset.name=id
		asset.transform=prepared[id]
		asset.set_meta("asset_register","A151")
		asset.set_meta("yard",PLACEMENTS[id][0])
		add_child(asset)
	mesh_master.free()
	witness=report
	installed=true
