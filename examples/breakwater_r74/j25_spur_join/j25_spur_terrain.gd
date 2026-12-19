extends "res://examples/breakwater_r74/j25_pad/j25_pad_terrain.gd"

func _batch_manifest_entries(path:String)->Variant:
	var rows:Variant=super._batch_manifest_entries(path)
	if not rows is Array:return rows
	# Reuse one shared merge surface where this isolated companion already
	# mounts the same spur: never install a second owner under it.
	return rows.filter(func(r:Variant)->bool:return not r is Dictionary or r.get("id")!="ReserveR401Spur")
