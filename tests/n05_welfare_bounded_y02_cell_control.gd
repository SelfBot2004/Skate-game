extends SceneTree
## A/B generation-kernel check: no new cut modifies the grid bins near Y02.
const OLD := preload("res://examples/breakwater_r74/n06_reprofile/n06_reprofile_terrain.gd")
const NEW := preload("res://examples/breakwater_r74/n05_welfare_bounded/terrain.gd")
const DIR:="res://examples/breakwater_r74/road_batch/"
const BASE := [
	"res://examples/breakwater_r74/road_batch/connectors_spans.json",
	"res://examples/breakwater_r74/road_batch/east_spans.json",
	"res://examples/breakwater_r74/road_batch/industrial_spans.json",
	"res://examples/breakwater_r74/road_batch/north_spans.json",
	"res://examples/breakwater_r74/road_batch/south_spans.json",
	"res://examples/breakwater_r74/road_batch/north_service_phase2.json",
	"res://examples/breakwater_r74/road_batch_followup/east_spans.json",
]
func _initialize()->void:
	var before:=OLD.new()
	var after:=NEW.new()
	for terrain:Node in [before,after]:
		terrain.batch_allows=PackedStringArray(BASE)
		terrain.grid=terrain.load_json(terrain.TERRAIN).grid
		terrain._batch_load()
	var cells:Array=before._batch_cells(Rect2(Vector2(-225.5,92.),Vector2(16.,16.)))
	var delta:Array[Vector2i]=[]
	for key:Vector2i in cells:
		if before._batch_bins.get(key,[])!=after._batch_bins.get(key,[]):delta.append(key)
	print("N05_Y02_CELLS ",JSON.stringify({"traced_y02_bins":cells.size(),"changed_bins":delta,
		"before_rejected":before.batch_rejected,"after_rejected":after.batch_rejected}))
	before.free()
	after.free()
	quit(int(not delta.is_empty()))
