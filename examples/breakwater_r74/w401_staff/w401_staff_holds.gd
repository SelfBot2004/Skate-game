extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## Solid works panels on the temporary pedestrian cut-offs.
func _install() -> void:
	if closed_ready: return
	var t := get_parent().get_node("R74Terrain")
	if t.walk_rows.size()!=5: return
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	native_prefix="west_walk"
	for id: String in t.walk_rows:
		var info: Dictionary=t.walk_rows[id]
		route=info.route
		for is_start: bool in [true,false]:
			var at: float=info.start+.22 if is_start else info.end-.22
			var mid: Vector2=t.walk_xz(info,at,0.)
			var n: Vector2=t.walk_axis(info,at)
			var along:=Vector2(n.y,-n.x)
			var half: float=info.half+.26
			var hull:=PackedVector2Array([mid-n*half-along*DEPTH*.5,mid+n*half-along*DEPTH*.5,
				mid+n*half+along*DEPTH*.5,mid-n*half+along*DEPTH*.5])
			var bottom:=INF
			for sample: float in [-1.,-.5,0.,.5,1.]:
				var p: Vector3=t.walk_point(info,at,half*sample)
				bottom=minf(bottom,p.y)
			var panel_id := id+("StartHold" if is_start else "EndHold")
			_network_panel({"id":panel_id,"xz":mid,"axis":n,
				"bottom":bottom-.14,"width":half*2.,"station":at,"footprint":hull})
			for label: Label3D in get_node(panel_id).find_children("*","Label3D",false,false):
				label.text = "STAFF FOOTWAY CLOSED" if info.route=="W401" else "FOOTWAY CLOSED"
	closed_ready=installed.size()==10
