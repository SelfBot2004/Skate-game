extends SceneTree
const Detail=preload("res://examples/breakwater_r74/n06_surface_detail/n06_surface_detail.gd")
class MockRoad extends Node3D:
	var road_rows=[{"road":"N06","survey_offset_m":-.75,"id":"N06CompactParallelService","start_m":148.75,"end_m":163.5},
		{"road":"N06","survey_offset_m":-.75,"id":"N06CompactEastOfLamp","start_m":168.75,"end_m":176.75}]
	func batch_center_at(_id:String,s:float)->Vector3: return Vector3(s,.01*s,-.75)
	func batch_right_at(_id:String,_s:float)->Vector2: return Vector2(0.,1.)
	func batch_surface_y(_id:String,s:float,u:float)->float: return .01*s-.02*absf(u)
func _initialize()->void: run.call_deferred()
func run()->void:
	var fixture:=Node3D.new()
	var test_road:=MockRoad.new()
	test_road.name="R74Terrain"
	fixture.add_child(test_road)
	var d:=Detail.new()
	fixture.add_child(d)
	root.add_child(fixture)
	var okay:bool=d.detail_ready and d.placed.size()==8
	var count:=0
	for f:Dictionary in d.placed:
		var v:PackedVector3Array=f.mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0,v.size(),3):
			okay=okay and (v[i+1]-v[i]).cross(v[i+2]-v[i]).y<0.
			count+=1
	print("N06_SURFACE_KERNEL "+JSON.stringify({"ok":okay,"faces":count,"pieces":d.placed.size(),"error":d.detail_error}))
	quit(0 if okay else 1)
