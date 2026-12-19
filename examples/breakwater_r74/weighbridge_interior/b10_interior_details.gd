extends Node3D
## Original low-key dispatch-room dress. Static view through closed glazing.
## The centre at X=-185/Z157 is the held staff door: no object is put across it.
const PALETTE := {
	"metal": Color(0.22,0.25,0.24),
	"cream": Color(0.56,0.55,0.49),
	"plastic": Color(0.093,0.105,0.11),
	"floor": Color(0.24,0.26,0.245),
	"wall": Color(0.50,0.50,0.44),
	"paper": Color(0.81,0.8,0.72),
	"rubber": Color(0.11,0.115,0.112),
	"orange": Color(0.63,0.27,0.085),
	"mint": Color(0.26,0.49,0.40),
	"diffuser": Color(0.76,0.765,0.67)
}
var authored_materials: Dictionary = {}

func mat(tone: String) -> StandardMaterial3D:
	if authored_materials.has(tone):
		return authored_materials[tone]
	var m := StandardMaterial3D.new()
	m.albedo_color = PALETTE[tone]
	m.roughness = .68 if tone=="metal" else .82
	m.metallic = .48 if tone=="metal" else .0
	if tone=="diffuser" or tone=="mint":
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.42 if tone=="diffuser" else 0.19
	authored_materials[tone]=m
	return m

func box(parent: Node3D, title: String, at: Vector3, dims: Vector3, tone: String) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=title
	var geo:=BoxMesh.new()
	geo.size=dims
	n.mesh=geo
	n.position=at
	n.material_override=mat(tone)
	parent.add_child(n)
	return n

func group(title: String, at: Vector3) -> Node3D:
	var n:=Node3D.new()
	n.name=title
	n.position=at
	add_child(n)
	return n

func face_text(parent: Node3D, title: String, at: Vector3, text: String, px: int, pitch: float, color: Color) -> void:
	var n:=Label3D.new()
	n.name=title
	n.position=at
	n.rotation_degrees.y=90
	n.text=text
	n.font_size=px
	n.pixel_size=pitch
	n.modulate=color
	n.outline_size=0
	n.double_sided=false
	parent.add_child(n)

