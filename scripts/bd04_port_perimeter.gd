extends Node3D
## Authored off-course surroundings. No new physics or driveable area.
const INK:={"verge":Color("665f46"),"concrete":Color("777975"),"rail":Color("454949"),"galv":Color("6e7973"),"mesh":Color("4c5550"),"brick":Color("826b56"),"clad":Color("6c7c7c"),"roof":Color("535f63"),"glass":Color("415960"),"pale":Color("a6a294"),"rust":Color("876752"),"paint":Color("c4a365")}
var batches:Dictionary={}
var exposed_span_m:=0.0
var _equipment:Dictionary={}
var _bins:Dictionary={}
var _dispatch:Dictionary={}

func build() -> void:
	if not batches.is_empty():return
	# Land extends beyond the play area, under the rusty secondary sidings.
	_box("verge",Vector3(-117,-.31,-5),Vector3(34,.52,190))
	_box("verge",Vector3(-3,-.32,108),Vector3(262,.54,36))
	_box("verge",Vector3(-3,-.33,-124),Vector3(262,.56,48))
	_box("concrete",Vector3(5,-.08,94),Vector3(18,.10,8.0))
	_box("concrete",Vector3(-58,-.09,-106),Vector3(24,.09,12.0))
	# The gate is closed to moving traffic. The platform and active skate
	# space retain their exact bounds, physics and spawn behaviour.
	_fence(Vector3(-100.22,0,-98),Vector3(-100.22,0,-24))
	_fence(Vector3(-100.22,0,-24),Vector3(-100.22,0,91))
	_fence(Vector3(-100,0,90.25),Vector3(-4.5,0,90.25))
	_fence(Vector3(14.5,0,90.25),Vector3(93,0,90.25))
	_fence(Vector3(-99,0,-100.25),Vector3(93,0,-100.25))
	_gate()
	# Roof pitches and silos are modeled as simple exterior volumes, not billboards.
	_shed(Vector3(-122,0,-22),Vector3(19,6.2,35),1.75,true)
	_shed(Vector3(-121,0,38),Vector3(15,5.1,27),1.45,true)
	_shed(Vector3(-39,0,-122),Vector3(44,8.2,19),2.45,false)
	_shed(Vector3(39,0,-117),Vector3(27,6.9,14),1.65,false)
	_shed(Vector3(46,0,107),Vector3(29,6.4,15),1.8,false)
	_south_loading_frontage()
	if not OS.get_cmdline_user_args().has("--bd04-phase21-architecture"): _south_apron()
	_tank(Vector3(69,0,-116),4.8,10.6)
	_tank(Vector3(81,0,-123),6.4,13.8)
	_tank(Vector3(92,0,-113),3.7,8.2)
	_tank(Vector3(-84,0,105),4.2,10.0)
	# Abandoned rail siding built as pairs of tracks + short sleeper runs.
	for x:float in [-111.5,-107.25]:
		_box("rail",Vector3(x-.76,.12,10.5),Vector3(.08,.11,138.0))
		_box("rail",Vector3(x+.76,.12,10.5),Vector3(.08,.11,138.0))
		for j in range(57):
			_box("rail",Vector3(x,.035,-57+float(j)*2.4),Vector3(2.3,.12,.15))
	_transfer_gantry()
	_working_equipment()
	_disposal_bins()
	_dispatch_cargo()
	_flush()
	if not OS.get_cmdline_user_args().has("--bd04-phase22-berth"):
		var batch:=preload("res://scripts/bd04_berth_dispatch.gd").new()
		batch.name="BerthDispatchPhase23"
		add_child(batch)
		batch.build()

func report()->Dictionary:
	return {"material_batches":batches.size(),"fence_m":exposed_span_m,"new_colliders":0,"landmarks":10,"rail_sidings":2,"equipment":_equipment.duplicate(),"bins":_bins.duplicate(),"dispatch":_dispatch.duplicate()}

