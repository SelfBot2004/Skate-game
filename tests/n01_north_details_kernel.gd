extends SceneTree
const Detail=preload("res://examples/breakwater_r74/n01_north_details/n01_north_details.gd")
class FakeTerrain extends Node3D:
	var r401_central_installed:=true
	var r401_central_spans: Array[Vector2]=[Vector2(167.75,192.5)]
	func r401_central_center_at(s:float)->Vector3: return Vector3(s,.001*s,0.)
	func r401_central_right_at(_s:float)->Vector2: return Vector2(0.,1.)
	func r401_central_surface_y(s:float,u:float)->float: return .001*s-.020*absf(u)
func _initialize()->void: run.call_deferred()
func run()->void:
	var top:=Node3D.new()
	var terrain:=FakeTerrain.new(); terrain.name="R74Terrain"
	top.add_child(terrain)
	var dress:=Detail.new()
	top.add_child(dress)
	root.add_child(top)
	var pass_test:bool=dress.installed and dress.groups.size()==6 and dress.meshes.size()==29
	var faces:=0
	for part:MeshInstance3D in dress.meshes:
		var v:PackedVector3Array=part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,v.size(),3):
			pass_test=pass_test and (v[i+1]-v[i]).cross(v[i+2]-v[i]).y<0.
			faces+=1
	print("N01_DETAILS_KERNEL "+JSON.stringify({"passes":pass_test,"meshes":dress.meshes.size(),"surfaces":dress.groups.size(),"up_faces":faces,"error":dress.fixture_error}))
	quit(0 if pass_test else 1)
