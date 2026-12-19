extends "res://examples/breakwater_r74/terrain/n01_join_trial.gd"

const FULL := Vector2(80.50,211.)
const OLD_NORTH := Vector2(195.50,211.)
const OLD_NORTH_ID := "NorthN01S19550"
const TAPER_START := 188.50
const TAPER_END := 191.75
const NEAR_LAMP_MAINTENANCE := .18

func _closed_span()->Vector2:
	return FULL

func _closed_paving_prefix(_i:int)->String:
	return "N01NorthJoin"

func _closed_stat_key()->String:
	return "n01_north_join_continuous_m"

func _closed_pave_half_at(s:float,side:float)->float:
	var old:=super._closed_pave_half_at(s,side)
	if side<0. or s<=TAPER_START:return old
	return lerpf(old,_closed_half_width()+N02_KERB_M+NEAR_LAMP_MAINTENANCE,smoothstep(TAPER_START,TAPER_END,s))

func _closed_cut_half_at(s:float,side:float)->float:
	var old:=super._closed_cut_half_at(s,side)
	if side<0. or s<=TAPER_START:return old
	return lerpf(old,_closed_half_width()+.83,smoothstep(TAPER_START,TAPER_END,s))

func _r401_central_stations(span:Vector2)->Array[float]:
	var stations:=super._r401_central_stations(span)
	for at:float in [188.5,191.75,192.5,192.75,193.25,193.75,194.25,194.75,195.25,195.50]:
		if stations.all(func(x:float):return absf(x-at)>.01):stations.append(at)
	stations.sort()
	return stations

# Adaptor for the unchanged existing s211 batch closure policy.
func batch_center_at(_id:String,s:float)->Vector3:
	return r401_central_center_at(s)

func batch_right_at(_id:String,s:float)->Vector2:
	return r401_central_right_at(s)

func batch_surface_y(_id:String,s:float,u:float)->float:
	return _r401_central_surface_span(s,u,OLD_NORTH)

func old_north_row()->Dictionary:
	return {"id":OLD_NORTH_ID,"road":"N01","section":"right","start_m":OLD_NORTH.x,"end_m":OLD_NORTH.y,
		"width_m":7.3,"left_cut_m":4.48,"right_cut_m":6.26}