func _transfer_gantry()->void:
	# Off-course rail freight transfer, wholly behind the west fence x = -100.22.
	# Reuses the perimeter material batches; no new draw batches or collision.
	var z:=62.0
	for x:float in [-115.0,-103.8]:
		for offset:float in [-1.45,1.45]:
			_founded_upright(Vector3(x,.10,z+offset),Vector3(x,.23,z+offset),Vector3(x,7.43,z+offset*.63),.37,Vector3(.95,.33,.88))
			for h:float in [.43,.72,1.01]:
				_box("paint",Vector3(x+.185,h,z+offset),Vector3(.044,.115,.31),Basis(Vector3.RIGHT,.26))
		_link("rust",Vector3(x,2.05,z-1.21),Vector3(x,5.02,z+1.02),.19)
		_link("rail",Vector3(x,5.03,z-1.02),Vector3(x,7.23,z+.92),.13)
	for dz:float in [-.96,.96]:
		_box("paint",Vector3(-109.4,7.55,z+dz),Vector3(12.23,.52,.25))
		_box("rust",Vector3(-109.4,7.83,z+dz),Vector3(12.23,.08,.44))
		_box("rust",Vector3(-109.4,7.26,z+dz),Vector3(12.23,.08,.44))
	for j in range(8):
		var x:float=-115.0+float(j)*1.6
		_link("galv",Vector3(x,7.68,z-.86),Vector3(x+1.48,7.68,z+.86),.095)
	_box("galv",Vector3(-107.25,7.19,z),Vector3(1.6,.47,2.33))
	for dx:float in [-.46,.46]:
		_link("rail",Vector3(-107.25+dx,6.96,z),Vector3(-107.25+dx,4.62,z),.044)
	_box("paint",Vector3(-107.25,4.55,z),Vector3(2.25,.21,.74))
	_box("rail",Vector3(-107.25,4.37,z),Vector3(.46,.18,.40))
	# Platform, ladder and a parked low wagon under the hoist.
	_box("galv",Vector3(-103.38,5.87,z),Vector3(1.48,.13,2.50))
	for dz:float in [-1.20,1.20]:
		_link("galv",Vector3(-102.67,5.90,z+dz),Vector3(-102.67,6.93,z+dz),.071)
	_link("galv",Vector3(-102.67,6.93,z-1.20),Vector3(-102.67,6.93,z+1.20),.071)
	for dz:float in [-.48,.05]:
		_link("galv",Vector3(-103.55,.24,z+dz),Vector3(-103.55,6.41,z+dz),.057)
	for j in range(19):
		_box("galv",Vector3(-103.55,.39+float(j)*.315,z-.215),Vector3(.06,.054,.50))
	_box("rail",Vector3(-107.25,.60,z+1.83),Vector3(2.48,.19,8.10))
	_box("rust",Vector3(-107.25,.745,z+1.83),Vector3(2.38,.087,7.95))
	for dz:float in [-1.0,4.65]:
		for dx:float in [-.75,.75]:
			_cyl("galv",Vector3(-107.25+dx,.365,z+dz),Vector3.RIGHT,.45,.24,16)
	# Loaded steel crib, not a skatable prop.
	for x:float in [-108.14,-106.38]:
		for y:float in [.94,1.22,1.50]:
			_box("clad",Vector3(x,y,z+2.28),Vector3(.17,.23,3.95))
	for dz:float in [.32,4.24]:
		for y:float in [.94,1.22,1.50]:
			_box("clad",Vector3(-107.26,y,z+dz),Vector3(1.60,.23,.16))

## Reused rail gantry member and foundation geometry. New bay combines the same
## galvanized brace and cladding pieces already used by the dock service kit.
func _founded_upright(foot:Vector3,start:Vector3,top:Vector3,width:float,pad:Vector3)->void:
	_box("concrete",foot,pad)
	_link("rail",start,top,width)

func _south_apron()->void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(24.,7.)
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://art/bd04/bd04_south_apron.gdshader")
	plane.material=finish
	var surface:=MeshInstance3D.new()
	surface.name="SouthDispatchWornConcreteApron"
	surface.mesh=plane
	surface.position=Vector3(46.,-.027,95.72)
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)


