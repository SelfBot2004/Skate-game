extends "res://examples/breakwater_r74/n12_west_approach/n12_west_approach.gd"
## Authored staff driveway, not an open link to J12 or P01's manoeuvring aisle.
const DRIVE:="N10StaffParkingHeld"
func _batch_cut_at(row:Dictionary,side:float,s:float)->float:
	if row.id==DRIVE:return 3.04
	return super._batch_cut_at(row,side,s)
