extends "res://examples/breakwater_r74/west_walk/west_walk_terrain.gd"
## The baseline's exact four ribbons still build first. This opt-in host adds
## four independently checked pieces on the same macro terrain owner.
const HERITAGE_SPANS := {
	"K701GateBend":["K7-01",4.25,17.5,3.5],
	"K701DistrictNorth":["K7-01",74.,97.,3.5],
	"K701DistrictMiddle":["K7-01",102.,126.,3.5],
	"K701DistrictSouth":["K7-01",131.,149.,3.5],
}

func _prepare_walks()->void:
	super._prepare_walks()
	var paths:={}
	for item:Dictionary in load_json(PLAN).get("items",[]):
		if item.id =="K7-01":paths[item.id]=item
	for id:String in HERITAGE_SPANS:
		var spec:Array=HERITAGE_SPANS[id]
		if not paths.has(spec[0]) or not is_equal_approx(float(paths[spec[0]].width),float(spec[3])):
			walk_rejected.append(id+": missing quoted survey width")
			continue
		var row:={"id":id,"route":spec[0],"start":spec[1],"end":spec[2],"half":float(spec[3])*.5,"axis":[]}
		var at:=0.
		var prior:=Vector2.INF
		for xy:Array in paths[spec[0]].points:
			var p:=Vector2(xy[0],xy[1])
			if prior.is_finite():at+=p.distance_to(prior)
			row.axis.append({"s":at,"p":p})
			prior=p
		var formed:=_walk_mesh(row)
		if formed.is_empty():
			walk_rejected.append(id+": malformed or joins held road")
			continue
		row.merge(formed)
		walk_rows[id]=row
		for cut:Dictionary in row.cuts:
			for key:Vector2i in _batch_cells(cut.bounds):
				if not _walk_cells.has(key):_walk_cells[key]=[]
				_walk_cells[key].append(cut)
func _walk_mesh(row:Dictionary)->Dictionary:
	var formed:=super._walk_mesh(row)
	if row.route!="K7-01" or formed.is_empty():return formed
	# Keep the exact full-width top field and pavement perimeter;
	# the centreline does not sit on an internal triangle boundary. To
	# keep acceptance samples fixed, rephase only the internal division.
	var deck:Dictionary=formed.pieces.Pavement
	for i:int in deck.coords.size():
		var uv:Vector2=deck.coords[i]
		if not is_zero_approx(uv.y):continue
		deck.coords[i]=Vector2(uv.x,.085)
		deck.faces[i]=walk_point(row,uv.x,.085)
	return formed
