extends Node3D
## Fixed electric dock crane. Art only; dimensions in metres.
var _built := false
var _parts: Dictionary = {}
var _free: Array[MeshInstance3D] = []
const PALETTE := {
	"ochre":Color("b98542"), "amber":Color("a96d34"), "worn":Color("684c37"),
	"steel":Color("39484e"), "rail":Color("8b9899"), "cabin":Color("496570"),
	"glass":Color("293f49"), "rubber":Color("333637"), "cream":Color("d1bb8d")}

func _ready() -> void:
	build()

func build() -> void:
	if _built:
		return
	_built = true
	# Tower base collars, tapered RHS legs and diagonal braces on all four faces.
	for x:float in [-1.36,1.36]:
		for z:float in [-1.36,1.36]:
			_put("steel",Vector3(x,.89,z),Vector3(.77,.36,.77))
			_put("amber",Vector3(x,1.41,z),Vector3(.51,.92,.51))
			_i("ochre",Vector3(x,1.85,z),Vector3(x*.53,16.7,z*.53),.36,.34,.072)
			for dx:float in [-.23,.23]:
				for dz:float in [-.23,.23]:
					_cyl("rail",Vector3(x+dx,1.09,z+dz),Vector3.UP,.061,.068,6)
	for i in range(5):
		var ya:=2.7+2.8*float(i)
		var yb:=ya+2.8
		var qa:=lerpf(1.33,.714,float(i)/5.0)
		var qb:=lerpf(1.33,.714,float(i+1)/5.0)
		for side in range(4):
			var rot:=Basis(Vector3.UP,PI*.5*float(side))
			var l:=rot*Vector3(-qa,ya,-qa)
			var rr:=rot*Vector3(qa,ya,-qa)
			var ul:=rot*Vector3(-qb,yb,-qb)
			var ur:=rot*Vector3(qb,yb,-qb)
			_i("ochre",l,rr,.21,.22,.05)
			_link("amber",l,ur,.123,.12)
			_link("worn",rr,ul,.091,.11)
			_put("amber",l+Vector3.UP*.13,Vector3(.29,.33,.095),rot)
		for n in range(9):
			var ry:=ya+.19+float(n)*.28
			var back:=lerpf(-qa,-qb,clampf((ry-ya)/2.8,0,1))
			_cyl("rail",Vector3(0,ry,back-.13),Vector3.RIGHT,.031,.46,7)
	for v:float in [-.22,.22]:
		_link("steel",Vector3(v,2.9,-1.42),Vector3(v,16.6,-.81),.063,.075)
	# Turret, slewing race and service platform.
	_cyl("steel",Vector3(0,16.9,0),Vector3.UP,1.07,.45,20)
	_cyl("rail",Vector3(0,17.07,0),Vector3.UP,1.16,.10,20)
	_put("steel",Vector3(.08,17.46,.03),Vector3(3.08,.39,2.68))
	_put("cream",Vector3(0,17.69,0),Vector3(2.99,.07,2.59))
	for x:float in [-1.36,1.37]:
		_guard(Vector3(x,17.74,-1.24),Vector3(x,17.74,1.24),3)
	_guard(Vector3(-1.39,17.74,-1.23),Vector3(1.42,17.74,-1.23),4)
	# Cab framing around inset glass; protruding blue clamped inside fixed silhouette.
	_put("cabin",Vector3(.60,18.52,1.02),Vector3(1.52,1.48,1.10))
	_put("cabin",Vector3(.60,19.36,1.02),Vector3(1.74,.16,1.26))
	_put("glass",Vector3(.60,18.76,1.586),Vector3(1.29,.80,.038))
	_put("glass",Vector3(-.172,18.74,1.02),Vector3(.027,.77,.87))
	_put("glass",Vector3(1.372,18.74,1.02),Vector3(.027,.77,.87))
	for x:float in [-.06,.58,1.26]:
		_put("steel",Vector3(x,18.76,1.62),Vector3(.067,.88,.052))
	for y:float in [18.30,19.17]:
		_put("steel",Vector3(.60,y,1.60),Vector3(1.39,.062,.056))
	# Lattice jib: real opening and cross section, no solid beam silhouette.
	for side:float in [-1.0,1.0]:
		var lower:=Vector3(-1.25,18.13,side*.68)
		var upper:=Vector3(-1.25,20.16,side*.68)
		var end_low:=Vector3(-15.53,18.95,1.03+side*.19)
		var end_high:=Vector3(-15.53,19.23,1.03+side*.19)
		_i("ochre",lower,end_low,.31,.30,.053)
		_i("ochre",upper,end_high,.30,.27,.045)
		for j in range(6):
			var t:=float(j)/6.0
			var k:=float(j+1)/6.0
			_link("amber",lower.lerp(end_low,t),upper.lerp(end_high,k),.12,.13)
			_link("ochre",lower.lerp(end_low,k),upper.lerp(end_high,k),.12,.13)
	_link("ochre",Vector3(.2,18.3,-.18),Vector3(.2,24.02,-.18),.26,.33)
	_cyl("rail",Vector3(-15.28,19.1,1.05),Vector3.BACK,.28,.24,16)
	_cyl("rubber",Vector3(-14.98,18.39,1.05),Vector3.UP,.024,1.36,8)
	_put("steel",Vector3(-14.98,17.67,1.05),Vector3(.32,.44,.29))
	_link("steel",Vector3(-14.98,17.49,1.05),Vector3(-15.18,17.22,1.05),.11,.14)
	_link("steel",Vector3(-15.18,17.22,1.05),Vector3(-15.35,17.37,1.05),.11,.14)
	_link("rail",Vector3(.2,24.0,-.18),Vector3(-14.42,19.8,1.02),.049,.051)
	_link("steel",Vector3(.2,24.0,-.18),Vector3(5.52,18.77,-.42),.053,.051)
	# Stationary winch, balance weights and hand rails stay above all play.
	_i("steel",Vector3(.72,18.15,-.38),Vector3(5.74,18.2,-.38),.69,.28,.08)
	for i in range(4):
		_put("worn",Vector3(3.5+float(i)*.51,18.62,-.38),Vector3(.46,.88,1.29))
	_cyl("rubber",Vector3(1.98,18.55,-.45),Vector3.BACK,.43,.71,18)
	for z:float in [-.82,-.09]:
		_cyl("steel",Vector3(1.98,18.55,z),Vector3.BACK,.49,.091,18)
	_flush()

