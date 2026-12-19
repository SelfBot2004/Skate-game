extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Isolated acute R401/R404 merge witness, preserving all inherited geometry.
const INPUT := "res://examples/breakwater_r74/j24_pad/j24-surface.json"
const DOMAIN := Rect2(-385.101,262.399,15.102,8.352)
const FINISH := preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
var j24_parts := {}
var j24_cut_cells := {}
var j24_examined := false
var j24_pad_ready := false
var j24_terminals: Array = []

func _ready() -> void:
	super._ready()
	if not generated or j24_parts.is_empty():return
	for part:String in j24_parts:
		var id:="J24Pad"+part
		_emit_n02_part(id,j24_parts[part])
		if part=="Carriageway":get_node(id).material_override=FINISH
	j24_pad_ready=true

func _prepare_j24()->void:
	var d:=load_json(INPUT)
	if d.get("regions",{}).size()!=5 or d.get("formation_xz",[]).size()<3 or d.get("terminals",[]).size()!=3:
		return
	var boundary:=PackedVector2Array()
	for xy:Array in d.formation_xz:
		var p:=Vector2(xy[0],xy[1])
		if not p.is_finite() or not DOMAIN.has_point(p):return
		boundary.append(p)
	var tris:=Geometry2D.triangulate_polygon(boundary)
	if tris.size()<3:return
	var parts:={}
	var projected:=0.
	for part:String in d.regions:
		if part not in ["Carriageway","KerbToe","Kerb","ServiceShoulder","Feather"]:return
		var mesh:={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
		var buf:Array=d.regions[part]
		if buf.size()<3 or buf.size()%3!=0:return
		for k:int in range(0,buf.size(),3):
			var tri:=[]
			for j:int in 3:
				var a:Array=buf[k+j]
				var p:=Vector3(a[0],a[1],a[2])
				if not p.is_finite() or not DOMAIN.has_point(Vector2(p.x,p.z)) or p.y < .5 or p.y > 1.5:return
				tri.append(p)
			var a:Vector3=tri[0]
			var b:Vector3=tri[1]
			var c:Vector3=tri[2]
			var dy:float=(c-a).cross(b-a).y
			projected+=absf(dy)*.5
			if absf(dy)<1e-10:continue
			if dy<0.:tri.reverse()
			for p:Vector3 in tri:
				mesh.faces.append(p)
				mesh.coords.append(Vector2(p.x,p.z))
		if mesh.faces.is_empty():return
		parts[part]=mesh
	var cuts:={}
	var cut_area:=0.
	for i:int in range(0,tris.size(),3):
		var cut:=[]
		for j:int in 3:
			var q:=boundary[tris[i+j]]
			cut.append(Vector3(q.x,0.,q.y))
		var a:Vector3=cut[0]
		var b:Vector3=cut[1]
		var c:Vector3=cut[2]
		var dy:float=(c-a).cross(b-a).y
		cut_area+=absf(dy)*.5
		if absf(dy)<1e-9:continue
		if dy<0.:cut.reverse()
		var box:=_poly_box(cut)
		for key:Vector2i in _batch_cells(box):
			if not cuts.has(key):cuts[key]=[]
			cuts[key].append({"verts":cut,"bounds":box})
	if absf(projected-cut_area)>.085 or cut_area<66. or cut_area>70. or cuts.is_empty():return
	j24_parts=parts
	j24_cut_cells=cuts
	j24_terminals=d.terminals

func cut_additional(polys:Array,cell:Rect2)->Array:
	var out:=super.cut_additional(polys,cell)
	if not j24_examined:
		j24_examined=true
		_prepare_j24()
	if j24_cut_cells.is_empty() or not DOMAIN.intersects(cell,true):return out
	var key:=Vector2i(((cell.position-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)).round())
	for cut:Dictionary in j24_cut_cells.get(key,[]):
		var next:=[]
		for poly:Array in out:
			if not cut.bounds.intersects(_poly_box(poly),true):
				next.append(poly)
				continue
			var inside:=poly
			var outside:=[]
			for j:int in 3:
				var a:Vector3=cut.verts[j]
				var b:Vector3=cut.verts[(j+1)%3]
				var cap:=_clip_line(inside,a,b,-1.)
				if _has_area(cap):outside.append(cap)
				inside=_clip_line(inside,a,b,1.)
				if inside.size()<3:break
			if _has_area(inside):next.append_array(outside)
			else:next.append(poly)
		out=next
	return out
