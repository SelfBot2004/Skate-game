extends "res://tests/breakwater_r74_road_batch_stock.gd"
## One bounded known-witness scenario and opposite-direction control, on exact asphalt.
var samples:Array[Dictionary]=[]
var before:Dictionary={}
var case_index:=-1
func trial_cases(length_m:float)->Array[Dictionary]:
	if length_m<50.:
		return []
	return [{"dir":-1.,"speed":4.82,"side":0.,"kind":"brake"},{"dir":1.,"speed":4.82,"side":0.,"kind":"brake"}]
func values(v:Vector3)->Array[float]:
	return [v.x,v.y,v.z]
func before_ride_tick(r:SkateRider,tick:int,station:float,_kind:String)->void:
	if tick==0:
		case_index+=1
		samples.clear()
	before={"tick":tick,"station_before":station,"floor_before":r.is_on_floor(),"floor_normal_before":values(r.get_floor_normal()),
		"vel_before":values(r.velocity),"position_before":values(r.global_position),"throttle_before":r.throttle,"steer_before":r.steer,
		"floor_snap_m":r.floor_snap_length}
func after_ride_tick(r:SkateRider,tick:int,_kind:String)->void:
	before.merge({"floor_after":r.is_on_floor(),"vel_after":values(r.velocity),"real_vel_after":values(r.get_real_velocity()),
		"position_after":values(r.global_position),"slide_contacts_after":r.get_slide_collision_count()})
	if not r.is_on_floor():
		before["same_floor_sweep"]=capsule(r)
	samples.append(before)
	if samples.size()>=3 and not samples[-2].floor_after:
		print("N08_RIDER_WINDOW ",JSON.stringify({"case":case_index,"lost_tick":tick-1,"window":samples.slice(samples.size()-3)}))
	if samples.size()>3:
		samples.pop_front()
