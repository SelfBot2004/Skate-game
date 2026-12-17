extends Node3D
## Normalized official CC BY 4.0 Sketchfab art. See per-file credits.
const MODELS:Dictionary={
	"container":preload("res://art/bd04/sketchfab/container.glb"),
	"forklift":preload("res://art/bd04/sketchfab/forklift.glb"),
	"booth":preload("res://art/bd04/sketchfab/booth.glb"),
	"crane":preload("res://art/bd04/sketchfab/crane.glb"),
	"drain":preload("res://art/bd04/sketchfab/drain.glb"),
	"drum":preload("res://art/bd04/sketchfab/drum.glb"),
	"tug":preload("res://art/bd04/sketchfab/tug.glb"),
}
const INK := Color("65645d")
var placed:Dictionary={}
func build()->void:
	_load("container",Vector3(-51.5,-.047,99.5),PI*.5)
	_load("forklift",Vector3(-38.6,-.046,101.65),-PI*.43)
	_load("booth",Vector3(-11.8,-.046,96.15),PI)
	_load("drain",Vector3(69.2,-.032,97.6),-PI*.19)
	var crane:=_load("crane",Vector3(94,.046,-69))
	crane.set_meta("bearing_top",0.0)
	_berth()
	_load("drum",Vector3(66.6,-.045,94.75),-.21)
	_load("tug",Vector3(104,-2.40,66.0),PI)
	_moor_tug()
func _load(key:String,p:Vector3,yaw:=0.)->Node3D:
	var asset:Node3D=MODELS[key].instantiate()
	asset.name="Imported_"+key
	add_child(asset)
	asset.position=p
	asset.rotation.y=yaw
	for mesh in asset.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key=="tug":
			var palette:Dictionary={"tugboat_red":Color("765047"),"tugboat_white":Color("d2cdc0"),"tugboat_black":Color("34464f")}
			for slot:int in mesh.mesh.get_surface_count():
				var material:Material=mesh.mesh.surface_get_material(slot)
				if material is StandardMaterial3D and palette.has(material.resource_name):
					var paint:=material.duplicate() as StandardMaterial3D
					paint.albedo_color=palette[material.resource_name]
					paint.roughness=.94
					mesh.set_surface_override_material(slot,paint)
		if key=="crane":
			for slot:int in mesh.mesh.get_surface_count():
				var material:Material=mesh.mesh.surface_get_material(slot)
				if material is StandardMaterial3D and material.resource_name in ["Material.001","Material.007"]:
					var paint:=material.duplicate() as StandardMaterial3D
					paint.albedo_color=Color("b17c4e") if material.resource_name=="Material.001" else Color("7a5343")
					paint.roughness=.90
					mesh.set_surface_override_material(slot,paint)
	placed[key]=asset
	return asset
func _berth()->void:
	# Connected structural apron and pile rows below the existing harbour surface.
	# Beyond the continuous quay barrier; this is not a new playable route.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	var parts:Array=[
		[Vector3(103.92,-.356,-74.0),Vector3(20.14,.70,17.0),INK],
		[Vector3(113.82,-.47,-74.0),Vector3(.23,.52,17.1),Color("4c5151")],
		[Vector3(105.0,-.031,-79.33),Vector3(14.2,.058,.26),Color("a0905f")],
		[Vector3(105.0,-.031,-69.0),Vector3(14.2,.058,.26),Color("a0905f")],
		[Vector3(-38.5,-.092,101.65),Vector3(4.40,.09,2.50),Color("6d6f68")],
		[Vector3(-11.8,-.092,96.15),Vector3(3.25,.09,2.78),Color("6d6f68")]
	]
	for x:float in [97.6,104.8,111.9]:
		for z:float in [-81.1,-77.2,-72.0,-67.3]:
			parts.append([Vector3(x,-1.32,z),Vector3(.48,1.9,.48),Color("515b5a")])
			parts.append([Vector3(x,-.82,z),Vector3(.73,.29,.73),INK])
	var faces:=box.get_faces()
	for row:Array in parts:
		for i in range(0,faces.size(),3):
			for j in 3:
				st.set_smooth_group(-1)
				st.set_color(row[2])
				st.add_vertex(row[0]+faces[i+j]*row[1])
	st.generate_normals()
	var mat:=StandardMaterial3D.new()
	mat.roughness=.96
	mat.vertex_color_use_as_albedo=true
	st.set_material(mat)
	var mesh:=MeshInstance3D.new()
	mesh.name="EasternCranePileBerth"
	mesh.mesh=st.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

func _moor_tug()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cube:=BoxMesh.new()
	cube.size=Vector3.ONE
	var faces:=cube.get_faces()
	var dims:=Vector3(.36,2.23,.36)
	for end:float in [61.2,70.8]:
		var bollard:=Vector3(94.11,-.9,end)
		for v:Vector3 in faces:
			st.set_color(Color("555951"))
			st.add_vertex(bollard+v*dims)
		var a:=Vector3(94.07,.17,end)
		var b:=Vector3(102.02,-1.01,end)
		var c:=a.lerp(b,.56)-Vector3.UP*.24
		for q:Array in [[a,c],[c,b]]:
			var from:Vector3=q[0]
			var to:Vector3=q[1]
			var along:Vector3=(to-from).normalized()
			var axis:=along.cross(Vector3.UP).normalized()
			var basis:=Basis(axis,along,axis.cross(along))
			for v:Vector3 in faces:
				st.set_color(Color("665440"))
				st.add_vertex((from+to)*.5+basis*(v*Vector3(.055,from.distance_to(to),.055)))
	st.generate_normals()
	var material:=StandardMaterial3D.new()
	material.roughness=.96
	material.vertex_color_use_as_albedo=true
	st.set_material(material)
	var moor:=MeshInstance3D.new()
	moor.name="TugBollardsAndLines"
	moor.mesh=st.commit()
	moor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moor)
