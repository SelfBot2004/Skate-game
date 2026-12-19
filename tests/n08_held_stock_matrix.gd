extends "res://tests/breakwater_r74_road_batch_stock.gd"
## Calls the unchanged stock ride/probes. Wider coverage is opt-in, never a release gate waiver.
func trial_cases(length_m:float)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if length_m<50.:
		push_error("This N08 matrix requires the intact long held preview.")
		return result
	for dir:float in [-1.,1.]:
		for side:float in [-1.7,0.,1.7]:
			for speed:float in [2.24,4.15]:
				result.append({"dir":dir,"speed":speed,"side":side,"kind":"held"})
			for speed:float in [3.32,4.82]:
				result.append({"dir":dir,"speed":speed,"side":side,"kind":"coast"})
			result.append({"dir":dir,"speed":4.82,"side":side,"kind":"brake"})
	return result
