extends SceneTree
const Component := preload("res://examples/breakwater_r74/r401_street_details/r401_street_details.gd")
class TerrainMock extends Node3D:
	var road_rows=[{"id":"R401SouthDual","road":"R401","section":"dual","width_m":7.3,"start_m":13.25,"end_m":38.75}]
	func batch_center_at(_id:String,s:float)->Vector3: return Vector3(s,.01*s,0.)
	func batch_right_at(_id:String,_s:float)->Vector2: return Vector2(0.,1.)
	func batch_surface_y(_id:String,s:float,u:float)->float: return .01*s-.02*absf(u)

func _initialize() -> void: run.call_deferred()

func run()->void:
	var host:=Node3D.new()
	var source:=TerrainMock.new()
	source.name="R74Terrain"
	host.add_child(source)
	var detail:=Component.new()
	host.add_child(detail)
	root.add_child(host)
	var yes:bool=detail.fixture_ready and detail.dashes.size()==3 and detail.installed.size()==16
	var front:int=0
	for row:Dictionary in detail.installed:
		var mm:MeshInstance3D=row.mesh
		var verts:PackedVector3Array=mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,verts.size(),3):
			front+=int((verts[i+1]-verts[i]).cross(verts[i+2]-verts[i]).y<0.)
			yes=yes and (verts[i+1]-verts[i]).cross(verts[i+2]-verts[i]).y<0.
	print("R401_DETAILS_KERNEL "+JSON.stringify({"ok":yes,"meshes":detail.installed.size(),"upward_faces":front}))
	quit(0 if yes else 1)
