extends "res://examples/breakwater_r74/n05_shed_link/terrain.gd"

const MERGED := "N05StoresShedContinuous"
const STORES := "N05StoresApproach"
const STORES_LINK := "res://examples/breakwater_r74/n05_stores_join/spans.json"

func _batch_sources()->PackedStringArray:
	var files:=super._batch_sources()
	files.append(STORES_LINK)
	return files

func _batch_manifest_entries(path:String)->Variant:
	var old:Variant=super._batch_manifest_entries(path)
	if not old is Array:return old
	return old.filter(func(row):return row.id!=STORES and row.id!=JOIN)

func _batch_center(row:Dictionary,s:float)->Vector3:
	var p:=super._batch_center(row,s)
	if row.id!=MERGED:return p
	var d:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return p+.75*smoothstep(153.,158.5,s)*(1.-smoothstep(163.75,172.75,s))*Vector3(-d.z,0.,d.x).normalized()

func _compact_weight(s:float)->float:
	return smoothstep(153.25,158.,s)*(1.-smoothstep(168.5,173.75,s))

func _batch_pave_at(row:Dictionary,side:float,s:float)->float:
	if row.id==MERGED and side>=0.:
		return lerpf(float(row.left_pave_m),2.75+N02_KERB_M+BATCH_SHOULDER,_compact_weight(s))
	return super._batch_pave_at(row,side,s)

func _batch_cut_at(row:Dictionary,side:float,s:float)->float:
	var cut:=super._batch_cut_at(row,side,s)
	return lerpf(cut,3.29,_compact_weight(s)) if row.id==MERGED else cut

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	if row.id!=MERGED:return super._batch_stations(row,span)
	var stores:=row.duplicate(false)
	stores.id=STORES
	var shed:=row.duplicate(false)
	shed.id=JOIN
	var pins:Array[float]=[]
	for s:float in super._batch_stations(stores,Vector2(148.,158.)):
		if s<=152.75:pins.append(s)
	for s:float in super._batch_stations(row,span):
		if s>152.75 and s<162.5:pins.append(s)
	for s:float in super._batch_stations(shed,Vector2(160.75,177.)):
		if s>=162.5:pins.append(s)
	return pins
