@tool
extends Node3D
## +X curb station, +Z inland, local y=0 is adjoining asphalt reference.
## By default visual-only: turn on native collision only as the sole floor owner.
const KERB := preload("res://examples/breakwater_r74/streets/kerbs/KerbStone.tres")
const WALK := preload("res://examples/breakwater_r74/streets/kerbs/WalkConcrete.tres")
const BUFF := preload("res://examples/breakwater_r74/streets/kerbs/TactileWarmBuff.tres")
const JOINT := preload("res://examples/breakwater_r74/streets/kerbs/TactileEdgeJoints.tres")
const FRONT := .14
const BEVEL := .028
const SLAB_WIDTH := .50
const TILE_BED_START := .23
const TILE_BED_DEPTH := .80
const TILE_SEAM := .004
const TILE_RECESS := .001
const WIDTHWISE_SEGMENT := .15
const STUD_H := .005
const STUD_BASE_R := .014
const STUD_PITCH_X := .075
const STUD_PITCH_Z := .064
const KERB_BLOCK_M := .75
const KERB_JOINT_M := .006

@export_range(.9, 2.4, .05) var throat_m := 1.50:
	set(value):
		throat_m = value
		_queue_rebuild()
@export_range(.8, 2., .05) var taper_m := 1.20:
	set(value):
		taper_m = value
		_queue_rebuild()
@export_range(1.5, 3., .05) var path_depth_m := 1.80:
	set(value):
		path_depth_m = value
		_queue_rebuild()
@export_range(.08, .18, .001) var upstand_m := .125:
	set(value):
		upstand_m = value
		_queue_rebuild()
@export_range(.001, .015, .001) var throat_lip_m := .008:
	set(value):
		throat_lip_m = value
		_queue_rebuild()
@export_range(.5, 2., .05) var tangent_each_end_m := .75:
	set(value):
		tangent_each_end_m = value
		_queue_rebuild()
@export var native_collision := false:
	set(value):
		native_collision = value
		_queue_rebuild()
@export var tactile := true:
	set(value):
		tactile = value
		_queue_rebuild()
var installed := false
var tactile_count := 0
var tactile_origins := PackedVector3Array()
var _queued := false
var _assembly: Node3D

func _ready() -> void:
	_rebuild()

func _queue_rebuild() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree() or _queued:
		return
	_queued = true
	_rebuild.call_deferred()

func half_length() -> float:
	return throat_m * .5 + taper_m + tangent_each_end_m

func crowned_height(x: float) -> float:
	var t := clampf((absf(x) - throat_m*.5)/taper_m, 0., 1.)
	return lerpf(throat_lip_m,upstand_m,t)

func deck(x: float,z: float) -> float:
	var shelf := crowned_height(x)
	if z <= BEVEL:
		# Exposed arris softens by 4–12 mm. At z=0 the measured lip
		# itself remains explicit, as does the vertical front fascia.
		return lerpf(maxf(throat_lip_m,shelf-.012),shelf,clampf(z/BEVEL,0.,1.))
	if z <= FRONT: return shelf
	return lerpf(shelf,upstand_m+.011,clampf((z-FRONT)/(path_depth_m-FRONT),0.,1.))

