extends "res://examples/breakwater_r74/lu02_native/lu02_native_terrain.gd"
## No additional bulk terrain or physics bodies except the exact inherited
## H03 shell in its existing cut. All opt-ins are private QA only.

func _h03_fixture_enabled() -> bool:
	return true
