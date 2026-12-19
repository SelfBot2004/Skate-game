extends Node3D
## Authored collision, not a physics copy of the imported art. No access
## paving, water, guards, roads, or original district bindings are changed.
const QUARTER := "res://art/bd04/skate_assets/courtyard-quarter/lod1.glb"
const FUNBOX := "res://art/bd04/skate_assets/south-plaza-funbox/lod1.glb"
const PLACES := {
	"T07": {"asset": QUARTER, "at":Vector2(-210.,12.),"yaw":0.,
		"fit":Vector3(.73,.687,.625),"raw_half":2.,"approach":Vector2(-3.55,5.15)},
	"RT25": {"asset": FUNBOX, "at":Vector2(12.,112.),"yaw":PI*.25,
		"fit":Vector3(.445,.557,.374),"raw_half":4.,"approach":Vector2(-4.48,4.48)}
}
const CUT_WITNESS := "res://docs/breakwater-docks/R7.1/R7_4_Integration_and_Stunt_Register.json"
const ARM_MAX_GRADE := .075
const MAX_PAD_VARIATION := .027
const MAX_TOE_DISCONTINUITY := .018
var placements: Dictionary = {}
var rejected: Dictionary = {}

func _ready() -> void: install.call_deferred()

func install() -> void:
	if not placements.is_empty() or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var ancestor := get_parent()
	var terrain: Node
	while ancestor != null and terrain == null:
		terrain=ancestor.get_node_or_null("R74Terrain")
		ancestor=ancestor.get_parent()
	if terrain == null or terrain.get("generated")!=true:
		return
	var originals:=JSON.parse_string(FileAccess.get_file_as_string(CUT_WITNESS)) as Dictionary
	if not originals.has("ground_stunt_assembly_register"): return
	for _i in 3: await get_tree().physics_frame
	for key: String in PLACES:
		var spec: Dictionary=PLACES[key]
		var footprint:=PackedVector2Array()
		var envelope:=PackedVector2Array()
		for authored:Dictionary in originals["ground_stunt_assembly_register"]:
			if authored.id!=key: continue
			for p:Array in authored.footprint_polygon_xz:footprint.append(Vector2(p[0],p[1]))
			for p:Array in authored.envelope_polygon_xz:envelope.append(Vector2(p[0],p[1]))
		var pose:=Transform3D(Basis(Vector3.UP,spec.yaw),Vector3(spec.at.x,0,spec.at.y))
		if not _witness(pose,spec,footprint,envelope):
			rejected[key]="protected plan envelope"; continue
		var foot := _footprint_samples(terrain.get_node_or_null("MacroFormationCollision"),pose,spec)
		if foot.is_empty():
			rejected[key]="unfounded geometry"; continue
		var prefab:=load(spec.asset) as PackedScene
		if prefab==null:
			rejected[key]="GLB not imported"; continue
		var host:=Node3D.new()
		host.name=key
		pose.origin.y=foot.y
		host.transform=pose
		add_child(host)
		var mesh:=prefab.instantiate() as Node3D
		mesh.name="SourceVisualLOD1"
		mesh.scale=spec.fit
		host.add_child(mesh)
		_surface(host,key,spec.fit)
		var cap_y: float=.602*spec.fit.y
		# The upper lip of the quarter is the physical highest point;
		# closed preview keeps it separate from riders' real routes.
		if key=="T07": cap_y=1.305*spec.fit.y
		placements[key]={"host":host,"floor_owners":1,"max_ground_range_m":foot.range,
			"max_toe_delta_m":foot.toe_delta,"top_height_m":cap_y,"approach":spec.approach}

func _witness(pose:Transform3D, s:Dictionary, footprint:PackedVector2Array,envelope:PackedVector2Array)->bool:
	if footprint.size()<4 or envelope.size()<4:return false
	var half_w:float=2.0004*s.fit.x
	var half_z:float=s.raw_half*s.fit.z
	for x:float in [-half_w,half_w]:
		for z:float in [-half_z,half_z]:
			var p:Vector3=pose*Vector3(x,0,z)
			# The survey's diagonal polygon has 1 mm printed coordinates.
			var within:=Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),footprint)
			if not within:return false
		for z:float in [s.approach.x,s.approach.y]:
			var p:Vector3=pose*Vector3(x*.94,0,z)
			if not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),envelope):return false
	return true

func _floor(state:PhysicsDirectSpaceState3D, floor:Node, at:Vector3)->Dictionary:
	var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*9,at-Vector3.UP*4,1))
	if hit.is_empty() or hit.collider!=floor or hit.normal.y < cos(atan(ARM_MAX_GRADE)):
		return {}
	return hit

