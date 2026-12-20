extends Node3D
## Isolated visual yard kit; no inherited support, light or collision changes.
const SPOOLS := preload("res://art/bd04/plant_b27/industrial-pipe-spools-view.glb")
const PALLET := preload("res://art/bd04/freight/despatch/wooden-pallet.glb")
const CRATE := preload("res://art/bd04/premade_shared/plastic-crate-01-lod.glb")

func _ready()->void:
	var pipe:=SPOOLS.instantiate() as Node3D
	pipe.name="RepairSpools"
	add_child(pipe)
	var timber:=StandardMaterial3D.new()
	timber.albedo_color=Color(.235,.159,.101)
	timber.roughness=.93
	var crib:=BoxMesh.new()
	crib.size=Vector3(.18,.14,.60)
	crib.material=timber
	for row:Array in [["LongSpool",-455.65,.58],["ShortSpool",-453.25,.26]]:
		var part:=pipe.find_child(row[0],true,false) as MeshInstance3D
		assert(part!=null)
		part.position=Vector3(row[1],1.33456,255.60)
		part.rotation_degrees=Vector3(0,0,90)
		for side:float in [-1.,1.]:
			var beam:=MeshInstance3D.new()
			beam.name=String(row[0])+("A" if side<0. else "B")
			beam.mesh=crib
			beam.position=Vector3(row[1]+side*row[2],1.161,255.60)
			add_child(beam)
	var pallet:=PALLET.instantiate() as Node3D
	pallet.name="GasketPallet"
	pallet.position=Vector3(-451.30,1.09340155,255.60)
	add_child(pallet)
	for i in 2:
		var crate:=CRATE.instantiate() as Node3D
		crate.name="GasketCrate"+str(i+1)
		crate.position=Vector3(-451.52+i*.44,1.2424722,255.60)
		add_child(crate)
