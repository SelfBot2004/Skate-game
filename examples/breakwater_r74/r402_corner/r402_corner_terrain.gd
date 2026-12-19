extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
const TARGET := "R402EasedCorner"
const PORT_IN := 29.
const PORT_OUT := 43.
const SOURCE := "res://examples/breakwater_r74/r402_corner/r402_corner_spans.json"
const REPLACED := ["R402Middle","ReserveR402Upper"]
var emitted_r402_cuts: Array=[]

func _batch_sources()->PackedStringArray:
	var paths:=super._batch_sources()
	paths.append(SOURCE)
	return paths

func _batch_manifest_entries(path:String)->Variant:
	var rows:Variant=super._batch_manifest_entries(path)
	if not rows is Array:return rows
	return rows.filter(func(row:Variant)->bool:return not row is Dictionary or not row.get("id") in REPLACED)

func _batch_center(row:Dictionary,s:float)->Vector3:
	var prior:=super._batch_center(row,s)
	if row.id!=TARGET or s<=PORT_IN or s>=PORT_OUT:return prior
	var p:=super._batch_center(row,PORT_IN)
	var q:=super._batch_center(row,PORT_OUT)
	var a:=super._batch_center(row,PORT_IN+.001)-super._batch_center(row,PORT_IN-.001)
	var b:=super._batch_center(row,PORT_OUT+.001)-super._batch_center(row,PORT_OUT-.001)
	var D:=PORT_OUT-PORT_IN
	var pin_in:=Vector2(a.x,a.z).normalized()*D
	var pin_out:=Vector2(b.x,b.z).normalized()*D
	var u:float=(s-PORT_IN)/D
	var xz:Vector2=Vector2(p.x,p.z)*(2.*u*u*u-3.*u*u+1.)+pin_in*(u*u*u-2.*u*u+u)+Vector2(q.x,q.z)*(-2.*u*u*u+3.*u*u)+pin_out*(u*u*u-u*u)
	return Vector3(xz.x,prior.y,xz.y)

func _batch_stations(row:Dictionary,span:Vector2)->Array[float]:
	var stations:=super._batch_stations(row,span)
	if row.id==TARGET:
		for j:int in range(ceili((span.x-1.25)*8.),floori((span.y+1.25)*8.)+1):
			var s:=j/8.
			if stations.all(func(v:float):return absf(v-s)>=.014):stations.append(s)
		stations.sort()
	return stations

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	var created:=super._batch_build(row,span)
	if row.id==TARGET and not created.is_empty():emitted_r402_cuts=created.cuts
	return created