func _south_loading_frontage()->void:
	# Front of existing south shed, entirely behind the playable gate/fence.
	var roof_z:=98.13
	for x:float in [34.5,42.2,50.3,58.2]:
		var p:=Vector3(x,0,96.40)
		_founded_upright(p+Vector3.UP*.08,p+Vector3.UP*.14,p+Vector3.UP*4.30,.19,Vector3(.57,.22,.58))
		_box("galv",p+Vector3.UP*.228,Vector3(.31,.038,.31))
		for a:float in [-.112,.112]:
			for b:float in [-.112,.112]:
				_cyl("rust",p+Vector3(a,.253,b),Vector3.UP,.035,.038,16)
		_link("galv",p+Vector3.UP*3.58,p+Vector3(0,4.30,1.26),.075)
		_link("rail",p+Vector3.UP*4.34,Vector3(x,4.63,99.64),.14)
		var kerb:=Vector3(x,.48,96.30)
		_box("paint",kerb,Vector3(.20,.11,.20))
		_box("paint",kerb+Vector3.UP*.23,Vector3(.20,.11,.20))
	_box("galv",Vector3(46.35,4.29,96.35),Vector3(24.65,.24,.14))
	var pitch:=Basis(Vector3.RIGHT,-.088)
	_box("clad",Vector3(46.35,4.51,roof_z),Vector3(24.7,.079,3.48),pitch)
	for i in 49:
		var x:=34.29+float(i)*.50
		_box("roof",Vector3(x,4.56,roof_z),Vector3(.033,.052,3.47),pitch)
	_box("roof",Vector3(46.35,4.37,96.34),Vector3(24.72,.13,.10))
	_box("galv",Vector3(46.35,4.31,96.27),Vector3(24.72,.075,.13))
	for x:float in [38.35,46.25,54.25]:
		_box("rail",Vector3(x,1.91,99.44),Vector3(4.58,3.60,.14))
		_box("clad",Vector3(x,2.03,99.35),Vector3(4.26,3.28,.13))
		for y in 17:
			_box("galv",Vector3(x,.49+float(y)*.185,99.275),Vector3(4.15,.026,.042))
		_box("rust",Vector3(x,.30,99.22),Vector3(4.75,.25,.36))
		for side:float in [-1.,1.]:
			_box("rail",Vector3(x+side*2.35,.62,99.25),Vector3(.17,.49,.18))


func _working_equipment() -> void:
	var counts := {}
	for k: String in batches: counts[k] = batches[k].size()
	# All three work pockets are beyond the closed south fence. The gate throat stays empty.
	# Existing verge top is -0.05m. Inset work pads come up to equipment soles.
	_box("concrete",Vector3(-34.55,-.09,96.85),Vector3(11.0,.09,5.15))
	_box("concrete",Vector3(24.30,-.09,98.0),Vector3(8.6,.09,4.50))
	_box("concrete",Vector3(69.10,-.09,97.05),Vector3(9.9,.09,5.00))
	_cargo_rack_set(Vector3(-35,-.045,96.3))
	_cargo_rack_set(Vector3(24.3,-.045,98.0))
	_maintenance_cluster(Vector3(69,-.045,96.3))
	# Wheel stops, timber handling bearers, anchored plates and separate traffic barriers.
	for p: Vector3 in [Vector3(-38.8,0,96.5),Vector3(-30.6,0,98.5),Vector3(27.55,0,97.3),Vector3(72.7,0,94.6)]:
		_box("concrete",p+Vector3(0,.076,0),Vector3(1.6,.25,.46))
		_box("rail",p+Vector3(0,.31,0),Vector3(1.55,.22,.38))
		for x: float in [-.47,0,.47]:
			_box("paint",p+Vector3(x,.31,-.196),Vector3(.18,.16,.032),Basis(Vector3.BACK,.28))
	for j in 3:
		var base:=Vector3(65.7+.79*j,.055,98.1)
		for dz: float in [-.48,.48]:
			_box("rust",base+Vector3(0,0,dz),Vector3(.66,.11,.18))
		for x: float in [-.23,-.075,.08,.235]:
			_box("paint",base+Vector3(x,.09,0),Vector3(.13,.059,1.12))
	var near_fence:=INF
	var triangles:=0
	var instances:=0
	for k: String in batches:
		for i in range(int(counts.get(k,0)),batches[k].size()):
			var t:Transform3D=batches[k][i]
			var z_extent:=.5*(absf(t.basis.x.z)+absf(t.basis.y.z)+absf(t.basis.z.z))
			near_fence=minf(near_fence,t.origin.z-z_extent-90.25)
			instances+=1
			var sides:=int(k.split(":")[1])
			triangles+=12 if sides==0 else sides*4
	_equipment={"clusters":3,"instances":instances,"triangles":triangles,"fence_margin_m":near_fence,"additional_batches":batches.size()-counts.size()}