func _guard(a:Vector3,b:Vector3,n:int) -> void:
	for i in range(n+1):
		var p:=a.lerp(b,float(i)/n)
		_cyl("rail",p+Vector3.UP*.48,Vector3.UP,.032,.96,7)
	for h:float in [.51,.95]:
		var d:=b-a
		_cyl("rail",(a+b)*.5+Vector3.UP*h,d.normalized(),.030,d.length(),7)

func _i(key:String,a:Vector3,b:Vector3,w:float,depth:float,web:float) -> void:
	var axis:=(b-a).normalized()
	var bx:=axis.cross(Vector3.BACK).normalized()
	if bx.length_squared()<.1: bx=axis.cross(Vector3.RIGHT).normalized()
	var bz:=bx.cross(axis).normalized()
	var base:=Basis(bx,axis,bz)
	var mid:=(a+b)*.5
	var length_:=a.distance_to(b)
	_put(key,mid,Vector3(web,length_,depth),base)
	for k:float in [-1.,1.]:
		_put(key,mid+bz*(depth*.5-web*.34)*k,Vector3(w,length_,web*.68),base)

func _link(key:String,a:Vector3,b:Vector3,width:float,depth:float) -> void:
	var d:=b-a
	var axis:=d.normalized()
	var x:=axis.cross(Vector3.BACK).normalized()
	if x.length_squared()<.1: x=axis.cross(Vector3.RIGHT).normalized()
	_put(key,(a+b)*.5,Vector3(width,d.length(),depth),Basis(x,axis,x.cross(axis)))

func _cyl(key:String,p:Vector3,axis:Vector3,r:float,l:float,sides:int) -> void:
	var x:=axis.cross(Vector3.BACK).normalized()
	if x.length_squared()<.1:x=axis.cross(Vector3.RIGHT).normalized()
	_put(key,p,Vector3(2*r,l,2*r),Basis(x,axis,x.cross(axis)),sides)

func _put(key:String,p:Vector3,size:Vector3,b:=Basis.IDENTITY,sides:=0) -> void:
	var group:=key+":"+str(sides)
	if not _parts.has(group): _parts[group]=[]
	_parts[group].append(Transform3D(b.orthonormalized().scaled_local(size),p))

func _flush() -> void:
	for group:String in _parts:
		var info:=group.split(":")
		var primitive:PrimitiveMesh
		if int(info[1])==0:
			var box:=BoxMesh.new()
			box.size=Vector3.ONE
			primitive=box
		else:
			var cylinder:=CylinderMesh.new()
			cylinder.radial_segments=int(info[1])
			cylinder.rings=0
			cylinder.height=1
			cylinder.top_radius=.5
			cylinder.bottom_radius=.5
			primitive=cylinder
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=PALETTE[info[0]]
		mat.roughness=.39 if info[0]=="glass" else .84
		primitive.material=mat
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=primitive
		mm.instance_count=_parts[group].size()
		for i in mm.instance_count:mm.set_instance_transform(i,_parts[group][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if info[0] in ["ochre","amber","steel"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
