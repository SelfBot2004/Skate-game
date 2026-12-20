extends SceneTree
## No scene required. An unproven route must reject without sampling geometry
## or changing a collision layer.
const Trial := preload("res://tests/w402_east_guarded_stock_traverse.gd")
var failures: Array = []

func _initialize()->void: probe.call_deferred()

func probe()->void:
	var a:=Trial.new()
	var unverified:bool=await a.run_verified(self,false)
	var kept:bool=not unverified and a.check_count==1 and a.trials.is_empty()
	failures.append("synthetic existing gate failure")
	var b:=Trial.new()
	var bad:bool=await b.run_verified(self,true)
	kept=kept and not bad and b.check_count==1 and b.trials.is_empty()
	print("W402_EAST_STOCK_LOCK_NEGATIVE ",JSON.stringify({"passed":kept,"traversals_started":a.trials.size()+b.trials.size(),"negative_controls":2}))
	quit(0 if kept else 1)
