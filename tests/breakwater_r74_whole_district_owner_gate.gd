extends SceneTree
## Exact native face A/B proof. No fallback sampling of the design formula.
const QA := "res://examples/breakwater_r74/"
const FREIGHT := preload(QA+"BreakwaterR74FreightDistrictQA.tscn")
const BOWL := preload(QA+"BreakwaterR74H03BowlQA.tscn")
const WHOLE := preload(QA+"BreakwaterR74WholeDistrictQA.tscn")
const FREIGHT_PATHS := [
	"R74Terrain/MacroFormationCollision",
	"R74Terrain/StreetUnionFeatherCollision",
	"R74Terrain/LU02FreightPadSurface",
	"R74Terrain/WorkshopApronSurface",
	"R74Terrain/VA_Y04HeldApproachSurface",
	"StageK316/K316Path/Collision",
	"StageK316/K316Approach/Collision",
	"StageK316/BendPavement/Collision",
	"StageK316/BendFeather/Collision",
]
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		errors.append(label)

func grab(scene: Node3D,path:String) -> PackedVector3Array:
	var body := scene.get_node_or_null(path) as StaticBody3D
	if body==null: return PackedVector3Array()
	for child in body.get_children():
		if child is CollisionShape3D and child.shape is ConcavePolygonShape3D:
			var buf := child.shape.get_faces() as PackedVector3Array
			for i in buf.size(): buf[i] = child.to_global(buf[i])
			return buf
	return PackedVector3Array()

func run() -> void:
	var f := FREIGHT.instantiate() as Node3D
	root.add_child(f)
	await physics_frame
	var old: Dictionary = {}
	for name: String in FREIGHT_PATHS: old[name]=grab(f,name)
	var old_t := f.get_node("R74Terrain")
	ck(old_t.lu02_installed and old_t.enable_w6_tie_qa and not old_t.h03_generated,
		"standalone freight retains W6 and LU02 with unbuilt H03")
	root.remove_child(f)
	f.free()
	var b := BOWL.instantiate() as Node3D
	root.add_child(b)
	await physics_frame
	var b_t := b.get_node("R74Terrain")
	ck(b_t.h03_generated and not b_t.enable_w6_tie_qa,"standalone bowl retains H03 and not W6")
	var h03 := grab(b,"R74Terrain/H03Bowl/Collision")
	var old_perimeter := b.get_node("H03ClosedPerimeter").find_children("*","CollisionShape3D",true,false).size()
	root.remove_child(b)
	b.free()
	var w := WHOLE.instantiate() as Node3D
	root.add_child(w)
	await physics_frame
	var t := w.get_node("R74Terrain")
	var expected: bool = t.lu02_installed and t.h03_generated and t.enable_w6_tie_qa and t.stats.get("w6_closed_shared_terrain",false) and t.bend_generated
	ck(expected,"all exact surveyed districts built in one owner")
	ck(w.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro formation collider")
	ck(w.find_children("MacroFormation","MeshInstance3D",true,false).size()==1,"one macro formation draw mesh")
	ck(w.find_children("*","WorldEnvironment",true,false).size()==1,"one environment")
	ck(w.get_node("H03ClosedPerimeter").find_children("*","CollisionShape3D",true,false).size()==old_perimeter and old_perimeter>0,
		"same exact named held perimeter collision count")
	ck(w.get_node_or_null("LU02DispatchDressing")!=null and w.get_node_or_null("H03SumpDetail")!=null,
		"freight dressing and bowl inspection detail coexist")
	var counts: Dictionary = {}
	for path: String in FREIGHT_PATHS:
		var a := grab(w,path)
		counts[path]=a.size()/3
		ck(not a.is_empty() and old[path]==a,"identical active CP12 collision array: "+path)
	var o := grab(w,"R74Terrain/H03Bowl/Collision")
	counts["H03Bowl"]=o.size()/3
	ck(not o.is_empty() and o==h03,"identical active CP13 H03 collision array")
	print(JSON.stringify({"checks":checks,"errors":errors,"h03_guard_shapes":old_perimeter,"faces":counts}))
	quit(0 if errors.is_empty() else 1)
