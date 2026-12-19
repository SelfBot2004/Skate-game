extends SceneTree
## Detached native generators, no world mount or extra floors.
const OLD:=preload("res://examples/breakwater_r74/n04_join/n04_y05_join.gd")
const VA:=preload("res://examples/breakwater_r74/va_y04/va_y04_ground.gd")
func vec(a:Array)->Vector2:return Vector2(a[0],a[1])
func p(a:Vector3)->Array:return [a.x,a.y,a.z]

func _initialize()->void:
	var t:=OLD.new()
	var va:=VA.new()
	t.grid=t.load_json(t.TERRAIN).grid
	t.n04_spans.assign([Vector2(17,65),Vector2(76,110),Vector2(139,165)])
	if not t._basin_prepare(t._basin_road_configuration()) or not va.prepare_workshop() or not va.prepare_approach():
		t.free();va.free();quit(1);return
	var old_walk:Dictionary={}
	for s:Vector2 in [Vector2(17,65),Vector2(76,110)]:
		var portal:=62. if s.x==17. else 81.
		var result:=t._basin_build(s)
		var pins:Dictionary={}
		for i:int in result.parts.RightFootway.coords.size():
			var uv:Vector2=result.parts.RightFootway.coords[i]
			if absf(uv.x-portal)>.0001:continue
			pins["%.2f"%uv.y]=p(result.parts.RightFootway.faces[i])
		if pins.size()!=2:
			t.free();va.free();quit(1);return
		var tangent:Vector2=t.n04_right_at(portal)
		old_walk["%.0f"%portal]={"edges":pins,"forward":[tangent.y,-tangent.x]}
	t.free()

	var g:Dictionary=va.grid
	var s0:float=g.step
	var ox:float=g.x_origin
	var oz:float=g.z_origin
	# Actual authoring VA old stub triangles across both proposed crossing edges.
	for ix:int in range(floori((-85.-ox)/s0),ceili((-81.-ox)/s0)):
		for iz:int in range(floori((210.-oz)/s0),ceili((219.-oz)/s0)):
			var x:=ox+ix*s0
			var z:=oz+iz*s0
			var a:=Vector3(x,va.macro(x,z),z)
			var b:=Vector3(x+s0,va.macro(x+s0,z),z)
			var c:=Vector3(x,va.macro(x,z+s0),z+s0)
			var d:=Vector3(x+s0,va.macro(x+s0,z+s0),z+s0)
			va.cut_additional([[a,b,c],[b,d,c]],Rect2(x,z,s0,s0))
	var tris:Array=[]
	for i:int in range(0,va.approach.size(),3):
		tris.append([p(va.approach[i]),p(va.approach[i+1]),p(va.approach[i+2])])
	print("N04_NATIVE_WALK_PORTALS "+JSON.stringify({"old_walk":old_walk,"native_va_substrate":tris}))
	va.free()
	quit(0 if not tris.is_empty() else 1)
