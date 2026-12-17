extends Node3D
## Loading Bay 07: in-game assets with matching shapes, plus an honest lowered curb.
var pieces: Dictionary = {}
var _rail: Node3D
var _mat: ShaderMaterial
var _paving: ShaderMaterial
var _box_mesh := BoxMesh.new()
const STEEL := Color("53626a")
const DARK := Color("364751")
const OCHRE := Color("aa915d")
const CONCRETE := Color("858078")
const CREAM := Color("ded0a8")
func build(terrain: Node3D) -> void:
	if not pieces.is_empty(): return
	_mat=ShaderMaterial.new()
	_mat.shader=preload("res://art/bd04/bd04_loading_finish.gdshader")
	_paving=_mat.duplicate()
	_paving.set_shader_parameter("paving",true)
	_box_mesh.size=Vector3.ONE
	for row: Array in [["bank",Vector2(28,64)],["manual",Vector2(34.6,60.5)],["rail",Vector2(34.2,65.5)],["ledge",Vector2(38.1,68.2)],["plate",Vector2(23,64)],["marker",Vector2(32.5,69.7)],["curb",Vector2(18,58.4)],["grate",Vector2(18,57.95)],["cover",Vector2(20,57.55)]]:
		var q: Vector2=row[1]
		var p:=Vector3(q.x,terrain.ground_height(q.x,q.y),q.y)
		match String(row[0]):
			"bank": pieces.bank=bank(self,p,PI/2.0)
			"manual": pieces.manual=manual_pad(self,p,PI/2.0)
			"rail": pieces.rail=loading_rail(self,p,PI/2.0)
			"ledge": pieces.ledge=loading_ledge(self,p,PI/2.0)
			"plate": pieces.plate=dock_plate(self,p,PI/2.0)
			"marker": pieces.marker=bay_marker(self,p,PI/2.0)
			"curb": pieces.curb=dropped_curb(self,p,-PI/2.0,terrain)
			"grate": pieces.grate=_utility_cover(self,p,false)
			"cover": pieces.cover=_utility_cover(self,p,true)

	parking_staff_walk(terrain)

func _static(host:Node3D,p:Vector3,yaw:float,label:String)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=label
	body.collision_layer=1
	body.collision_mask=0
	host.add_child(body)
	body.position=p
	body.rotation.y=yaw
	return body

func _start()->SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _draw(st:SurfaceTool,root:Node3D, paving:=false)->ArrayMesh:
	st.generate_normals()
	st.set_material(_paving if paving else _mat)
	var mesh:=st.commit()
	var visual:=MeshInstance3D.new()
	visual.mesh=mesh
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(visual)
	return mesh

func _hit(body:StaticBody3D,shape:Shape3D,at:=Vector3.ZERO)->void:
	var node:=CollisionShape3D.new()
	node.position=at
	node.shape=shape
	body.add_child(node)

func _solid(body:StaticBody3D,at:Vector3,size:Vector3)->void:
	var shape:=BoxShape3D.new()
	shape.size=size
	_hit(body,shape,at)

func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	for v:Vector3 in [a,b,c]:
		st.set_smooth_group(-1)
		st.set_color(color)
		st.add_vertex(v)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	_tri(st,a,b,c,color)
	_tri(st,b,d,c,color)

func _box(st:SurfaceTool,p:Vector3,size:Vector3,color:Color,b:=Basis.IDENTITY)->void:
	var f:=_box_mesh.get_faces()
	for i in range(0,f.size(),3):
		_tri(st,p+b*(f[i]*size),p+b*(f[i+1]*size),p+b*(f[i+2]*size),color)

