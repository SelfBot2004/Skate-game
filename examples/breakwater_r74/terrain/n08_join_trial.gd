extends "res://examples/breakwater_r74/terrain/n08_south_closed.gd"
## Opt-in closed carriageway proof. The east side of the centre is a
## temporary shoulder, not a wheelchair or pedestrian route. The
## detached footway and local inlet are not connected by this fixture.
const JOIN_SPAN := Vector2(17.75,72.25)
const TEST_SHOULDER_APRON := 4.0

func _ready() -> void:
	n08_south_spans = [JOIN_SPAN]
	super._ready()

func _n08_span() -> Vector2:
	return JOIN_SPAN

func _n08_lamps() -> Array:
	return ["L-N08-01","L-N08-02","L-N08-03"]

func _e05_paving_prefix() -> String:
	return "N08JoinTrial"

func _e05_span_stat() -> String:
	# Not the staging ledger. Outer holds are the original lower start
	# and south end; both original separately capped scenes still exist.
	return "n08_trial_continuous_carriageway_m"

func _n08_retriangulate_south(span:Vector2) -> bool:
	return span == JOIN_SPAN

func _e05_east_apron(s:float) -> float:
	var narrow := smoothstep(35.,43.5,s)*(1.-smoothstep(46.5,55.,s))
	return lerpf(E05_PAVE,TEST_SHOULDER_APRON,narrow)