func _cargo_rack_set(p:Vector3)->void:
	# Cantilever pipe rack and caged stillage on a worn timber pallet.
	_box("concrete",p+Vector3(-.94,.01,-.58),Vector3(3.42,.075,1.31))
	for x:float in [-2.32,-.76,.80]:
		_box("galv",p+Vector3(x,1.08,-.88),Vector3(.11,2.16,.13))
		_box("rail",p+Vector3(x,.08,-.47),Vector3(.21,.16,1.12))
		for y:float in [.58,1.42]:
			_box("rust",p+Vector3(x,y,-.41),Vector3(.11,.13,.99))
			_box("paint",p+Vector3(x,y+.08,.065),Vector3(.13,.08,.10))
	for offset:float in [-1.54,.02]:
		_link("galv",p+Vector3(offset-.72,.22,-.95),p+Vector3(offset+.72,1.98,-.95),.065)
	for z:float in [-.64,-.34,-.04]:
		_cyl("galv",p+Vector3(-.75,.775,z),Vector3.RIGHT,.25,3.32,16)
	for x:float in [-1.85,.34]:
		_box("rail",p+Vector3(x,.78,-.34),Vector3(.07,.22,.88))
		_box("paint",p+Vector3(x,.905,-.34),Vector3(.085,.035,.90))
	for x:float in [1.28,1.79,2.30]:
		_box("rust",p+Vector3(x,.068,.86),Vector3(.13,.136,1.05))
	for z:float in [.40,.63,.86,1.09,1.32]:
		_box("paint",p+Vector3(1.79,.155,z),Vector3(1.16,.055,.16))
	for x:float in [1.27,2.31]:
		for z:float in [.41,1.31]:
			_box("galv",p+Vector3(x,.50,z),Vector3(.07,.65,.07))
		_link("galv",p+Vector3(x,.81,.41),p+Vector3(x,.81,1.31),.055)
		_link("clad",p+Vector3(x,.22,.42),p+Vector3(x,.75,1.30),.045)
	for z:float in [.41,1.31]:
		_link("galv",p+Vector3(1.27,.81,z),p+Vector3(2.31,.81,z),.055)
	_box("clad",p+Vector3(1.79,.37,.86),Vector3(.83,.36,.68))
	_box("paint",p+Vector3(1.79,.43,1.21),Vector3(.24,.095,.025))

func _maintenance_cluster(p: Vector3) -> void:
	var reel := p + Vector3(-1.42, .87, -.40)
	_box("rust", p + Vector3(-1.42, .09, -.40), Vector3(1.24, .18, .95))
	for dx: float in [-.39, .39]:
		_link("galv", reel+Vector3(dx,-.69,-.36), reel+Vector3(dx,0,0), .085)
		_link("galv", reel+Vector3(dx,-.69,.36), reel+Vector3(dx,0,0), .085)
		_cyl("galv", reel+Vector3(dx*.67,0,0), Vector3.RIGHT, 1.02, .075, 16)
	_cyl("rust", reel, Vector3.RIGHT, .78, .43, 16)
	for n in range(5):
		_cyl("rust", reel+Vector3((n-2)*.083,0,0), Vector3.RIGHT, .84, .050, 16)
	_link("rail", reel+Vector3(.04,-.33,.22), reel+Vector3(.19,-.70,.67), .061)
	_link("rail", reel+Vector3(.19,-.70,.67), reel+Vector3(.36,-.79,1.04), .061)
	_box("paint", reel+Vector3(.39,-.78,1.07), Vector3(.16,.07,.10))
	var cage := p + Vector3(.61,0,-.64)
	for z: float in [-.61,.61]:
		for x: float in [-.96,.96]:
			_box("galv", cage+Vector3(x,1.04,z), Vector3(.075,2.08,.075))
		for y: float in [.16,1.14,2.01]:
			_box("galv", cage+Vector3(0,y,z), Vector3(1.87,.06,.06))
		for x: float in [-.72,-.48,-.24,0.0,.24,.48,.72]:
			_box("galv", cage+Vector3(x,1.06,z), Vector3(.023,1.84,.025))
	for x: float in [-.96,.96]:
		for y: float in [.16,.75,1.45,2.01]:
			_box("galv", cage+Vector3(x,y,0), Vector3(.052,.052,1.16))
	_box("clad", cage+Vector3(0,2.09,0), Vector3(2.02,.09,1.37))
	_box("rail", cage+Vector3(0,.60,0), Vector3(1.82,.08,1.15))
	_box("paint", cage+Vector3(-.47,.81,.03), Vector3(.64,.32,.55))
	_box("rust", cage+Vector3(.42,.80,.07), Vector3(.63,.30,.61))
	_cyl("galv", p+Vector3(1.98,.42,-.64), Vector3.UP, .56,.84,16)
	_cyl("pale", p+Vector3(1.98,.86,-.64), Vector3.UP, .59,.065,16)
	_cyl("concrete", p+Vector3(1.81,.075,.89), Vector3.UP, .43,.15,16)
	_box("paint", p+Vector3(1.81,.58,.89), Vector3(.19,1.03,.19))
	_box("rail", p+Vector3(1.81,.80,.89), Vector3(.20,.13,.20))