func _profile(st:SurfaceTool,z:Array,y:Array,x:Array,under:float,mark:bool)->void:
	for i in range(z.size()-1):
		var j:=i+1
		var l:=Vector3(-x[i],y[i],z[i])
		var r:=Vector3(x[i],y[i],z[i])
		var ll:=Vector3(-x[j],y[j],z[j])
		var rr:=Vector3(x[j],y[j],z[j])
		var bl:=Vector3(l.x,under,l.z)
		var br:=Vector3(r.x,under,r.z)
		var bll:=Vector3(ll.x,under,ll.z)
		var brr:=Vector3(rr.x,under,rr.z)
		if mark:
			_quad(st,l,l+Vector3.RIGHT*.12,ll,ll+Vector3.RIGHT*.12,OCHRE)
			_quad(st,l+Vector3.RIGHT*.12,r-Vector3.RIGHT*.12,ll+Vector3.RIGHT*.12,rr-Vector3.RIGHT*.12,STEEL)
			_quad(st,r-Vector3.RIGHT*.12,r,rr-Vector3.RIGHT*.12,rr,OCHRE)
		else:
			_quad(st,l,r,ll,rr,STEEL if i==3 else STEEL.darkened(.06))
		if i==0: _quad(st,r,l,br,bl,DARK)
		if j==z.size()-1: _quad(st,ll,rr,bll,brr,DARK)
		_quad(st,bl,l,bll,ll,OCHRE if i in [1,5] else DARK)
		_quad(st,r,br,rr,brr,OCHRE if i in [1,5] else DARK)
		_quad(st,br,bl,brr,bll,DARK)

func bank(host:Node3D,p:Vector3,yaw:=0.0)->Node3D:
	var body:=_static(host,p,yaw,"CargoWeighbridgeBank")
	var st:=_start()
	_profile(st,[-3.5,-2.8,-1.75,-1.25,1.25,1.75,2.8,3.5],[.006,.075,.383,.46,.46,.383,.075,.006],[1.67,1.87,2.,2.,2.,2.,1.87,1.67],-.09,false)
	_hit(body,_draw(st,body).create_trimesh_shape())
	return body

func dock_plate(host:Node3D,p:Vector3,yaw:=0.0)->Node3D:
	var body:=_static(host,p,yaw,"PortableDockPlate")
	var st:=_start()
	_profile(st,[-.90,-.36,.36,.90],[.007,.145,.145,.007],[1.,1.,1.,1.],-.045,true)
	_hit(body,_draw(st,body).create_convex_shape(true,false))
	return body

func manual_pad(host:Node3D,p:Vector3,yaw:=0.0)->Node3D:
	var body:=_static(host,p,yaw,"CargoSkidManualPad")
	var st:=_start()
	_box(st,Vector3(0,.075,0),Vector3(2.,.25,4.8),STEEL)
	_solid(body,Vector3(0,.075,0),Vector3(2.,.25,4.8))
	for side:float in [-1.,1.]:
		for z:float in [-1.75,-1.47,1.64]:
			_box(st,Vector3(side*1.009,.095,z),Vector3(.018,.10,.105),OCHRE,Basis(Vector3.RIGHT,.3))
	_draw(st,body)
	return body

func loading_ledge(host:Node3D,p:Vector3,yaw:=0.0)->Node3D:
	var body:=_static(host,p,yaw,"LoadingCurb")
	var st:=_start()
	for band: Array in [[-.05,.225,CONCRETE],[.225,.267,OCHRE],[.267,.32,DARK]]:
		var f:=_box_mesh.get_faces()
		for i in range(0,f.size(),3):
			var a:=f[i]
			var b:=f[i+1]
			var c:=f[i+2]
			if a.y==b.y and b.y==c.y and ((a.y<0 and band[0]>-.049) or (a.y>0 and band[1]<.319)): continue
			var size:=Vector3(.46,band[1]-band[0],4.8)
			var at:=Vector3(0,(band[0]+band[1])*.5,0)
			_tri(st,at+a*size,at+b*size,at+c*size,band[2])
	_solid(body,Vector3(0,.135,0),Vector3(.46,.37,4.8))
	_draw(st,body)
	return body

