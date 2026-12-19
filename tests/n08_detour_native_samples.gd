extends SceneTree
## Read-only survey: sample existing Godot scenes separately, leaving every cap in place.
const CASES := {
	"base": "res://examples/breakwater_r74/BreakwaterR74N04QA.tscn",
	"lower": "res://examples/breakwater_r74/BreakwaterR74N08LowerClosedQA.tscn",
	"south": "res://examples/breakwater_r74/BreakwaterR74N08SouthClosedQA.tscn",
}
var failed := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:
		quit(2)
		return
	var specs:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not specs is Dictionary:
		quit(2)
		return
	var result:={}
	for key:String in CASES:
		var scene: Node3D=load(CASES[key]).instantiate()
		root.add_child(scene)
		for i in 8:await physics_frame
		var out:Array=[]
		for xy:Array in specs[key]:
			var above:=Vector3(xy[0],8.,xy[1])
			var below:=Vector3(xy[0],-5.,xy[1])
			var p:=PhysicsRayQueryParameters3D.create(above,below,1)
			var hit:=root.world_3d.direct_space_state.intersect_ray(p)
			if hit.is_empty():
				out.append(null)
				failed=true
			else:
				out.append([str(hit.collider.get_parent().name),str(hit.collider.name),hit.position.y])
		var footprints:={}
		if key!="base":
			var holds:Node=scene.get_node("E05WestHolds")
			if not holds.closed_ready or holds.installed.size()!=2:
				failed=true
			for spec:Dictionary in holds.installed.values():
				var poly:Array=[]
				for p:Vector2 in spec.footprint:poly.append([p.x,p.y])
				footprints[spec.id]=poly
		var macro_owners:=scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()
		failed=failed or macro_owners!=1
		result[key]={"samples":out,"caps":footprints,"macro_owners":macro_owners}
		scene.free()
	print("N08_DETOUR_NATIVE ",JSON.stringify(result))
	quit(int(failed))
