extends SceneTree
const INSTALL := preload("res://examples/breakwater_r74/west_wrapped_stock/west_wrapped_stock.gd")
const SOURCE := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"

class PreviewTerrain:
	extends Node3D
	var generated:=true

func _initialize()->void:
	run.call_deferred()

func make_surface()->StaticBody3D:
	var grid:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SOURCE)).grid
	var size:=float(grid.step)
	var origin:=Vector2(grid.x_origin,grid.z_origin)
	var used:={}
	for key:String in INSTALL.PLACEMENTS:
		var p:Vector2=INSTALL.PLACEMENTS[key][1]
		var cell:Vector2i=Vector2i(((p-origin)/size).floor())
		for y in range(cell.y-1,cell.y+2):
			for x in range(cell.x-1,cell.x+2):
				used[Vector2i(x,y)]=true
	var points:=PackedVector3Array()
	for cell:Vector2i in used:
		var x:=cell.x
		var z:=cell.y
		var xy:=origin+Vector2(cell)*size
		var rows:Array=grid.rows_z_cols_x
		var h:Array=[rows[z][x],rows[z][x+1],rows[z+1][x],rows[z+1][x+1]]
		if null in h:continue
		var a:=Vector3(xy.x,h[0],xy.y)
		var b:=Vector3(xy.x+size,h[1],xy.y)
		var c:=Vector3(xy.x,h[2],xy.y+size)
		var d:=Vector3(xy.x+size,h[3],xy.y+size)
		points.append_array(PackedVector3Array([a,b,c,b,d,c]))
	var ground:=StaticBody3D.new()
	ground.name="MacroFormationCollision"
	var collider:=CollisionShape3D.new()
	var mesh:=ConcavePolygonShape3D.new()
	mesh.set_faces(points)
	collider.shape=mesh
	ground.add_child(collider)
	return ground

func run()->void:
	var fixture:=Node3D.new()
	root.add_child(fixture)
	var terrain:=PreviewTerrain.new()
	terrain.name="R74Terrain"
	fixture.add_child(terrain)
	var body:=make_surface()
	terrain.add_child(body)
	var layer:=INSTALL.new()
	fixture.add_child(layer)
	for f in range(10):await physics_frame
	var count:=layer.get_child_count()
	var props:=0
	var errors:Array[String]=[]
	if not layer.installed or count!=7:errors.append("Compact install failed: "+layer.reason)
	for group:Node3D in layer.get_children():
		if group.get_meta("asset_register","")!="A151":errors.append("Missing original asset ID")
		if not group.find_children("*","CollisionObject3D",true,false).is_empty():errors.append("Unexpected collision")
		var meshes:=group.find_children("*","MeshInstance3D",true,false)
		if meshes.size()!=17:errors.append("Missing pallet visual part")
		props+=meshes.size()
		var point:=group.global_position
		var hit:=layer.ray(point)
		if hit.is_empty() or hit.collider!=body:errors.append("Pallet does not clear its floor")
	print("WEST_WRAPPED_STOCK_COMPACT "+JSON.stringify({"scope":"SAMPLED_MATCHING_SURVEY_GRID_NOT_FULL_WORLD","count":count,"visual_parts":props,"support":layer.witness,"errors":errors}))
	quit(int(not errors.is_empty()))
