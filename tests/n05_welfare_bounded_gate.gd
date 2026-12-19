extends "res://tests/n06_reprofile_terrain_gate.gd"
## Preserve a previously empty W6-B03 column as well as both nearby ramps' support.
func baseline_scene()->String:
	return "res://examples/breakwater_r74/n06_reprofile/BreakwaterN06ReprofileQA.tscn"
func candidate_scene()->String:
	return "res://examples/breakwater_r74/n05_welfare_bounded/BreakwaterN05WelfareBoundedQA.tscn"
func retained_span_ids()->Dictionary:
	var rows:=super.retained_span_ids()
	rows.merge(_read_manifest_files(PackedStringArray(["res://examples/breakwater_r74/n06_reprofile/n06_reprofile.json"])))
	return rows
func test_manifest_paths()->PackedStringArray:
	return PackedStringArray(["res://examples/breakwater_r74/n05_welfare_bounded/spans.json"])
func probes()->Dictionary:
	var all:=super.probes()
	var points:=PackedVector2Array()
	for i:int in 21:
		for j:int in 21:
			points.append(Vector2(-182.+(i-10)*.25,-38.+(j-10)*.25))
	all["W6-B03 rejected-link control"]=points
	return all

func require_authored_seat()->bool:
	return true

func geometry(scene:Node3D)->Dictionary:
	if require_authored_seat() and scene.name=="BreakwaterN05WelfareBoundedQA":
		var seat:=scene.get_node_or_null("N05Y02AuthoredSeat")
		check(seat!=null and seat.get_meta("authored_y02_seat_applied",false),["Y02 canonical authored seating verified on live terrain",seat.get_meta("seat_disposition","no validation applied") if seat!=null else "missing seat"])
	var inventory:=super.geometry(scene)
	var key:="Pass2WesternFreight/Y02GoodsBox2/CollisionShape3D#0"
	if inventory.has(key):
		var q:Array=inventory[key]
		var t:Transform3D=q[0]
		print("N05_REMOTE_DRESSING ",JSON.stringify([scene.name,t.origin.x,t.origin.y,t.origin.z,
			t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z,
			q[1],q[2],q[3],q[4].hex_encode()]))
	return inventory