func _disposal_bins()->void:
	# Authored anchors fit specific work areas. Seed varies dimensions and trim, never location.
	var prng:=RandomNumberGenerator.new()
	prng.seed=20261217
	var keys:=batches.size()
	var count:=0
	var shapes:Dictionary={}
	for row:Array in [[Vector3(-31.8,-.045,96.5),0],[Vector3(26.4,-.045,98.7),1],[Vector3(71.9,-.045,98.1),2],[Vector3(-9.0,-.045,98.9),2]]:
		var center:Vector3=row[0]
		var style:int=row[1]
		shapes[style]=true
		var body_ink:String="clad" if style==0 else ("galv" if style==1 else "rail")
		var w:=prng.randf_range(.55,.64) if style!=0 else prng.randf_range(.95,1.13)
		var d:=prng.randf_range(.50,.62)
		var h:=prng.randf_range(.58,.71)
		if style==1:
			_cyl("galv",center+Vector3.UP*(h*.5+.025),Vector3.UP,w,h,16)
			_cyl("rust",center+Vector3.UP*(h+.045),Vector3.UP,w+.04,.061,16)
			_box("rail",center+Vector3(0,h+.085,0),Vector3(.21,.039,.08))
		else:
			_box(body_ink,center+Vector3.UP*(h*.5+.10),Vector3(w,h,d))
			var tilt:=Basis(Vector3.RIGHT,prng.randf_range(.11,.18) if style==0 else .035)
			_box("galv",center+Vector3.UP*(h+.11),Vector3(w+.065,.038,d+.06),tilt)
			for q:float in [-.31,.31]:
				_cyl("rust",center+Vector3(w*q,.066,d*.34),Vector3.RIGHT,.13,.06,16)
			_box("paint",center+Vector3(0,h*.72+.15,-d*.5-.009),Vector3(w*.36,.085,.019))
			_box("rail",center+Vector3(0,h+.075,-d*.54),Vector3(w*.54,.042,.083))
		count+=1
	_bins={"placed":count,"archetypes":shapes.size(),"extra_batches":batches.size()-keys,"colliders":0}

func _dispatch_cargo()->void:
	var keys:=batches.size()
	var r:=RandomNumberGenerator.new()
	r.seed=7107
	var counts:Dictionary={"receiving":0,"outgoing":0}
	for row:Array in [[Vector3(-34.2,-.045,99.8),"receiving"],[Vector3(24.6,-.045,100.65),"outgoing"]]:
		var origin:Vector3=row[0]
		var flow:String=row[1]
		for i:int in range(2):
			var p:=origin+Vector3((i-.5)*1.34,0,r.randf_range(-.16,.16))
			var h:=r.randf_range(.49,.92)
			var w:=r.randf_range(.72,1.02)
			var d:=r.randf_range(.63,.83)
			for xx:float in [-.41,0.,.41]:
				_box("rust",p+Vector3(xx,.057,0),Vector3(.14,.11,1.01))
			for zz:float in [-.36,-.12,.12,.36]:
				_box("paint",p+Vector3(0,.128,zz),Vector3(1.11,.054,.20))
			_box("clad" if flow=="receiving" else "rust",p+Vector3(0,.155+h*.5,0),Vector3(w,h,d))
			_box("galv" if flow=="receiving" else "paint",p+Vector3(0,.177+h,0),Vector3(w+.034,.045,d+.034))
			for xx:float in [-.31*w,.31*w]:
				_box("rail",p+Vector3(xx,.157+h*.5,-d*.5-.008),Vector3(.038,h,.018))
				_box("rail",p+Vector3(xx,.193+h,0),Vector3(.038,.016,d+.046))
			_box("paint" if flow=="receiving" else "clad",p+Vector3(w*.19,.29+h*.55,-d*.5-.014),Vector3(w*.24,.15,.021))
			counts[flow]+=1
	_dispatch={"receiving":counts.receiving,"outgoing":counts.outgoing,"extra_batches":batches.size()-keys,"colliders":0}

