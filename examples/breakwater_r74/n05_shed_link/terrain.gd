extends "res://examples/breakwater_r74/n05_welfare_bounded/terrain.gd"
## Replace only the two old masked pieces in this opt-in fixture.
const JOIN := "N05ShedContinuous"
const WEST := "N05WelfareBoundedEast"
const EAST := "N05ShedApproach"
const LINK := "res://examples/breakwater_r74/n05_shed_link/spans.json"
func _batch_sources()->PackedStringArray:
	var files:=super._batch_sources()
	files.append(LINK)
	return files
func _batch_manifest_entries(path:String)->Variant:
	var old:Variant=super._batch_manifest_entries(path)
	if not old is Array:return old
	return old.filter(func(row):return row.id!=WEST and row.id!=EAST)
func _batch_center(row:Dictionary,s:float)->Vector3:
	var p:=super._batch_center(row,s)
	if row.id!=JOIN:return p
	var d:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return p+.75*(1.-smoothstep(163.75,172.75,s))*Vector3(-d.z,0.,d.x).normalized()
func _batch_pave_at(row:Dictionary,side:float,s:float)->float:
	if row.id==JOIN and side>=0.:
		return lerpf(2.75+N02_KERB_M+BATCH_SHOULDER,float(row.left_pave_m),smoothstep(168.5,173.75,s))
	return super._batch_pave_at(row,side,s)
func _batch_cut_at(row:Dictionary,side:float,s:float)->float:
	if row.id==JOIN:
		return lerpf(3.29,super._batch_cut_at(row,side,s),smoothstep(168.5,173.75,s))
	return super._batch_cut_at(row,side,s)
func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=JOIN:return super._batch_stations(row,span)
	var west:=row.duplicate(false)
	west.id=WEST
	west.left_cut_m=3.29
	west.right_cut_m=3.29
	var east:=row.duplicate(false)
	east.id=EAST
	var pins:Array[float]=[]
	for s:float in super._batch_stations(west,Vector2(160.75,166.25)):
		if s<=163.5:pins.append(s)
	for s:float in super._batch_stations(row,span):
		if s>163.5 and s<174.25:pins.append(s)
	for s:float in super._batch_stations(east,Vector2(169.,177.)):
		if s>=174.25:pins.append(s)
	return pins
