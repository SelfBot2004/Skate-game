extends SceneTree

func _initialize() -> void:
	run.call_deferred()

const TERRAIN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"
var grid: Dictionary

func ground(at: Vector2) -> float:
	var local := (at - Vector2(grid.x_origin, grid.z_origin)) / float(grid.step)
	var i := floori(local.x)
	var j := floori(local.y)
	var x := local.x - i
	var z := local.y - j
	var r: Array = grid.rows_z_cols_x
	var a: float = r[j][i]
	var b: float = r[j][i+1]
	var c: float = r[j+1][i]
	var d: float = r[j+1][i+1]
	return a+(b-a)*x+(c-a)*z if x+z<=1.0 else d+(c-d)*(1.0-x)+(b-d)*(1.0-z)

func run() -> void:
	grid = JSON.parse_string(FileAccess.get_file_as_string(TERRAIN)).grid
	var cls: GDScript = load("res://examples/breakwater_r74/north_interior_yard/north_interior_yard.gd")
	var scene = cls.new()
	root.add_child(scene)
	var passed: bool = scene.install(ground)
	var footprints := []
	var model_count := 0
	for row: Dictionary in scene.installed:
		model_count += int(row.count)
		var b: AABB = row.aabb
		passed = passed and absf(b.position.y - row.ground) < .0005
		passed = passed and b.has_volume()
		footprints.append({"id":row.id,"bounds":[b.position.x,b.position.z,b.end.x,b.end.z],
			"native_size":[row.native_size.x,row.native_size.y,row.native_size.z],"ground_y":row.ground,"model_count":row.count})
	var collisions: int = scene.find_children("*", "CollisionObject3D", true, false).size()
	passed = passed and collisions == 0 and footprints.size() == 12 and model_count == 24
	passed = not scene.install(ground) and passed
	print("NORTH_YARD ", JSON.stringify({"pass":passed,"groups":footprints,"models":model_count,"collision_objects":collisions}))
	quit(int(not passed))