func _gate()->void:
	for x:float in [-4.8,14.9]:
		_box("brick",Vector3(x,1.24,90.53),Vector3(.64,2.56,.69))
		_box("concrete",Vector3(x,2.58,90.53),Vector3(.76,.15,.78))
	var z:=90.44
	for section:int in range(2):
		var a:=Vector3(-4.05+9.22*section,0,z)
		var b:=a+Vector3(9.14,0,0)
		for h:float in [.57,1.35,2.16]:
			_link("mesh",a+Vector3.UP*h,b+Vector3.UP*h,.051)
		for j:int in range(23):
			var p:=a.lerp(b,float(j)/22)
			_link("galv",p+Vector3.UP*.31,p+Vector3.UP*2.25,.054)
		_link("mesh",a+Vector3.UP*.41,b+Vector3.UP*2.14,.064)

	for side:float in [-1.,1.]:
		var x:=5.05+side*9.85
		for h:float in [.49,1.39,2.11]:
			_box("rust",Vector3(x-side*.328,h,z),Vector3(.028,.17,.29))
			_box("galv",Vector3(x-side*.46,h,z),Vector3(.31,.11,.15))
			_cyl("galv",Vector3(x-side*.63,h,z),Vector3.UP,.115,.17,16)
		var latch:=5.14+side*.105
		_box("concrete",Vector3(latch,.045,z+.075),Vector3(.14,.13,.34))
		_cyl("galv",Vector3(latch,.46,z+.074),Vector3.UP,.049,.76,16)
		_box("rust",Vector3(latch,.68,z+.063),Vector3(.14,.083,.093))
	_box("rail",Vector3(5.27,1.76,z-.075),Vector3(4.1,.53,.064))
	_box("roof",Vector3(5.27,1.76,z-.111),Vector3(3.98,.43,.012))
	for x:float in [3.36,7.18]:
		for y:float in [1.583,1.937]:
			_cyl("galv",Vector3(x,y,z-.12),Vector3.FORWARD,.034,.016,16)
	_gate_text("BREAKWATER / PORT ACCESS",Vector3(5.27,1.80,z-.128),.0065)
	_gate_text("GATE 01 / AUTHORISED VEHICLES",Vector3(5.27,1.62,z-.128),.0034)
	var p:=Vector3(12.28,0.,92.5)
	_box("concrete",p+Vector3.UP*.035,Vector3(.54,.18,.52))
	_box("rail",p+Vector3.UP*.49,Vector3(.10,.86,.10))
	_box("galv",p+Vector3(0,1.02,0),Vector3(.27,.35,.18))
	_box("glass",p+Vector3(0,1.083,-.094),Vector3(.15,.091,.025))
	for y:float in [.937,.967,.997]:
		for x:float in [-.049,0.,.049]:
			_box("rail",p+Vector3(x,y,-.108),Vector3(.024,.015,.023))
	_link("galv",p+Vector3(0,.12,.067),p+Vector3(0,.86,.067),.032)

func _gate_text(value:String,p:Vector3,pixel:float)->void:
	var label:=Label3D.new()
	label.text=value
	label.font_size=28
	label.pixel_size=pixel
	label.outline_size=1
	label.modulate=Color("ede2c4")
	label.position=p
	label.rotation.y=PI
	add_child(label)

func _fence(a:Vector3,b:Vector3) -> void:
	var d:=a.distance_to(b)
	if d<.1:return
	exposed_span_m+=d
	var panels:=ceili(d/3.5)
	for i in range(panels+1):
		var p:=a.lerp(b,float(i)/panels)
		_box("concrete",p+Vector3.UP*.18,Vector3(.26,.42,.26))
		_link("galv",p,p+Vector3.UP*2.36,.095)
	for h:float in [.41,.84,1.30,1.74,2.15]:
		_link("mesh",a+Vector3.UP*h,b+Vector3.UP*h,.031)
	for i in range(ceili(d/.38)):
		var p:=a.lerp(b,(float(i)+.5)/ceili(d/.38))
		_link("mesh",p+Vector3.UP*.30,p+Vector3.UP*2.17,.027)