func loading_rail(host:Node3D,p:Vector3,yaw:=0.0)->Node3D:
	var assembly:=Node3D.new()
	assembly.name="FreightGuideRail"
	host.add_child(assembly)
	assembly.position=p
	assembly.rotation.y=yaw
	var contact:=_static(assembly,Vector3.ZERO,0.0,"GrindBar")
	contact.collision_layer=17
	var supports:=_static(assembly,Vector3.ZERO,0.0,"NonGrindSupports")
	var st:=_start()
	_box(st,Vector3(0,.42,0),Vector3(.095,.08,5.2),STEEL.lightened(.22))
	_solid(contact,Vector3(0,.42,0),Vector3(.095,.08,5.2))
	for z:float in [-1.72,1.66]:
		_box(st,Vector3(0,.009,z),Vector3(.58,.09,.42),CONCRETE)
		_solid(supports,Vector3(0,.009,z),Vector3(.58,.09,.42))
		_box(st,Vector3(0,.215,z),Vector3(.072,.33,.076),DARK)
		_solid(supports,Vector3(0,.215,z),Vector3(.072,.33,.076))
		_box(st,Vector3(0,.075,z),Vector3(.19,.042,.18),OCHRE)
	_draw(st,assembly)
	_rail=assembly
	return assembly

func rail_line()->Dictionary:
	if not is_instance_valid(_rail): return {}
	return {"start":_rail.to_global(Vector3(0,.46,-2.52)),"end":_rail.to_global(Vector3(0,.46,2.52)),"body":_rail.get_node("GrindBar")}

func bay_marker(host:Node3D,p:Vector3,yaw:=0.0)->Node3D:
	var body:=_static(host,p,yaw,"LoadingBay07Marker")
	var st:=_start()
	_box(st,Vector3(0,.065,0),Vector3(.98,.23,.40),CONCRETE)
	_solid(body,Vector3(0,.065,0),Vector3(.98,.23,.40))
	_box(st,Vector3(0,.75,0),Vector3(.76,1.14,.22),DARK)
	_solid(body,Vector3(0,.75,0),Vector3(.76,1.14,.22))
	_box(st,Vector3(0,1.23,-.112),Vector3(.73,.128,.010),OCHRE)
	for x:float in [-.29,.29]:
		_box(st,Vector3(x,.30,-.121),Vector3(.13,.22,.034),OCHRE)
	_box(st,Vector3(.145,.974,-.114),Vector3(.206,.052,.004),CREAM)
	_box(st,Vector3(.145,.646,-.114),Vector3(.206,.052,.004),CREAM)
	for x:float in [.068,.222]:
		_box(st,Vector3(x,.81,-.114),Vector3(.052,.276,.004),CREAM)
	_box(st,Vector3(-.145,.974,-.114),Vector3(.206,.052,.004),CREAM)
	_box(st,Vector3(-.157,.801,-.114),Vector3(.051,.311,.004),CREAM,Basis(Vector3.BACK,.36))
	_draw(st,body)
	return body

func dropped_curb(host:Node3D,p:Vector3,yaw:float,terrain:Node3D)->Node3D:
	var body:=_static(host,p,yaw,"DroppedCurbCrossover")
	var st:=_start()
	var z: Array[float]=[-6.7,-4.55,-2.75,-.95,.95,2.75,4.55,6.7]
	var lip: Array[float]=[.006,.145,.145,.006,.006,.145,.145,.006]
	var x: Array[float]=[0.,.18,1.94,3.94]
	var verts:Array[Vector3]=[]
	for i in z.size():
		for k in x.size():
			var h:float=.006 if k==0 else (lip[i] if k==1 else (.006 if i==0 or i==z.size()-1 else .145))
			var global_q:=p+Basis(Vector3.UP,yaw)*Vector3(x[k],0,z[i])
			var terrain_y:float=terrain.ground_height(global_q.x,global_q.z)
			verts.append(Vector3(x[k],terrain_y-p.y+h,z[i]))
	for i in range(z.size()-1):
		for k in range(x.size()-1):
			_quad(st,verts[i*4+k],verts[i*4+k+1],verts[(i+1)*4+k],verts[(i+1)*4+k+1],CREAM.darkened(.28) if k==0 else CONCRETE)
		var a:=verts[i*4+3]
		var b:=verts[(i+1)*4+3]
		_quad(st,a,a-Vector3.UP*.19,b,b-Vector3.UP*.19,DARK)
	for i:int in [0,z.size()-1]:
		for k in range(x.size()-1):
			var a:=verts[i*4+k]
			var b:=verts[i*4+k+1]
			if i==0: _quad(st,b,a,b-Vector3.UP*.19,a-Vector3.UP*.19,DARK)
			else: _quad(st,a,b,a-Vector3.UP*.19,b-Vector3.UP*.19,DARK)
	_hit(body,_draw(st,body,true).create_trimesh_shape())
	return body