func _ready() -> void:
	var shell:=group("DispatchRoomSet",Vector3.ZERO)
	box(shell,"SealedVinylInset",Vector3(-5.465,.013,3.301),Vector3(9.81,.026,4.602),"floor")
	box(shell,"HorizontalRearLiner",Vector3(-10.36,1.28,3.30),Vector3(.083,2.5,4.60),"wall")
	box(shell,"SouthRoomLiner",Vector3(-5.47,1.28,5.56),Vector3(9.80,2.50,.085),"wall")
	box(shell,"SouthRubRail",Vector3(-5.47,.19,5.51),Vector3(9.80,.075,.032),"metal")
	var desk:=group("DriverDocketTerminal",Vector3(-1.93,0,3.13))
	box(desk,"RoundedEdgeTrim",Vector3(0,.96,0),Vector3(.975,.043,2.06),"plastic")
	box(desk,"LaminateWorktop",Vector3(0,1.003,0),Vector3(.95,.072,2.04),"cream")
	box(desk,"WestCrossMember",Vector3(-.43,.88,0),Vector3(.08,.102,1.91),"metal")
	for row: int in 4:
		box(desk,"Foot_%02d"%row,Vector3(-.38 if row%2==0 else .38,.457,-.915 if row<2 else .915),Vector3(.062,.914,.06),"metal")
	box(desk,"DrawerShell",Vector3(-.08,.49,-.58),Vector3(.63,.86,.49),"metal")
	for row: int in 3:
		box(desk,"Drawer_%02d"%row,Vector3(.246,.24+.227*row,-.58),Vector3(.022,.207,.455),"cream")
		box(desk,"DrawerPull_%02d"%row,Vector3(.269,.28+.227*row,-.58),Vector3(.027,.019,.156),"plastic")
	box(desk,"MonitorFoot",Vector3(.17,1.052,-.19),Vector3(.22,.026,.29),"plastic")
	box(desk,"MonitorStem",Vector3(.23,1.178,-.19),Vector3(.05,.228,.074),"plastic")
	box(desk,"TerminalScreenHousing",Vector3(.23,1.402,-.19),Vector3(.095,.324,.547),"plastic")
	box(desk,"UnpoweredScreen",Vector3(.180,1.404,-.19),Vector3(.005,.278,.491),"metal")
	box(desk,"KeyboardBed",Vector3(-.22,1.047,-.20),Vector3(.167,.023,.386),"plastic")
	for row: int in 5:
		box(desk,"KeyboardRow_%02d"%row,Vector3(-.287+.027*row,1.061,-.20),Vector3(.018,.008,.353),"cream")
	box(desk,"DriverReadoutFoot",Vector3(.32,1.056,.25),Vector3(.18,.043,.29),"metal")
	box(desk,"DriverReadoutCase",Vector3(.336,1.161,.25),Vector3(.13,.177,.28),"plastic")
	box(desk,"DriverReadoutBlank",Vector3(.405,1.164,.25),Vector3(.008,.104,.226),"metal")
	box(desk,"ReceiptPrinter",Vector3(-.15,1.143,.604),Vector3(.291,.214,.306),"plastic")
	box(desk,"ReceiptPaper",Vector3(-.304,1.182,.604),Vector3(.019,.065,.185),"paper")
	box(desk,"ClosedDocket",Vector3(.155,1.047,.29),Vector3(.275,.024,.216),"orange")
	box(desk,"DocketTopSheet",Vector3(.153,1.062,.29),Vector3(.254,.007,.193),"paper")
	var stool:=group("OperatorChair",Vector3(-2.95,0,3.04))
	box(stool,"LowerPedestal",Vector3(0,.21,0),Vector3(.09,.42,.09),"metal")
	box(stool,"PedestalArmX",Vector3(0,.045,0),Vector3(.66,.058,.09),"metal")
	box(stool,"PedestalArmZ",Vector3(0,.045,0),Vector3(.09,.058,.66),"metal")
	box(stool,"Seat",Vector3(0,.49,0),Vector3(.46,.14,.46),"rubber")
	box(stool,"BackBracket",Vector3(-.174,.71,0),Vector3(.045,.36,.064),"metal")
	box(stool,"PaddedBackrest",Vector3(-.202,.917,0),Vector3(.095,.34,.423),"rubber")
	var records:=group("LockedDispatchRecords",Vector3(-5.4,0,4.93))
	for col: int in 3:
		var z: float=-1.42+float(col)*0.65
		box(records,"Case_%d"%col,Vector3(0,.89,z),Vector3(.49,1.78,.58),"metal")
		for row: int in 4:
			var y: float=.26+float(row)*.407
			box(records,"Panel_%d_%d"%[col,row],Vector3(.252,y,z),Vector3(.014,.368,.546),"cream")
			box(records,"Pull_%d_%d"%[col,row],Vector3(.267,y+.097,z),Vector3(.027,.018,.145),"plastic")
			box(records,"RecordTab_%d_%d"%[col,row],Vector3(.263,y+.044,z-.096),Vector3(.007,.032,.063),"paper")
	box(records,"ManifestBoard",Vector3(-.14,2.025,-.8),Vector3(.047,.34,1.28),"metal")
	face_text(records,"ManifestLabel",Vector3(-.111,2.027,-.8),"FREIGHT RECORDS",26,.0024,Color(0.89,0.86,0.77))
	var wc:=group("StaffWcPartition",Vector3(-7.11,0,3.48))
	box(wc,"NorthDivider",Vector3(-1.07,1.22,-1.23),Vector3(2.22,2.44,.082),"wall")
	box(wc,"EastDividerUpper",Vector3(.03,2.27,0),Vector3(.095,.29,2.38),"wall")
	box(wc,"ClosedStaffLeaf",Vector3(.01,1.021,.36),Vector3(.072,2.042,.95),"cream")
	box(wc,"EastDividerNorth",Vector3(.045,1.219,-.65),Vector3(.093,2.438,1.07),"wall")
	box(wc,"EastDividerSouth",Vector3(.045,1.219,1.027),Vector3(.093,2.438,.36),"wall")
	for side: int in 2:
		box(wc,"Jamb_%d"%side,Vector3(.062,1.035,.36+(-.49 if side==0 else .49)),Vector3(.086,2.066,.050),"metal")
	box(wc,"Latch",Vector3(.082,.962,.692),Vector3(.053,.027,.14),"metal")
	face_text(wc,"WcNotice",Vector3(.060,1.61,.36),"STAFF WC",25,.0017,Color(.12,.15,.14))
	var light_fittings:=group("Diffusers",Vector3.ZERO)
	for i: int in 3:
		var x: float=-1.83-2.42*i
		box(light_fittings,"CeilingTray_%d"%i,Vector3(x,2.50,3.29),Vector3(.247,.102,1.20),"metal")
		box(light_fittings,"FrostedLens_%d"%i,Vector3(x,2.439,3.29),Vector3(.22,.028,1.15),"diffuser")
