## Sign of RIWI over the entrance, whose raised letters light up at night, each one in its own colour: the brackets in
## purple and the dark letters in the cool white that shows them against the night. A sheet over the box carries the glow
## around the letters and a small light tints the door below.
class_name LitSign
extends Node3D

const _PURPLE_ENERGY: float = 2.4
const _INK_ENERGY: float = 1.7
const _EDGE_ENERGY: float = 0.8
const _GLOW_STRENGTH: float = 0.75
const _LIGHT_ENERGY: float = 1.3
const _PURPLE: Color = Color(0.36, 0.28, 1.0)
const _INK_AT_NIGHT: Color = Color(0.82, 0.88, 1.0)

@export var glow_texture: Texture2D

var _purple: StandardMaterial3D
var _ink: StandardMaterial3D
var _edge: StandardMaterial3D
var _glow: StandardMaterial3D

@onready var _light: OmniLight3D = $Light


func _ready() -> void:
	add_to_group(NightLights.GROUP)
	_purple = _lit_copy("SignPurple", _PURPLE)
	_ink = _lit_copy("SignInk", _INK_AT_NIGHT)
	_edge = _lit_copy("SignEdge", _INK_AT_NIGHT)
	_glow = _glow_material()
	var sheet: MeshInstance3D = $Model/Glow
	sheet.material_override = _glow
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_night_level(0.0)


## Lights the letters by [param level], from 0 by day to 1 at night.
func set_night_level(level: float) -> void:
	_purple.emission_energy_multiplier = _PURPLE_ENERGY * level
	_ink.emission_energy_multiplier = _INK_ENERGY * level
	_edge.emission_energy_multiplier = _EDGE_ENERGY * level
	_glow.albedo_color = Color.WHITE * (_GLOW_STRENGTH * level)
	$Model/Glow.visible = level > 0.0
	_light.light_energy = _LIGHT_ENERGY * level
	_light.visible = level > 0.0


func _lit_copy(material_name: String, color: Color) -> StandardMaterial3D:
	var copy: StandardMaterial3D = null
	for mesh_instance: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source: Material = mesh_instance.mesh.surface_get_material(surface)
			if source == null or source.resource_name != material_name:
				continue
			if copy == null:
				copy = source.duplicate()
				copy.emission_enabled = true
				copy.emission = color
			mesh_instance.set_surface_override_material(surface, copy)
	return copy


func _glow_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = glow_texture
	return material
