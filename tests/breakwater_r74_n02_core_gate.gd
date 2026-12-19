extends SceneTree
const Stage := preload("res://examples/breakwater_r74/BreakwaterR74N02QA.tscn")
var errors: Array = []
var checks := 0
var rays := 0
var max_seam := 0.
var max_deviation := 0.
var space: PhysicsDirectSpaceState3D

func _initialize()->void: run.call_deferred()

func ck(ok:bool,what:Variant)->void:
	checks+=1
	if not ok and errors.size()<24: errors.append(what)

func ray(p:Vector2,skip:Array[RID]=[])->Dictionary:
	rays+=1
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,3.,p.y),Vector3(p.x,-2.,p.y),1,skip))

func zone(h:Dictionary)->String:
	if h.is_empty(): return ""
	return String(h.collider.get_parent().name) if String(h.collider.name)=="Collision" else String(h.collider.name)

func column(t:Node3D,s:float,u:float,expect:String)->void:
	var pt:Vector2=t._n02_xz(s,u)
	var h:=ray(pt)
	ck(zone(h)==expect,["surface owner",s,u,expect,zone(h)])
	if h.is_empty():return
	var dev:=absf(h.position.y-t.n02_surface_y(s,u))
	max_deviation=maxf(max_deviation,dev)
	ck(dev<.012,["native design height",s,u,dev])
	var after:=ray(pt,[h.rid])
	ck(after.is_empty() or absf(after.position.y-h.position.y)>.025,["duplicated ground",s,u,zone(h),zone(after)])

func run()->void:
	var g:=Stage.instantiate() as Node3D
	root.add_child(g)
	await physics_frame
	await physics_frame
	var t:=g.get_node("R74Terrain")
	space=root.world_3d.direct_space_state
	ck(t.n02_installed and t.h03_generated and t.lu02_installed and t.enable_w6_tie_qa,"native candidate and old components loaded")
	ck(g.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro terrain")
	ck(g.find_children("MacroFormation","MeshInstance3D",true,false).size()==1,"one macro visual")
	for i in 167:
		var s:=lerpf(t.n02_start_s+.182,t.n02_end_s-.179,(float(i)+.271)/167.)
		var w:float=t.n02_half_width_m
		var lp:float=t.n02_pave_extent_at(s,-1.)
		var rp:float=t.n02_pave_extent_at(s,1.)
		var lc:float=t.n02_cut_extent_at(s,-1.)
		var rc:float=t.n02_cut_extent_at(s,1.)
		for u in [-3.61,-2.89,-.38,-.12,.08,.57,2.72,3.61]:
			column(t,s,u,"N02Carriageway")
		column(t,s,-(w+.066),"N02LeftKerb")
		column(t,s,w+.066,"N02RightKerb")
		column(t,s,-lerpf(w+.16,lp,.51),"N02LeftFootway")
		column(t,s,lerpf(w+.16,rp,.47),"N02RightFootway")
		column(t,s,-lerpf(lp,lc,.41),"N02LeftFeather")
		column(t,s,lerpf(rp,rc,.54),"N02RightFeather")
		for sign0:float in [-1.,1.]:
			var cut:float=t.n02_cut_extent_at(s,sign0)
			var edge:=ray(t._n02_xz(s,sign0*(cut-.003)))
			var grade:=ray(t._n02_xz(s,sign0*(cut+.003)))
			if edge.is_empty() or grade.is_empty():
				ck(false,["native works seam missing",s,sign0])
				continue
			var d:=absf(edge.position.y-grade.position.y)
			max_seam=maxf(max_seam,d)
			ck(zone(grade)=="MacroFormationCollision" and d<.008,["works seam height/owner",s,sign0,d,zone(grade)])
	for s:float in [101.,126.352]:
		for sign0:float in [-1.,1.]:
			var edge:=ray(t._n02_xz(s,sign0*(t.n02_half_width_m+.075)))
			var road:=ray(t._n02_xz(s,sign0*(t.n02_half_width_m-.005)))
			ck(not edge.is_empty() and not road.is_empty() and edge.position.y-road.position.y>.115,["held crossing upstand",s,sign0])
	print(JSON.stringify({"checks":checks,"errors":errors,"rays":rays,"max_seam_m":max_seam,"max_deviation_m":max_deviation}))
	quit(0 if errors.is_empty() else 1)
