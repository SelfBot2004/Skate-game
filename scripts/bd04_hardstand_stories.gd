extends Node3D
## Three purpose-built loading/maintenance clusters, not procedural scatter.
const COLORS := {"steel":Color("657370"),"coal":Color("293436"),"tire":Color("1e2628"),"yellow":Color("c29b49"),"linen":Color("b9b3a3"),"glass":Color("486875"),"wood":Color("856d55"),"olive":Color("637664"),"pad":Color("7c817a")}
var cube:=BoxMesh.new()
var round:=CylinderMesh.new()
var groups:Dictionary={}
var anchor:=Vector3.ZERO
var turn:=Basis.IDENTITY
var done:=0
var solid_count:=0

func build(ground:Callable)->void:
	if not groups.is_empty():return
	round.height=1
	round.radial_segments=12
	round.rings=0
	round.top_radius=.5
	round.bottom_radius=.5
	var points: Array[Vector2]=[Vector2(-5,-75),Vector2(-16,77),Vector2(44,77)]
	var dimensions: Array[Vector2]=[Vector2(4.56,3.95),Vector2(4.50,3.25),Vector2(4.20,3.20)]
	for i in range(3):
		var px:=points[i]
		var s:=dimensions[i]
		turn=Basis(Vector3.UP,deg_to_rad(float([7,-8,4][i])))
		anchor=Vector3(px.x,0,px.y)
		var lo:=INF
		var hi:=-INF
		for x:float in [-.5,0,.5]:
			for z:float in [-.5,0,.5]:
				var p:=anchor+turn*Vector3(s.x*x,0,s.y*z)
				var y:=float(ground.call(p.x,p.z))
				lo=minf(lo,y)
				hi=maxf(hi,y)
		if not is_finite(hi) or hi-lo>.32:continue
		anchor.y=hi+.027
		var depth:=hi-lo+.055
		_box("pad",Vector3(0,-depth*.5,0),Vector3(s.x,depth,s.y))
		match i:
			0:
				_lift()
				_solid("ParkedForklift",Vector3(-.76,.72,-.11),Vector3(1.44,1.44,2.46))
				_solid("WrappedLoad",Vector3(1.09,.54,-.83),Vector3(1.01,1.08,.82))
			1:
				_keeper()
				_solid("CheckInBooth",Vector3(0,1.33,-.15),Vector3(2.60,2.66,1.84))
			2:
				_services()
				_solid("CompressorBank",Vector3(-.46,.71,0),Vector3(2.42,1.42,1.10))
		done+=1
	var total:=0
	for key:String in groups:
		var spec:Dictionary=groups[key]
		var st:SurfaceTool=spec.st
		var m:=StandardMaterial3D.new()
		m.albedo_color=COLORS[key]
		m.roughness=.42 if key=="glass" else .88
		st.set_material(m)
		var node:=MeshInstance3D.new()
		node.name="Hardstand"+key.capitalize()
		node.mesh=st.commit()
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		total+=node.mesh.get_faces().size()/3
		add_child(node)
	set_meta("triangles",total)

func report()->Dictionary:
	return {"stories":done,"batches":groups.size(),"triangles":get_meta("triangles",0),"colliders":solid_count}

