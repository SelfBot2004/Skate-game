extends RefCounted
## One visual mesh with two surfaces per building; original collision retained.
const METAL:=Color("71817f")
const RIB:=Color("85908a")
const FRAME:=Color("465759")
const DARK:=Color("343f40")
const SHUTTER:=Color("485e62")
const LIGHT:=Color("a9a293")
const GLASS:=Color("466674")
const BRICK_ATLAS := preload("res://art/bd04/harbour_brick_diffuse.jpg")
var steel:SurfaceTool
var brick:SurfaceTool
var normal:=Vector3.RIGHT
var along:=Vector3.FORWARD
var edge:=0.0

func build(parent:Node3D,id:String,size:Vector2,h:float) -> int:
	steel=SurfaceTool.new()
	steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	brick=SurfaceTool.new()
	brick.begin(Mesh.PRIMITIVE_TRIANGLES)
	var warehouse:=id=="S04"
	normal=Vector3.RIGHT if warehouse else (Vector3.BACK if id=="S17" else Vector3.FORWARD)
	along=Vector3.UP.cross(normal)
	edge=(size.x if warehouse else size.y)*.5
	var span:=size.y if warehouse else size.x
	var wainscot:=3.76 if warehouse else 3.04
	_shell(size,h,wainscot)
	var bays:=5 if warehouse else (3 if id=="S18" else 1)
	var pitch:=span*(.173 if warehouse else .285)
	var first:=-span*(.345 if warehouse else .305)
	for i in bays:
		var u:=first+float(i)*pitch
		var width:=4.05 if warehouse else 3.52
		var top:=3.26 if warehouse else 2.60
		_panel(u,.13,top,width,.181,.09,SHUTTER.darkened(.038*float(i%3)))
		for j in range(ceili((top-.27)/.239)):
			var y:=.27+float(j)*.239
			if y<top-.07:_panel(u,y,y+.044,width-.04,.157,.048,LIGHT.darkened(.44))
		for k:float in [-1.0,1.0]:
			_panel(u+k*(width*.5+.19),.22,top+.14,.40,.020,.31,Color.WHITE,brick)
			_panel(u+k*(width*.5-.02),.15,top,.10,.044,.22,FRAME)
			_panel(u+k*(width*.5+.07),.19,.68,.14,.014,.12,DARK)
		_panel(u,top-.10,top+.13,width+.40,.027,.31,FRAME)
		_panel(u,.035,.131,width+.18,.032,.25,LIGHT.darkened(.22))
		if warehouse:
			_window(u,6.33,3.96)
			_panel(u+wainscot*.58,3.65,h-.22,.12,.05,.13,FRAME)
			_panel(u,3.73,4.12,.27,.038,.17,LIGHT)
	var door:=-span*.5+1.43 if warehouse else span*.5-2.30
	_panel(door,.05,2.20,1.16,.12,.10,SHUTTER)
	for k:float in [-.62,.62]:
		_panel(door+k,.04,2.26,.13,.068,.19,FRAME)
	_panel(door,2.18,2.32,1.35,.065,.16,FRAME)
	_panel(door+.35,.95,1.01,.15,.031,.11,LIGHT)
	_panel(door,2.58,3.06,1.97,.11,.10,DARK)
	_label(parent,door,2.81,"GOODS OFFICE" if warehouse else ("WORKSHOP" if id=="S18" else "MAINTENANCE"),.0030)
	if warehouse:
		_panel(0,8.48,9.26,8.46,.112,.21,Color("364d55"))
		_label(parent,0,8.86,"BREAKWATER   /   GOODS SHED",.009)
	if id=="S18":
		_workshop_plant(parent)
		_workshop_loading_header(first,pitch)
	steel.set_material(_surface_material(false))
	brick.set_material(_surface_material(true))
	steel.index()
	brick.index()
	var mesh:=steel.commit()
	brick.commit(mesh)
	var view:=MeshInstance3D.new()
	view.name="AuthoredBrickAndSteel"
	view.mesh=mesh
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(view)
	return mesh.get_surface_count()

func _shell(size:Vector2,h:float,waist:float) -> void:
	_box(Vector3(0,.14,0),Vector3(size.x-.09,.28,size.y-.09),LIGHT.darkened(.23),steel)
	_box(Vector3(0,(waist+.24)*.5,0),Vector3(size.x-.48,waist-.24,size.y-.48),Color.WHITE,brick)
	_box(Vector3(0,(h-.13+waist)*.5,0),Vector3(size.x-.44,h-.13-waist,size.y-.44),METAL,steel)
	var y:=(h-.21+waist)*.5
	var sy:=h-.21-waist
	for k:float in [-1.0,1.0]:
		for j in range(floori((size.y-.68)/.66)):
			var z:=-size.y*.5+.36+float(j)*.66
			_box(Vector3(k*(size.x*.5-.203),y,z),Vector3(.055,sy,.061),RIB.darkened(float(j%9)*.01),steel)
		for j in range(floori((size.x-.68)/.66)):
			var x:=-size.x*.5+.36+float(j)*.66
			_box(Vector3(x,y,k*(size.y*.5-.203)),Vector3(.067,sy,.055),RIB,steel)
	_box(Vector3(0,h-.18,0),Vector3(size.x-.024,.24,size.y-.024),FRAME,steel)
	var x:=size.x*.5
	var z:=size.y*.5
	var n:=ceili(size.y/2.5)
	for i in n:
		var za:=lerpf(-z,z,float(i)/n)
		var zb:=lerpf(-z,z,float(i+1)/n)
		var q:=zb-(.024 if i<n-1 else 0.0)
		var tint:=Color("818781").darkened(.028*float(posmod(i*7,5)))
		_top(x,h,za,q,tint)
		if i<n-1:_top(x,h,q,zb,FRAME)