func _rebuild() -> void:
	_queued = false
	installed = false
	tactile_count = 0
	tactile_origins.clear()
	if is_instance_valid(_assembly):
		remove_child(_assembly)
		_assembly.queue_free()
	_assembly = Node3D.new()
	_assembly.name = "GeneratedKerbs"
	add_child(_assembly)
	var source := SurfaceTool.new()
	var stone := SurfaceTool.new()
	var walk := SurfaceTool.new()
	var buff := SurfaceTool.new()
	var joint := SurfaceTool.new()
	var kerb_joint := SurfaceTool.new()
	for tool: SurfaceTool in [source,stone,walk,buff,joint,kerb_joint]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts_x := PackedFloat32Array([-half_length(),-throat_m*.5-taper_m,-throat_m*.5,throat_m*.5,throat_m*.5+taper_m,half_length()])
	_add_regular(cuts_x,-half_length(),half_length(),WIDTHWISE_SEGMENT)
	if upstand_m-throat_lip_m>.012:
		var arris_pin := throat_m*.5 + .012*taper_m/(upstand_m-throat_lip_m)
		cuts_x.append(-arris_pin)
		cuts_x.append(arris_pin)
	var central_clips := PackedFloat32Array()
	if tactile:
		for i in range(1,ceili(throat_m/SLAB_WIDTH)):
			var x := -throat_m*.5 + float(i)*SLAB_WIDTH
			central_clips.append(x)
			cuts_x.append(x-TILE_SEAM*.5)
			cuts_x.append(x+TILE_SEAM*.5)
	var kerb_clips := PackedFloat32Array()
	for k in range(ceili(-half_length()/KERB_BLOCK_M),floori(half_length()/KERB_BLOCK_M)+1):
		var x := float(k)*KERB_BLOCK_M + .21
		if absf(x) >= half_length()-.025: continue
		kerb_clips.append(x)
		cuts_x.append(x-KERB_JOINT_M*.5)
		cuts_x.append(x+KERB_JOINT_M*.5)
	cuts_x.sort()
	var cuts_z := PackedFloat32Array([0.,BEVEL,FRONT,TILE_BED_START,TILE_BED_START + TILE_BED_DEPTH*.5 - TILE_SEAM*.5,
			TILE_BED_START + TILE_BED_DEPTH*.5 + TILE_SEAM*.5,TILE_BED_START+TILE_BED_DEPTH,path_depth_m])
	_add_regular(cuts_z,0.,path_depth_m,.12)
	_add_regular(cuts_z,0.,BEVEL,.0025)
	cuts_z.sort()
	for i in range(cuts_x.size()-1):
		var a := float(cuts_x[i])
		var b := float(cuts_x[i+1])
		if b-a<.0001: continue
		# Front face is physical, too: the road remains at y=0 and a
		# large standard kerb is not smuggled into a level crossing.
		var mid := (a+b)*.5
		var at_kerb_joint := false
		for cx: float in kerb_clips:
			at_kerb_joint = at_kerb_joint or absf(mid-cx)<KERB_JOINT_M*.5
		var fascia := kerb_joint if at_kerb_joint else stone
		var p := Vector3(a,-.025,0.)
		var q := Vector3(a,deck(a,0.),0.)
		var r := Vector3(b,deck(b,0.),0.)
		var s := Vector3(b,-.025,0.)
		# Clockwise viewed from the roadway side (-Z).
		_tri(fascia,p,s,r)
		_tri(fascia,p,r,q)
		_tri(source,p,s,r)
		_tri(source,p,r,q)
		for j in range(cuts_z.size()-1):
			var z0:float = cuts_z[j]
			var z1:float = cuts_z[j+1]
			if z1-z0<.0001: continue
			var target := fascia if z1<=FRONT+.00001 else walk
			var lift := 0.
			if tactile and absf(mid)<throat_m*.5 and z0>=TILE_BED_START-.00001 and z1<=TILE_BED_START+TILE_BED_DEPTH+.00001:
				var is_joint := absf((z0+z1)*.5 - (TILE_BED_START+TILE_BED_DEPTH*.5))<TILE_SEAM*.5
				for cx: float in central_clips:
					is_joint = is_joint or absf(mid-cx)<TILE_SEAM*.5
				target = joint if is_joint else buff
				lift = -TILE_RECESS if is_joint else 0.
			_quad(target,a,b,z0,z1,lift)
			_quad(source,a,b,z0,z1,0.)
	_commit(stone,KERB,"KerbBlocks")
	_commit(kerb_joint,JOINT,"KerbJoints")
	_commit(walk,WALK,"WalkingSlab")
	if tactile:
		_commit(buff,BUFF,"TactileSlabs")
		_commit(joint,JOINT,"TactileJoints")
		_studs()
	if native_collision:
		var body := StaticBody3D.new()
		body.name = "KerbPavingCollision"
		body.collision_layer = 1
		body.collision_mask = 0
		_assembly.add_child(body)
		var shape := CollisionShape3D.new()
		shape.shape = source.commit().create_trimesh_shape()
		body.add_child(shape)
	installed = true

func _add_regular(arr: PackedFloat32Array,a: float,b:float,step: float) -> void:
	for i in range(ceili(a/step), ceili(b/step)):
		var v := float(i)*step
		if v>a+.0001 and v<b-.0001: arr.append(v)

func _commit(surface: SurfaceTool, mat: Material, label: String) -> void:
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = surface.commit()
	mesh.material_override = mat
	_assembly.add_child(mesh)

func _quad(surface: SurfaceTool,a:float,b:float,c:float,d:float,lift:float)->void:
	var p := Vector3(a,deck(a,c)+lift,c)
	var q := Vector3(b,deck(b,c)+lift,c)
	var r := Vector3(b,deck(b,d)+lift,d)
	var s := Vector3(a,deck(a,d)+lift,d)
	_tri(surface,p,q,r)
	_tri(surface,p,r,s)

func _tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	for p: Vector3 in [a,b,c]:
		s.set_uv(Vector2(p.x,p.z))
		s.add_vertex(p)

func _studs() -> void:
	var dome := CylinderMesh.new()
	dome.height = STUD_H
	dome.top_radius = STUD_BASE_R*.65
	dome.bottom_radius = STUD_BASE_R
	dome.radial_segments = 12
	dome.rings = 0
	dome.material = BUFF
	var layout := MultiMesh.new()
	layout.transform_format = MultiMesh.TRANSFORM_3D
	layout.mesh = dome
	var transforms: Array[Transform3D] = []
	var cols := floori((throat_m - .055)/STUD_PITCH_X)
	var rows := floori((TILE_BED_DEPTH-.08)/STUD_PITCH_Z)
	for i in cols:
		var x := (float(i)-float(cols-1)*.5)*STUD_PITCH_X
		for j in rows:
			var z := TILE_BED_START + TILE_BED_DEPTH*.5 + (float(j)-float(rows-1)*.5)*STUD_PITCH_Z
			if absf(z-(TILE_BED_START+TILE_BED_DEPTH*.5))<STUD_BASE_R+.004:
				continue
			var seam := fposmod(x+throat_m*.5,SLAB_WIDTH)
			if minf(seam,SLAB_WIDTH-seam)<STUD_BASE_R+.004:
				continue
			var slope := (deck(x,z+.002)-deck(x,z-.002))/.004
			var basis := Basis(Vector3.RIGHT,-atan(slope))
			var origin := Vector3(x,deck(x,z)+STUD_H*.5,z)
			transforms.append(Transform3D(basis,origin))
			tactile_origins.append(origin)
	layout.instance_count = transforms.size()
	for i in transforms.size(): layout.set_instance_transform(i,transforms[i])
	var studs := MultiMeshInstance3D.new()
	studs.name = "VisualTactileStuds"
	studs.multimesh = layout
	studs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_assembly.add_child(studs)
	tactile_count = transforms.size()