func _lift() -> void:
	var x:=-.76
	_box("coal",Vector3(x,.45,-.27),Vector3(1.24,.34,2.35))
	_box("yellow",Vector3(x,.72,-.66),Vector3(1.27,.50,1.27))
	_box("yellow",Vector3(x,.97,-.97),Vector3(1.12,.20,.79),Basis(Vector3.RIGHT,-.13))
	_box("steel",Vector3(x,.59,.43),Vector3(.91,.16,.92))
	_box("tire",Vector3(x-.09,.85,-.23),Vector3(.48,.13,.47))
	_box("tire",Vector3(x-.09,1.09,-.46),Vector3(.44,.43,.13),Basis(Vector3.RIGHT,.08))
	_tube("coal",Vector3(x-.08,1.02,.36),Vector3(x-.08,1.16,.21),.045)
	_tube("tire",Vector3(x-.08,1.16,.17),Vector3(x-.08,1.19,.23),.24)
	for side:float in [-1.,1.]:
		for z:float in [-.79,.55]:
			var xx:=x+side*.57
			var d:=.58 if z>0 else .48
			_tube("coal",Vector3(xx,.71,z),Vector3(xx-side*.046,2.15,z+(.1 if z<0 else -.06)),.065)
			_tube("tire",Vector3(x+side*.44,d*.51,z),Vector3(x+side*.72,d*.51,z),d)
			_tube("steel",Vector3(x+side*.71,d*.51,z),Vector3(x+side*.74,d*.51,z),d*.58)
			_tube("coal",Vector3(x+side*.737,d*.51,z),Vector3(x+side*.763,d*.51,z),d*.26)
		var mx:=x+side*.35
		_box("coal",Vector3(mx,1.13,.94),Vector3(.112,2.19,.14),Basis(Vector3.RIGHT,-.046))
		_box("steel",Vector3(mx-side*.07,1.12,1.017),Vector3(.047,2.12,.072))
		_tube("coal",Vector3(mx-side*.13,.21,.86),Vector3(mx-side*.13,1.72,.88),.063)
		_tube("steel",Vector3(mx-side*.13,1.65,.88),Vector3(mx-side*.13,2.14,.91),.025)
		_box("steel",Vector3(x+side*.25,.21,1.04),Vector3(.105,.38,.11))
		_box("steel",Vector3(x+side*.25,.055,1.49),Vector3(.115,.088,.89))
	_box("coal",Vector3(x,2.177,-.2),Vector3(1.28,.075,1.33))
	for i in range(4):_box("steel",Vector3(x,2.115,-.68+float(i)*.31),Vector3(1.12,.025,.039))
	_box("steel",Vector3(x,1.93,.953),Vector3(.82,.08,.12))
	_box("coal",Vector3(x,.27,1.038),Vector3(.86,.15,.088))
	_tube("yellow",Vector3(x+.37,2.21,-.53),Vector3(x+.37,2.33,-.53),.11)
	_label("FLT 07",Vector3(x,.92,1.028),.0041)
	_pallet(Vector3(1.02,0,.37),false)
	_pallet(Vector3(1.09,0,-.83),true)

func _pallet(p:Vector3,loaded:bool)->void:
	for x:float in [-.427,0,.427]:_box("wood",p+Vector3(x,.051,0),Vector3(.095,.10,.84))
	for k in range(6):_box("wood",p+Vector3(0,.122,-.357+.143*k),Vector3(1.13,.042,.104))
	if loaded:
		_box("linen",p+Vector3(0,.615,0),Vector3(.978,.884,.77),Basis(Vector3.UP,.035))
		for h:float in [.34,.68,.97]:_box("olive",p+Vector3(0,h,0),Vector3(.996,.043,.788),Basis(Vector3.UP,.035))
		_box("wood",p+Vector3(0,1.071,0),Vector3(.977,.037,.769),Basis(Vector3.UP,.035))

func _keeper()->void:
	_box("steel",Vector3(0,.13,-.15),Vector3(2.79,.26,1.98))
	_box("olive",Vector3(0,1.27,-.15),Vector3(2.6,2.26,1.84))
	var lip:=Basis(Vector3.RIGHT,.083)
	_box("coal",Vector3(0,2.46,-.136),Vector3(3.02,.13,2.28),lip)
	for x:float in [-1.12,-.56,0,.56,1.12]:_box("steel",Vector3(x,2.55,-.136),Vector3(.032,.033,2.17),lip)
	_box("glass",Vector3(-.44,1.64,.785),Vector3(1.52,.78,.052))
	_box("linen",Vector3(-.44,1.23,.827),Vector3(1.58,.038,.11))
	for x:float in [-.955,-.445,.066]:_box("steel",Vector3(x,1.64,.821),Vector3(.041,.77,.045))
	_box("coal",Vector3(.842,1.16,.784),Vector3(.72,1.83,.057))
	_box("glass",Vector3(.843,1.47,.829),Vector3(.55,.65,.042))
	_box("steel",Vector3(1.039,1.032,.837),Vector3(.126,.031,.061))
	_box("coal",Vector3(.842,.126,1.01),Vector3(.91,.16,.40))
	_box("linen",Vector3(1.336,1.01,-.49),Vector3(.17,.50,.69))
	for q in range(5):_box("coal",Vector3(1.433,.82+.071*q,-.49),Vector3(.025,.026,.56))
	_box("coal",Vector3(-.383,2.20,.801),Vector3(1.73,.25,.044))
	_label("GATE 02 / CHECK IN",Vector3(-.378,2.199,.83),.0063)
	for x:float in [-1.72,1.72]:
		_tube("yellow",Vector3(x,0,1.28),Vector3(x,.87,1.28),.10)
		_tube("coal",Vector3(x,.58,1.28),Vector3(x,.75,1.28),.105)