func _footprint_samples(floor:Node, pose:Transform3D, s:Dictionary)->Dictionary:
	if floor==null: return {}
	var state:=get_world_3d().direct_space_state
	var sum:=0.
	var lowest:=INF
	var highest:=-INF
	var side_ys := []
	for x:float in [-1.,-.5,0.,.5,1.]:
		for z:float in [-1.,-.5,0.,.5,1.]:
			var p:=pose*Vector3(x*1.985*s.fit.x,0,z*s.raw_half*s.fit.z*.99)
			var hit:=_floor(state,floor,p)
			if hit.is_empty():return {}
			var y:float=hit.position.y
			sum+=y
			lowest=minf(lowest,y)
			highest=maxf(highest,y)
			if absf(z)>.9:side_ys.append(y)
	if highest-lowest>MAX_PAD_VARIATION:return {}
	# Insert the decorative pad into existing ground so its visual top
	# finishes near terrain level; only raised riding skins get new collision.
	var target:=sum/25.
	var worst:=0.
	for y:float in side_ys:
		worst=maxf(worst,absf(y-target))
	if worst>MAX_TOE_DISCONTINUITY:return {}
	for x:float in [-1.,0.,1.]:
		for i in 29:
			var z:float=lerpf(s.approach.x,s.approach.y,float(i)/28.)
			var p:=pose*Vector3(x*1.76*s.fit.x,0,z)
			if _floor(state,floor,p).is_empty():return {}
	return {"y":target-.10*s.fit.y, "range":highest-lowest,"toe_delta":worst}

static func _smooth(z:float)->float:
	# Short Hermite easing gives the toe and manual deck zero join slope,
	# while matching the original 0.5 m / 1.8 m bank profile outside easing.
	const E := .10
	const START := 1.60
	const END := 3.40
	const SLOPE := .5/(END-START)
	var p:=absf(z)
	if p<=START:return .60
	if p>=END:return .10
	if p<START+E:
		var t:=(p-START)/E
		return .60-SLOPE*E*t*t*(2.-t)
	if p>END-E:
		var t:=(END-p)/E
		return .10+SLOPE*E*t*t*(2.-t)
	return .60-SLOPE*(p-START)

static func quarter_y(z:float)->float:
	# This smooth fit uses the original toe and crest, plus a near-circular
	# profile independent of the 11-segment art. Crest connects to flat deck.
	if z>=.62: return .10
	if z<=-1.188:return 1.3
	var t:float=clampf((.62-z)/1.808,0.,1.)
	# R=~1.959 m with exact height at the lip using a normalized circle.
	var u:=t*1.808
	var y:=1.959-sqrt(1.959*1.959-u*u)
	return .10 + y*(1.2/(1.959-sqrt(1.959*1.959-1.808*1.808)))

func _surface(host:Node3D, key:String, fit: Vector3)->void:
	var rim_x:=1.999*fit.x
	var end_base:=.10*fit.y-.03
	var shape:=ConcavePolygonShape3D.new()
	var faces:=PackedVector3Array()
	var edges: Array[Vector2]=[]
	if key=="T07":
		edges.append(Vector2(-1.997,1.3))
		for i in 93:
			var s:=lerpf(-1.188,.620,float(i)/92.)
			edges.append(Vector2(s,quarter_y(s)))
		edges.append(Vector2(.690,.072))
	else:
		rim_x=1.2*fit.x
		for i in 171:
			var s:=lerpf(-3.4,3.4,float(i)/170.)
			edges.append(Vector2(s,_smooth(s)))
	for i in range(1,edges.size()):
		var e:=edges[i-1]
		var f:=edges[i]
		var a:=Vector3(-rim_x,e.y*fit.y,e.x*fit.z)
		var b:=Vector3(rim_x,e.y*fit.y,e.x*fit.z)
		var c:=Vector3(rim_x,f.y*fit.y,f.x*fit.z)
		var d:=Vector3(-rim_x,f.y*fit.y,f.x*fit.z)
		var a0:=Vector3(a.x,end_base,a.z)
		var b0:=Vector3(b.x,end_base,b.z)
		var c0:=Vector3(c.x,end_base,c.z)
		var d0:=Vector3(d.x,end_base,d.z)
		faces.append_array([a,b,c,a,c,d,a0,a,d,a0,d,d0,b,c0,c,b,b0,c0])
		if i==1:faces.append_array([a,b0,b,a,a0,b0])
		if i==edges.size()-1:faces.append_array([d,c,c0,d,c0,d0])
	shape.set_faces(faces)
	var body:=StaticBody3D.new()
	body.name="AuthoredRideSkin"
	body.collision_mask=0
	var leaf:=CollisionShape3D.new()
	leaf.shape=shape
	body.add_child(leaf)
	host.add_child(body)
