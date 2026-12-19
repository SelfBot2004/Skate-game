extends "res://examples/breakwater_r74/w6_b21_workshop/w6_b21_terrain.gd"
## Prototype a long, capped, flush shoulder approach without enlarging its cut.
const GRADE_ID := "B21WorkshopMiddle"
const RAMP_START_M := 37.75
const RAMP_END_M := 41.75

func walk_point(row: Dictionary, s: float, u: float) -> Vector3:
	if row.id != GRADE_ID or s <= RAMP_START_M:
		return super.walk_point(row, s, u)
	var p := walk_xz(row, s, u)
	var ground := macro_y(p)
	var half: float = row.half
	var side := absf(u)
	var top := macro_y(walk_xz(row, s, 0.)) + .085 - u*.012
	if side > half:
		top += lerpf(0., .006, smoothstep(half, half+.04, side))
	if side > half+.106:
		top = lerpf(top, ground, clampf(inverse_lerp(half+.106, half+WALK_KERB_M, side), 0., 1.))
	var blend := smoothstep(RAMP_START_M, RAMP_END_M, s)
	return Vector3(p.x, lerpf(top, ground, blend), p.y)