func _services()->void:
	for z:float in [-.61,.61]:_box("coal",Vector3(-.44,.10,z),Vector3(2.41,.16,.16))
	for x:float in [-1.27,.44]:
		_box("steel",Vector3(x,.17,0),Vector3(.12,.16,1.34))
		_box("steel",Vector3(x,.39,0),Vector3(.20,.32,.41))
	_tube("olive",Vector3(-1.57,.72,0),Vector3(.57,.72,0),.68)
	_tube("olive",Vector3(-1.63,.72,0),Vector3(-1.55,.72,0),.57)
	_tube("olive",Vector3(.55,.72,0),Vector3(.65,.72,0),.56)
	_box("coal",Vector3(-.43,1.08,0),Vector3(1.57,.16,.56))
	_tube("steel",Vector3(-1.20,1.37,0),Vector3(-.57,1.37,0),.50)
	for i in range(6):_tube("coal",Vector3(-1.16+i*.093,1.37,0),Vector3(-1.143+i*.093,1.37,0),.534)
	_box("yellow",Vector3(-.16,1.40,0),Vector3(.55,.63,.48))
	for i in range(5):_box("coal",Vector3(-.14,1.21+i*.068,.25),Vector3(.39,.025,.023))
	_tube("steel",Vector3(.37,.97,.22),Vector3(.37,1.47,.22),.036)
	_tube("steel",Vector3(.37,1.47,.22),Vector3(.37,1.47,.40),.039)
	_tube("linen",Vector3(.37,1.47,.39),Vector3(.37,1.47,.445),.153)
	_box("yellow",Vector3(-.42,.76,.345),Vector3(.74,.21,.037))
	_label("AIR / 03",Vector3(-.42,.760,.372),.0049)
	_box("olive",Vector3(1.38,.33,.23),Vector3(.69,.56,.57))
	_tube("steel",Vector3(1.40,.51,.23),Vector3(1.40,1.12,.23),.073)
	for z:float in [.11,.38]:_tube("yellow",Vector3(1.40,1.13,z-.021),Vector3(1.40,1.13,z+.021),.57)
	_tube("tire",Vector3(1.40,1.13,.14),Vector3(1.40,1.13,.35),.50)
	_tube("tire",Vector3(1.15,1.11,.31),Vector3(.98,.80,.43),.037)
	_tube("tire",Vector3(.98,.80,.43),Vector3(.73,.30,.49),.037)

func _label(words:String,p:Vector3,pix:float)->void:
	var mark:=Label3D.new()
	mark.text=words
	mark.position=anchor+turn*p
	mark.rotation.y=atan2(turn.z.x,turn.z.z)
	mark.font_size=24
	mark.pixel_size=pix
	mark.outline_size=2
	mark.modulate=Color("ede3c9")
	mark.double_sided=false
	add_child(mark)

func _box(key:String,p:Vector3,s:Vector3,b:=Basis.IDENTITY)->void:
	_add(key,cube,p,s,b)

func _tube(key:String,a:Vector3,b:Vector3,d:float)->void:
	_add(key,round,(a+b)*.5,Vector3(d,a.distance_to(b),d),Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func _add(key:String,m:Mesh,p:Vector3,s:Vector3,b:Basis)->void:
	if not groups.has(key):
		var builder:=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		groups[key]={"st":builder}
	var st:SurfaceTool=groups[key].st
	var tr:=Transform3D(turn*b.scaled_local(s),anchor+turn*p)
	st.append_from(m,0,tr)


func _solid(label:String,p:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new()
	body.name=label
	body.position=anchor+turn*p
	body.basis=turn
	body.collision_layer=1
	body.collision_mask=0
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	col.shape=shape
	body.add_child(col)
	add_child(body)
	solid_count+=1