func _utility_cover(host:Node3D,p:Vector3,round_cover:bool)->Node3D:
	var body:=_static(host,p,0.0,"ManholeCover" if round_cover else "DrainGrate")
	var st:=_start()
	if round_cover:
		var center:=Vector3(0,.011,0)
		for i in 32:
			var a:=Vector3(cos(TAU*i/32),0,sin(TAU*i/32))
			var b:=Vector3(cos(TAU*(i+1)/32),0,sin(TAU*(i+1)/32))
			_tri(st,center,center+a*.29,center+b*.29,STEEL.darkened(.27))
			_quad(st,center+b*.29,center+a*.29,center+b*.34,center+a*.34,STEEL)
		# Cast chequers and recessed-looking lift slots; <2 mm visual relief.
		for iz in range(-4,5):
			for ix in range(-4,5):
				var at:=Vector3(ix*.057,.0119,iz*.057)
				if Vector2(at.x,at.z).length()<.232 and not (iz==0 and abs(ix)>=2):
					var angle:=.70 if (ix+iz)%2==0 else -.70
					_box(st,at,Vector3(.040,.0018,.015),STEEL.darkened(.12),Basis(Vector3.UP,angle))
		for x:float in [-.174,.174]:
			_box(st,Vector3(x,.0118,0),Vector3(.054,.0016,.022),DARK.darkened(.30))
		var shape:=CylinderShape3D.new()
		shape.radius=.34
		shape.height=.060
		_hit(body,shape,Vector3(0,-.019,0))
	else:
		_box(st,Vector3(0,-.021,0),Vector3(.48,.068,.74),DARK)
		_solid(body,Vector3(0,-.021,0),Vector3(.48,.068,.74))
		for z:float in [-.288,-.216,-.144,-.072,0.,.072,.144,.216,.288]:
			_box(st,Vector3(0,.012,z),Vector3(.40,.004,.032),STEEL)
		for x:float in [-.221,.221]:
			_box(st,Vector3(x,.012,0),Vector3(.038,.004,.72),STEEL)
	_draw(st,body)
	return body

## R08: keep both cuts inside the staff apron. The visual and support surface are identical.
func parking_staff_walk(terrain: Node3D) -> Node3D:
	var body := _static(self,Vector3(25.,0.,77.5),-PI/2.,"ParkingStaffWalk")
	var st := _start()
	var depth: Array[float] = [0.,.18,1.72,3.72,4.08]
	var rows: Array[Vector3] = []
	for i in range(105):
		var longitudinal := -13. + float(i)*.25
		var distance_to_cut := minf(absf(longitudinal-9.),absf(longitudinal+10.))
		var full_kerb := smoothstep(.95,2.25,distance_to_cut)
		var feather := smoothstep(0.,1.50,13.-absf(longitudinal))
		for k in range(depth.size()):
			var edge_height := .006
			if k==1: edge_height += .121*full_kerb*feather
			if k==2 or k==3: edge_height += .121*feather
			var x := 25.-longitudinal
			var z := 77.5+depth[k]
			rows.append(Vector3(depth[k],terrain.ground_height(x,z)+edge_height,longitudinal))
	for i in range(104):
		for k in range(4):
			var color := Color("777975")
			if k==0: color=Color("898a80")
			if k==3: color=Color("72746e")
			color=color.darkened(.016 if (i/4)%3==0 else 0.)
			_quad(st,rows[i*5+k],rows[i*5+k+1],rows[(i+1)*5+k],rows[(i+1)*5+k+1],color)
	_hit(body,_draw(st,body,true).create_trimesh_shape())
	return body
