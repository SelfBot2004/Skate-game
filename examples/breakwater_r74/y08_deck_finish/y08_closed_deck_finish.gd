extends Node3D
## Stage isolated closed-deck detail without changing earlier scene materials.
const DeckShader := preload("res://examples/breakwater_r74/y08_deck_finish/y08_closed_deck.gdshader")
var installed := false

func _ready() -> void:
	mount.call_deferred()

func mount() -> void:
	var terrain := get_node_or_null("../R74Terrain")
	if terrain == null or not bool(terrain.get("weighbridge_installed")):
		return
	var mesh := terrain.get_node_or_null("Y08WeighDeck") as MeshInstance3D
	if mesh == null or mesh.get_node_or_null("Collision") == null:
		return
	var finish := ShaderMaterial.new()
	finish.shader=DeckShader
	mesh.material_override=finish
	installed=true