func _shed(center:Vector3,size:Vector3,rise:float,turn:bool) -> void:
	var b:=Basis(Vector3.UP,PI*.5 if turn else 0.0)
	var s:=Vector3(size.z,size.y,size.x) if turn else size
	var south:=not turn and center.is_equal_approx(Vector3(46,0,107)) and not OS.get_cmdline_user_args().has("--bd04-phase21-architecture")
	if south:
		_south_envelope(center,s)
	else:
		_box("brick",center+Vector3.UP*(s.y*.19),Vector3(s.x,s.y*.38,s.z),b)
		_box("clad",center+Vector3.UP*(s.y*.69),Vector3(s.x-.07,s.y*.61,s.z-.07),b)
	var pitch:=atan2(rise,s.z*.5)
	for side:float in [-1.,1.]:
		var pos:=center+b*Vector3(0,s.y+rise*.49,side*s.z*.251)
		if not south:
			_box("roof",pos,Vector3(s.x+.43,.19,sqrt(pow(s.z*.5,2)+rise*rise)+.24),b*Basis(Vector3.RIGHT,side*pitch))
			var end:=center+b*Vector3(0,s.y+rise*.46,side*s.z*.501)
			_box("clad",end,Vector3(s.x*.47,rise*.96,.08),b)
			_box("roof",center+b*Vector3(0,s.y-.10,side*s.z*.504),Vector3(s.x+.27,.14,.16),b)
		for i in range(floori(s.x/5.2)):
			var xx:=-s.x*.5+2.1+float(i)*5.2
			_box("glass",center+b*Vector3(xx,s.y*.66,side*s.z*.502),Vector3(3.32,.74,.045),b)
			_box("rail",center+b*Vector3(xx,s.y*.66,side*s.z*.507),Vector3(.061,.78,.067),b)
	if south: _south_roof(center,s,rise)
	else: _box("galv",center+Vector3.UP*(s.y+rise+.05),Vector3(s.x+.46,.13,.34),b)

func _south_envelope(c:Vector3,s:Vector3)->void:
	for steel:bool in [false,true]:
		var box:=BoxMesh.new()
		box.size=Vector3(s.x-.07,s.y*.61,s.z-.07) if steel else Vector3(s.x,s.y*.38,s.z)
		var skin:=ShaderMaterial.new()
		skin.shader=preload("res://art/bd04/bd04_shed_envelope.gdshader")
		skin.set_shader_parameter("steel_skin",steel)
		var tex:Texture2D=load("res://art/bd04/phase22/rusty_painted_metal_Diffuse.jpg") if steel else load("res://art/bd04/harbour_brick_diffuse.jpg")
		skin.set_shader_parameter("exterior",tex)
		if steel: skin.set_shader_parameter("real_normal",load("res://art/bd04/phase22/rusty_painted_metal_nor_gl.jpg"))
		box.material=skin
		var wall:=MeshInstance3D.new()
		wall.name="SouthShedSteelSkin" if steel else "SouthShedBrickBase"
		wall.mesh=box
		wall.position=c+Vector3.UP*s.y*(.69 if steel else .19)
		add_child(wall)


