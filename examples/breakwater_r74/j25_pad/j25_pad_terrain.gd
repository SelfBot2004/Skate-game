extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Isolated acute R401/R405 merge witness, preserving all inherited geometry.
const INPUT := "res://examples/breakwater_r74/j25_pad/j25-surface.json"
const DOMAIN := Rect2(-395.,203.99,22.,31.02)
const FINISH := preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
@export var junction_surface_path := INPUT
@export var junction_surface_domain := DOMAIN
@export var junction_terminal_count := 2
@export var junction_area_limit_m2 := 360.
var j25_parts := {}
var j25_cut_cells := {}
var j25_examined := false
var j25_pad_ready := false
var j25_terminals: Array = []

func _ready() -> void:
	super._ready()
	if not generated or j25_parts.is_empty():return
	for part:String in j25_parts:
		var id:="J25Pad"+part
		_emit_n02_part(id,j25_parts[part])
		if part=="Carriageway":get_node(id).material_override=FINISH
	j25_pad_ready=true

func _prepare_j25()->void:
	var d:=load_json(junction_surface_path)
	if d.get("regions",{}).size()!=5 or d.get("formation_xz",[]).size()<3 or d.get("terminals",[]).size()!=junction_terminal_count:
		return
	var boundary:=PackedVector2Array()
	for xy:Array in d.formation_xz:
		var p:=Vector2(xy[0],xy[1])
		if not p.is_finite() or not junction_surface_domain.has_point(p):return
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
				if not p.is_finite() or not junction_surface_domain.has_point(Vector2(p.x,p.z)) or p.y < .5 or p.y > 1.5:return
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
	var source_cuts:Array=[]
	if d.has("cut_tiles_xz"):
		if not d.cut_tiles_xz is Array or d.cut_tiles_xz.size()>1800:return
		for tile:Array in d.cut_tiles_xz:
			if tile.size()!=3:return
			var cut:Array=[]
			for q:Array in tile:
				if q.size()!=2:return
				var p:=Vector2(q[0],q[1])
				if not p.is_finite() or not junction_surface_domain.has_point(p):return
				cut.append(Vector3(p.x,0.,p.y))
			source_cuts.append(cut)
	else:
		for i:int in range(0,tris.size(),3):
			var cut:Array=[]
			for j:int in 3:
				var q:=boundary[tris[i+j]]
				cut.append(Vector3(q.x,0.,q.y))
			source_cuts.append(cut)
	for cut:Array in source_cuts:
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
	if absf(projected-cut_area)>.085 or cut_area<300. or cut_area>junction_area_limit_m2 or cuts.is_empty():return
	j25_parts=parts
	j25_cut_cells=cuts
	j25_terminals=d.terminals

func cut_additional(polys:Array,cell:Rect2)->Array:
	var out:=super.cut_additional(polys,cell)
	if not j25_examined:
		j25_examined=true
		_prepare_j25()
	if j25_cut_cells.is_empty() or not junction_surface_domain.intersects(cell,true):return out
	var key:=Vector2i(((cell.position-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)).round())
	for cut:Dictionary in j25_cut_cells.get(key,[]):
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
