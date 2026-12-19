extends Node3D
## Isolated electrical inspection display beside the historic B26 pumps.
## No wires over staff corridors, live circuit, wall mounts or terrain cuts.
const KIT := preload("res://art/bd04/plant_b26/pump-service-pole-parts.glb")
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const PADS := [
	["FeederInspectionMast",Vector2(-461.30,115.40),Vector2(.48,.48),true,true],
	["SpareTerminationMast",Vector2(-457.55,114.75),Vector2(.48,.48),true,false],
	["IsolatedTestCabinet",Vector2(-459.20,116.64),Vector2(.56,.41),false,false],
]
var placed: Array[Dictionary]=[]
var ready_for_review := false

func _ready()->void:
	if not global_transform.is_equal_approx(Transform3D.IDENTITY) or not _validate_plan():return
	var terrain:=get_node_or_null("../R74Terrain")
	var gate:=get_node_or_null("../N04BasinHolds")
	if terrain==null or gate==null:return
	for tick in 3:await get_tree().physics_frame
	if not terrain.get("n04_installed") or not gate.get("closed_ready"):return
	var lay: Array[Dictionary]=[]
	for pad in PADS:
		var c:Vector2=pad[1]
		var ext:Vector2=pad[2]
		var corners: Array[Vector2]=[c+Vector2(-ext.x,-ext.y),c+Vector2(ext.x,-ext.y),c+ext,c+Vector2(-ext.x,ext.y)]
		# The west rail and east visitor route are outside this surveyed pocket.
		if corners[0].x < -462. or corners[2].x > -456.8 or corners[0].y < 114. or corners[2].y > 117.2:return
		var coords: Array[Vector2]=corners.duplicate()
		for j in 4:coords.append((corners[j]+corners[(j+1)%4])*.5)
		coords.append(c)
		var heights: Array[float]=[]
		var lo:=INF
		var hi:=-INF
		for q in coords:
			var h:=get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(Vector3(q.x,10.,q.y),Vector3(q.x,-5.,q.y),1))
			if h.is_empty() or str(h.collider.name)!="MacroFormationCollision":return
			var y:float=h.position.y
			heights.append(y)
			lo=minf(lo,y)
			hi=maxf(hi,y)
		if hi-lo>.060:return
		lay.append({"pad":pad,"corners":corners,"checks":coords,"heights":heights,"low":lo,"high":hi})
	for row in lay:_install(row)
	ready_for_review=placed.size()==PADS.size()

func _validate_plan()->bool:
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not doc is Dictionary:return false
	for building:Dictionary in doc.get("items",[]):
		if building.id=="B26":
			var b:Array=building.bounds
			return b.size()==4 and Vector4(float(b[0]),float(b[1]),float(b[2]),float(b[3]))==Vector4(-482.,118.,-466.,136.)
	return false

func _material(color:Color,m:float,r:float)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.metallic=m
	mat.roughness=r
	return mat

func _box(n:StaticBody3D,label:String,p:Vector3,dim:Vector3,m:Material,block:bool)->void:
	var visual:=MeshInstance3D.new()
	visual.name=label
	var mesh:=BoxMesh.new()
	mesh.size=dim
	visual.mesh=mesh
	visual.material_override=m
	visual.position=p
	n.add_child(visual)
	if block:_box_collision(n,p,dim)

func _box_collision(n:StaticBody3D,p:Vector3,dim:Vector3)->void:
	var collider:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=dim
	collider.shape=b
	collider.position=p
	n.add_child(collider)

func _add_part(source:Node3D,target:Node3D,key:String,p:Vector3)->void:
	var prev:=source.get_node(NodePath(key)) as MeshInstance3D
	var model:=prev.duplicate() as MeshInstance3D
	model.position=p
	target.add_child(model)

func _install(row:Dictionary)->void:
	var def:Array=row.pad
	var here:Vector2=def[1]
	var top:float=float(row.high)+.125
	var base:=StaticBody3D.new()
	base.name=def[0]
	base.position=Vector3(here.x,top,here.y)
	base.collision_mask=0
	base.set_meta("b26_isolated_demo_stock",true)
	add_child(base)
	var a: PackedVector3Array=[]
	for i in 4:
		var q:Vector2=row.corners[i]-here
		a.append(Vector3(q.x,0.,q.y))
	for i in 4:
		var q:Vector2=row.corners[i]-here
		a.append(Vector3(q.x,float(row.heights[i])-top-.015,q.y))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,2,0,2,3,4,6,5,4,7,6,0,4,5,0,5,1,1,5,6,1,6,2,2,6,7,2,7,3,3,7,4,3,4,0]:st.add_vertex(a[i])
	st.generate_normals()
	var plinth:=MeshInstance3D.new()
	plinth.name="TerrainSetConcreteFoot"
	plinth.mesh=st.commit()
	plinth.material_override=_material(Color("#898581"),.0,.86)
	base.add_child(plinth)
	var foot:=CollisionShape3D.new()
	var shape:=ConvexPolygonShape3D.new()
	shape.points=a
	foot.shape=shape
	base.add_child(foot)
	var steel:=_material(Color("#414944"),.48,.69)
	var stock:=Node3D.new()
	stock.name="PremadeInspectedParts"
	base.add_child(stock)
	if def[3]:
		var src:=KIT.instantiate()
		_add_part(src,stock,"ServicePole",Vector3.ZERO)
		_add_part(src,stock,"TopCap",Vector3(0.,4.86,0.))
		_add_part(src,stock,"PorcelainSocket",Vector3(0.,4.36,0.))
		_add_part(src,stock,"LowerBand",Vector3(0.,.22,0.))
		if def[4]:
			_add_part(src,stock,"IsolatedTransformer",Vector3(0.,3.03,.096))
			_box(base,"TransformerBracket",Vector3(0.,3.01,.055),Vector3(.134,.054,.183),steel,false)
			_box_collision(base,Vector3(0.,3.117,.130),Vector3(.178,.298,.218))
		src.free()
		var mastshape:=CollisionShape3D.new()
		var cylinder:=CylinderShape3D.new()
		cylinder.radius=.071
		cylinder.height=5.
		mastshape.shape=cylinder
		mastshape.position.y=2.5
		base.add_child(mastshape)
		_box_collision(base,Vector3(0.,4.358,.051),Vector3(.156,.108,.266))
		_box_collision(base,Vector3(-.00035,4.93,0.),Vector3(.1913,.321,.031))
	else:
		_box(base,"BlankedCabinet",Vector3(0.,.49,0.),Vector3(.76,.85,.49),steel,true)
		_box(base,"CabinetToe",Vector3(0.,.035,0.),Vector3(.69,.07,.44),steel,false)
		_box(base,"WeatherCover",Vector3(0.,.935,0.),Vector3(.83,.059,.59),steel,false)
		var trim:=_material(Color("#232927"),.25,.77)
		_box(base,"RecessedLatch",Vector3(.22,.50,.253),Vector3(.071,.13,.022),trim,false)
		for i in 5:
			_box(base,"Louvre",Vector3(0.,.69+.033*i,.253),Vector3(.42,.013,.016),trim,false)
	placed.append({"name":base.name,"probes":row.checks,"toes":row.corners,"old_heights":row.heights,
		"surface_relief":float(row.high)-float(row.low),"premade_count":stock.get_child_count()})