func _south_roof(c:Vector3,s:Vector3,rise:float)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half:=s.x*.5
	var eave:=s.z*.5+.22
	var peak:=s.y+rise
	for side:float in [-1.,1.]:
		for j in 14:
			var x0:=lerpf(-half-.24,half+.24,float(j)/14.)
			var x1:=lerpf(-half-.24,half+.24,float(j+1)/14.)
			var a:=c+Vector3(x0,peak,0)
			var b:=c+Vector3(x1,peak,0)
			var d:=c+Vector3(x0,s.y-.045,side*eave)
			var e:=c+Vector3(x1,s.y-.045,side*eave)
			var ink:=Color("58676a").lerp(Color("5e6968"),float(j*7%8)/8.)
			_roof_tri(st,a,b,e,Vector3.UP,ink)
			_roof_tri(st,a,e,d,Vector3.UP,ink)
			if j>0: _link("galv",a+Vector3(0,.018,side*.083),d+Vector3(0,.018,-side*.052),.031)
		_box("roof",c+Vector3(0,s.y-.086,side*(eave-.015)),Vector3(s.x+.47,.14,.15))
		for x:float in [-half+.31,half-.31]:
			_link("galv",c+Vector3(x,s.y-.12,side*(eave+.009)),c+Vector3(x,.62,side*(eave+.009)),.085)
	for end:float in [-1.,1.]:
		var x:=end*(half+.01)
		var a:=c+Vector3(x,s.y-.009,-s.z*.5)
		var b:=c+Vector3(x,s.y-.009,s.z*.5)
		var peak_point:=c+Vector3(x,peak-.040,0)
		_roof_tri(st,a,b,peak_point,Vector3(end,0,0),Color("687575"))
		for side:float in [-1.,1.]:
			_link("roof",c+Vector3(end*(half+.23),peak,0),c+Vector3(end*(half+.23),s.y-.06,side*eave),.077)
	_box("galv",c+Vector3(0,peak+.018,0),Vector3(s.x+.45,.064,.19))
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.91
	st.set_material(mat)
	var shell:=MeshInstance3D.new()
	shell.name="SouthShedStandingSeamRoof"
	shell.mesh=st.commit()
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)

func _roof_tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3,color:Color)->void:
	var cross:Vector3=(b-a).cross(c-a)
	var outward:=cross.dot(out)>0.
	var normal:Vector3=(cross if outward else -cross).normalized()
	for v:Vector3 in ([a,c,b] if outward else [a,b,c]):
		st.set_color(color)
		st.set_normal(normal)
		st.add_vertex(v)

func _tank(p:Vector3,r:float,h:float)->void:
	_cyl("pale",p+Vector3.UP*h*.5,Vector3.UP,2*r,h,16)
	_cyl("concrete",p+Vector3.UP*.24,Vector3.UP,2*r+.42,.48,16)
	_cyl("galv",p+Vector3.UP*(h+.09),Vector3.UP,2*r+.22,.18,16)
	_cyl("pale",p+Vector3.UP*(h+.65),Vector3.UP,r*.72,1.0,12)
	for i in range(5):
		var y:=1.10+float(i)*(h-1.3)/5.0
		_cyl("rust",p+Vector3.UP*y,Vector3.UP,2*r+.045,.035,16)
	for y:float in [h*.42,h*.72]:
		_link("galv",p+Vector3(0,y,r+.06),p+Vector3(0,y,r+1.25),.22)
	_link("galv",p+Vector3(0,.5,r+1.25),p+Vector3(0,h*.72,r+1.25),.19)

func _link(key:String,a:Vector3,b:Vector3,w:float) -> void:
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.BACK).normalized()
	if x.length_squared()<.1:x=axis.cross(Vector3.RIGHT).normalized()
	_box(key,(a+b)*.5,Vector3(w,a.distance_to(b),w),Basis(x,axis,x.cross(axis)))

func _box(key:String,p:Vector3,s:Vector3,b:=Basis.IDENTITY)->void:
	_add(key,0,Transform3D(b.scaled_local(s),p))

func _cyl(key:String,p:Vector3,axis:Vector3,width:float,length_:float,n:int)->void:
	var b:=Basis(Quaternion(Vector3.UP,axis))
	_add(key,n,Transform3D(b.scaled_local(Vector3(width,length_,width)),p))

func _add(key:String,n:int,t:Transform3D)->void:
	var k:=key+":"+str(n)
	if not batches.has(k):batches[k]=[]
	batches[k].append(t)

func _flush()->void:
	for k:String in batches:
		var style:=k.split(":")
		var sides:=int(style[1])
		var primitive:PrimitiveMesh
		if sides==0:
			var b:=BoxMesh.new()
			b.size=Vector3.ONE
			primitive=b
		else:
			var c:=CylinderMesh.new()
			c.height=1
			c.top_radius=.5
			c.bottom_radius=.5
			c.rings=0
			c.radial_segments=sides
			primitive=c
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=INK[style[0]]
		mat.roughness=.94
		primitive.material=mat
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=primitive
		mm.instance_count=batches[k].size()
		for i in mm.instance_count:mm.set_instance_transform(i,batches[k][i])
		var visible_batch:=MultiMeshInstance3D.new()
		visible_batch.name="Perimeter"+style[0].capitalize()
		visible_batch.multimesh=mm
		visible_batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(visible_batch,true)
