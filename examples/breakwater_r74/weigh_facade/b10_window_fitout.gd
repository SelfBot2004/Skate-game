extends Node3D
## This optional held-stage object replaces the east jamb render, not the
## physical prototype jamb. All glass, furniture and frame parts stay inside.
const Masonry := preload("res://examples/breakwater_r74/weigh_facade/B10MasonryNoPanel.tres")
const White := Color("#b7b29d")
const Black := Color("#292c2a")
const Gasket := Color("#42413b")
const Metal := Color("#5d6765")
const Desk := Color("#75634e")
const Book := Color("#998158")
const Pencil := Color("#c0b882")
const TARGET := NodePath("R71Architecture/B10/east/LeftJamb")
var fitted := false
var work_meshes := 0
var saved: MeshInstance3D
var mat_cache: Dictionary

func _ready()->void:
	_install.call_deferred()

func _exit_tree()->void:
	if is_instance_valid(saved): saved.visible=true

func _install()->void:
	var site:=get_parent()
	var stage:=site.get_node_or_null("B10Y08Finish")
	var holds:=site.get_node_or_null("Y08ClosedYardHolds")
	var jamb:=site.get_node_or_null(TARGET) as StaticBody3D
	if stage==null or holds==null or not stage.get("installed") or not holds.get("ready_held") or jamb==null:
		return
	var shape:CollisionShape3D
	for child in jamb.get_children():
		if child is MeshInstance3D: saved=child
		if child is CollisionShape3D: shape=child
	if not is_instance_valid(saved) or shape==null or not shape.shape is BoxShape3D or jamb.collision_layer!=1:
		return
	var bounds:=shape.shape as BoxShape3D
	if not bounds.size.is_equal_approx(Vector3(5.30,2.95,.32)): return
	if not jamb.global_position.is_equal_approx(Vector3(-185.16,2.349,160.35)): return
	var render:=Node3D.new()
	render.name="B10EastJambRestoration"
	render.set_meta("covered_native_shape_path",get_path_to(shape))
	add_child(render)
	render.global_transform=shape.global_transform
	# Local surveyed jamb X[-2.65,+2.65] ; in local y aperture center -0.014.
	# Local +x faces world -z. Face material neutral at the geometric wall ends.
	var visual_cut:=Rect2(-.91,-.58,2.32,1.13)
	var x0:float=visual_cut.position.x
	var x1:float=visual_cut.end.x
	var y0:float=visual_cut.position.y
	var y1:float=visual_cut.end.y
	var hx:=bounds.size.x*.5
	var hy:=bounds.size.y*.5
	_masonry(render, "BrickWestOfOpening",-hx,-hy,x0,hy)
	_masonry(render, "BrickEastOfOpening",x1,-hy,hx,hy)
	_masonry(render, "StretcherLintel",x0,y1,x1,hy)
	_masonry(render, "PlinthApron",x0,-hy,x1,y0)
	_cab(render,visual_cut)
	if work_meshes<25:
		render.queue_free(); return
	saved.hide()
	fitted=true

func _masonry(p:Node3D,id:String,x0:float,y0:float,x1:float,y1:float)->void:
	_box(p,id,Vector3(.5*(x0+x1),.5*(y0+y1),0),Vector3(x1-x0,y1-y0,.32),Masonry)

func _cab(p:Node3D,r:Rect2)->void:
	var c:=r.get_center()
	# Measured reveals and cream powdercoat frame, with no proud projections.
	var skin:=.142
	for side:float in [-1.,1.]:
		_box(p,"BrickReveal",Vector3(c.x+side*(r.size.x*.5-.040),c.y,.020),Vector3(.08,r.size.y,.25),Masonry)
		_part(p,"CreamFrameStile",Vector3(c.x+side*(r.size.x*.5-.089),c.y,skin),Vector3(.074,r.size.y-.08,.032),White,.67)
		_part(p,"ButylGlassSeal",Vector3(c.x+side*(r.size.x*.5-.143),c.y,.122),Vector3(.029,r.size.y-.15,.022),Gasket,.89)
	for side:float in [-1.,1.]:
		_part(p,"CreamFrameRail",Vector3(c.x,c.y+side*(r.size.y*.5-.039),skin),Vector3(r.size.x-.10,.078,.032),White,.66)
		_part(p,"ThresholdDripChannel",Vector3(c.x,c.y+side*(r.size.y*.5-.098),.117),Vector3(r.size.x-.18,.028,.037),Metal,.54)
	_part(p,"SillStone",Vector3(c.x,c.y-r.size.y*.5+.081,.018),Vector3(r.size.x-.04,.041,.280),Metal,.82)
	_part(p,"TransactionCounter",Vector3(c.x+.035,c.y-.379,-.063),Vector3(r.size.x-.26,.066,.162),Desk,.91)
	_part(p,"WindowMullion",Vector3(c.x+.28,c.y,skin),Vector3(.055,r.size.y-.16,.026),White,.67)
	_part(p,"ClosedTransferTray",Vector3(c.x+.54,c.y-.382,.052),Vector3(.39,.022,.167),Metal,.58)
	for side:float in [-1.,1.]:
		_part(p,"TrayRim",Vector3(c.x+.54+side*.18,c.y-.366,.052),Vector3(.032,.021,.163),Black,.88)
	# The glass is original optically translucent geometry, not a facade decal.
	# There is still a continuous physical blocker behind both panes.
	var glass:=StandardMaterial3D.new()
	glass.resource_name = "B10 dirty safety glazing"
	glass.albedo_color=Color(.18,.31,.33,.34)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	glass.roughness=.26
	glass.metallic=.03
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	_box(p,"ClosedSafetyPaneWest",Vector3(c.x-.365,c.y,.111),Vector3(1.250,r.size.y-.174,.014),glass)
	_box(p,"ClosedSafetyPaneEast",Vector3(c.x+.72,c.y,.111),Vector3(.814,r.size.y-.174,.014),glass)
	# The interior desk is a separate authored visual layer; only the
	# flush/intercom hardware belongs to the transaction aperture.
	_part(p,"IsolatedIntercomHousing",Vector3(c.x+.92,c.y-.171,-.075),Vector3(.28,.29,.056),Black,.76)
	for i in 7:
		_part(p,"SpeakerVentSlot",Vector3(c.x+.92,c.y-.242+i*.022,-.045),Vector3(.173,.008,.008),Metal,.72)
	for i in 6:
		_part(p,"CharcoalBlindLouver",Vector3(c.x-.29,c.y+.435-i*.038,.005),Vector3(1.32,.026,.012),Color("#8d8472"),.84)
	_part(p,"CounterInstructionCard",Vector3(c.x+.47,c.y-.342,-.019),Vector3(.25,.065,.009),Pencil,.94)

func _part(parent:Node3D,id:String,pos:Vector3,size:Vector3,tint:Color,roughness:float)->void:
	var key:=[tint,roughness]
	if not mat_cache.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=tint
		m.roughness=roughness
		mat_cache[key]=m
	_box(parent,id,pos,size,mat_cache[key])

func _box(parent:Node3D,id:String,pos:Vector3,size:Vector3,finish:Material)->void:
	var p:=MeshInstance3D.new()
	p.name=id
	var model:=BoxMesh.new()
	model.size=size
	model.material=finish
	p.mesh=model
	p.position=pos
	parent.add_child(p,true)
	work_meshes+=1