func _top(x:float,y:float,z0:float,z1:float,c:Color) -> void:
	_quad(Vector3(-x,y,z0),Vector3(x,y,z0),Vector3(x,y,z1),Vector3(-x,y,z1),Vector3.UP,c,steel)

func _window(u:float,y:float,span:float) -> void:
	_panel(u,y-.56,y+.55,span+.31,.10,.18,DARK)
	for j in range(5):
		var q:=u-span*.5+(j+.5)*span/5.0
		_panel(q,y-.44,y+.44,span/5.0-.06,.079,.04,GLASS.lightened(.045) if j%3==1 else GLASS)
		_panel(q,y-.015,y+.029,span/5.0,.047,.047,FRAME)
	_panel(u,y-.65,y-.52,span+.45,.024,.26,LIGHT)
	_panel(u,y+.46,y+.58,span+.39,.043,.16,FRAME)

func _panel(u:float,y0:float,y1:float,w:float,inset:float,d:float,c:Color,b:SurfaceTool=null) -> void:
	var center:=along*u+Vector3.UP*(y0+y1)*.5+normal*(edge-inset-d*.5)
	_box(center,along.abs()*w+Vector3.UP*(y1-y0)+normal.abs()*d,c,steel if b==null else b)

func _box(p:Vector3,s:Vector3,c:Color,b:SurfaceTool) -> void:
	var a:=p-s*.5
	var hi:=p+s*.5
	var q:=Vector3(hi.x,a.y,a.z)
	var r:=Vector3(hi.x,a.y,hi.z)
	var t:=Vector3(a.x,a.y,hi.z)
	var u:=Vector3.UP*s.y
	_quad(a,q,r,t,Vector3.DOWN,c,b)
	_quad(a+u,q+u,r+u,t+u,Vector3.UP,c,b)
	_quad(a,t,t+u,a+u,Vector3.LEFT,c,b)
	_quad(q,r,r+u,q+u,Vector3.RIGHT,c,b)
	_quad(a,q,q+u,a+u,Vector3.FORWARD,c,b)
	_quad(t,r,r+u,t+u,Vector3.BACK,c,b)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,tint:Color,s:SurfaceTool) -> void:
	var verts: Array=[a,b,c,a,c,d] if (b-a).cross(c-a).dot(n)<0 else [a,c,b,a,d,c]
	for point:Vector3 in verts:
		s.set_normal(n)
		s.set_color(tint)
		s.set_uv(Vector2(point.z if absf(n.x)>.5 else point.x,point.y)/2.048)
		s.add_vertex(point)

func _label(parent:Node3D,u:float,y:float,t:String,pixel:float)->void:
	var label:=Label3D.new()
	label.text=t
	label.pixel_size=pixel
	label.font_size=26
	label.outline_size=0
	label.modulate=Color("ebdec4")
	label.double_sided=false
	label.transform=Transform3D(Basis(along,Vector3.UP,normal),along*u+Vector3.UP*y+normal*(edge-.008))
	parent.add_child(label)

func _surface_material(is_brick:bool)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.roughness=.87
	mat.vertex_color_use_as_albedo=true
	if is_brick:
		mat.albedo_texture=BRICK_ATLAS
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat

func _workshop_plant(parent:Node3D)->void:
	for bay:float in [-7.625,-0.5,6.625]:
		_panel(bay,3.34,4.08,2.78,.070,.16,DARK)
		for jamb:float in [-1.38,1.38]:
			_panel(bay+jamb,3.32,4.10,.075,.034,.145,FRAME)
		_panel(bay,4.04,4.13,2.84,.031,.18,RIB)
		_panel(bay,3.30,3.39,2.84,.035,.15,RIB)
		for row in range(5):
			var y:=3.40+float(row)*.128
			_panel(bay,y,y+.040,2.65,.043+float(row%2)*.014,.09,Color("647470"))
	var u:=-11.0
	_panel(u,.25,4.04,.12,.04,.12,FRAME)
	_panel(u+.47,3.92,4.04,1.05,.041,.123,FRAME)
	for y:float in [.52,1.51,2.54,3.58]:
		_panel(u,y,y+.048,.20,.025,.17,RIB)
	_panel(u,.75,1.34,.42,.022,.26,Color("696d62"))
	_panel(u,.89,.93,.24,.017,.048,Color("b1a17a"))
	_panel(.28,4.31,4.65,6.18,.028,.17,Color("374749"))
	_label(parent,.28,4.48,"BREAKWATER  /  PLANT & FITTERS",.0082)

func _workshop_loading_header(first:float,pitch:float)->void:
	var fascia:=Color("4e585a")
	var zinc:=Color("7f8b89")
	for i in 3:
		var u:=first+float(i)*pitch
		_panel(u,2.88,2.95,3.91,-.43,.58,zinc.darkened(float(i)*.035))
		_panel(u,2.81,2.89,3.95,-.48,.09,fascia)
		for j in 9:
			_panel(u-1.71+float(j)*.427,2.949,2.976,.024,-.40,.54,fascia.lightened(.1))
		for side:float in [-1.,1.]:
			_panel(u+side*1.79,2.70,2.87,.10,-.19,.32,fascia)
			_panel(u+side*1.84,.21,.54,.16,.012,.13,Color("393b39"))
			_panel(u+side*1.84,.245,.295,.122,.009,.045,Color("988352"))
		_panel(u+1.58,2.58,2.70,.34,-.065,.15,DARK)
		_panel(u+1.58,2.595,2.657,.27,-.072,.038,Color("a4ad97"))
		_panel(u-1.28,2.29,2.47,.48,.089,.08,Color("92835d").darkened(float(i%2)*.09))
