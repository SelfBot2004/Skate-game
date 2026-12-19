extends "res://examples/breakwater_r74/n07_b05_link/n07_b05_terrain.gd"

const BATCH = preload("res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd")
const HARD := Vector2(15.75, 101.99)

func _batch_stations(row: Dictionary, span: Vector2) -> Array[float]:
	if row.id != N07 or span != HARD:
		return super._batch_stations(row, span)
	var sampler := BATCH.new()
	sampler.grid = grid
	var start := row.duplicate(false)
	start.id = "N07StoreLaneWest"
	start.left_pave_m = 3.34
	start.left_cut_m = 3.83
	var finish := row.duplicate(false)
	finish.id = "N07TransitShedReturn"
	# Keep every interior vertex and merge only at existing 0.5 m raster rows.
	var result: Array[float] = []
	for s: float in sampler._batch_stations(start, span):
		if s < 17.0:
			result.append(s)
	for s: float in super._batch_stations(row, Vector2(16.25, 101.5)):
		if s >= 17.0 and s <= 100.5:
			result.append(s)
	for s: float in sampler._batch_stations(finish, span):
		if s > 100.5:
			result.append(s)
	sampler.free()
	return result
